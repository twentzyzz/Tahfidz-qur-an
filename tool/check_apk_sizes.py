"""Audit universal vs per-ABI Mushaf APKs without external dependencies.

Fail CI if offline speech assets are missing, architecture libraries are wrong,
or no APK actually saves download bytes. Do not alter/strip the AI model.
"""
from __future__ import annotations

import os
from pathlib import Path
import zipfile

ARCHITECTURES = {
    "armeabi-v7a": "app-armeabi-v7a-release.apk",
    "arm64-v8a": "app-arm64-v8a-release.apk",
    "x86_64": "app-x86_64-release.apk",
}
MODEL_FILES = (
    "tiny-encoder.int8.onnx",
    "tiny-decoder.int8.onnx",
    "tiny-tokens.txt",
)
MODEL_ROOT = "assets/flutter_assets/assets/models/whisper_tiny"


def inspect_apk(apk: Path, model_dir: Path, expected_abis: set[str]) -> int:
    """Return bytes only after checking the archive and essential resources."""
    if not apk.is_file():
        raise AssertionError(f"APK is missing: {apk}")
    with zipfile.ZipFile(apk) as archive:
        names = {info.filename: info for info in archive.infolist()}
        installed_abis = {
            path.split("/")[1]
            for path in names
            if path.startswith("lib/") and path.endswith("/libflutter.so")
            and len(path.split("/")) == 3
        }
        if installed_abis != expected_abis:
            raise AssertionError(
                f"{apk.name}: Flutter native ABIs {sorted(installed_abis)} "
                f"!= expected {sorted(expected_abis)}"
            )
        for abi in expected_abis:
            if f"lib/{abi}/libapp.so" not in names:
                raise AssertionError(f"{apk.name}: missing Dart AOT for {abi}")
        for model_name in MODEL_FILES:
            bundled = f"{MODEL_ROOT}/{model_name}"
            if bundled not in names:
                raise AssertionError(f"{apk.name}: missing offline AI file {bundled}")
            reference = model_dir / model_name
            if not reference.is_file():
                raise AssertionError(f"Verified model file missing: {reference}")
            if names[bundled].file_size != reference.stat().st_size:
                raise AssertionError(
                    f"{apk.name}: packaged {model_name} does not match local model size"
                )
    return apk.stat().st_size


def verify_build(
    universal: Path,
    split_dir: Path,
    model_dir: Path,
) -> tuple[int, dict[str, int]]:
    expected = set(ARCHITECTURES)
    baseline = inspect_apk(universal, model_dir, expected)
    split_sizes = {}
    for abi, filename in ARCHITECTURES.items():
        amount = inspect_apk(split_dir / filename, model_dir, {abi})
        if amount >= baseline:
            raise AssertionError(
                f"{filename} ({amount} bytes) is not smaller than universal "
                f"({baseline} bytes)"
            )
        split_sizes[abi] = amount
    return baseline, split_sizes


def format_report(universal: int, sizes: dict[str, int]) -> str:
    to_mb = lambda value: f"{value / 1_000_000:.1f} MB"
    lines = [
        "## Mushaf APK size comparison",
        "",
        "Both packages include the entire verified Whisper Tiny offline model.",
        "Only a device's required native libraries are included in a split APK.",
        "",
        "| Release APK | File size | Saved vs universal |",
        "|---|---:|---:|",
        f"| Universal | {to_mb(universal)} | Baseline |",
    ]
    for abi, amount in sizes.items():
        percent = 100 * (universal - amount) / universal
        lines.append(
            f"| {abi} | {to_mb(amount)} | {to_mb(universal - amount)} ({percent:.1f}%) |"
        )
    lines.extend([
        "",
        "These are APK file bytes, not the Play Store delivery size. "
        "All GitHub Actions release APKs use DEBUG signing; they are not "
        "production-ready and might not upgrade an existing install.",
        "",
    ])
    return "\n".join(lines)


def main() -> None:
    root = Path(__file__).resolve().parents[1]
    universal = root / "build/mushaf-universal/app-release.apk"
    splits = root / "build/app/outputs/flutter-apk"
    model_dir = root / "assets/models/whisper_tiny"
    baseline, reduced = verify_build(universal, splits, model_dir)
    report = format_report(baseline, reduced)
    print(report)
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a", encoding="utf-8") as output:
            output.write(report + "\n")


if __name__ == "__main__":
    main()
