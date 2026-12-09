"""Fast fixture checks for the APK size/ABI verifier (no Flutter SDK needed)."""
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from zipfile import ZipFile

from check_apk_sizes import (
    ARCHITECTURES, MODEL_FILES, MODEL_ROOT, format_report, inspect_apk,
    verify_build,
)


def fake_apk(path: Path, abis: set[str], model: bool = True) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with ZipFile(path, "w") as output:
        for abi in abis:
            output.writestr(f"lib/{abi}/libflutter.so", b"native-library" * 150)
            output.writestr(f"lib/{abi}/libapp.so", b"dart-application" * 150)
        if model:
            for file in MODEL_FILES:
                output.writestr(f"{MODEL_ROOT}/{file}", b"verified-model")


class ApkSizeVerifierTests(unittest.TestCase):
    def setUp(self):
        self.tmp = TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.models = self.root / "model"
        self.models.mkdir()
        for name in MODEL_FILES:
            (self.models / name).write_bytes(b"verified-model")
        self.universal = self.root / "universal.apk"
        self.splits = self.root / "split"
        fake_apk(self.universal, set(ARCHITECTURES))
        for abi, filename in ARCHITECTURES.items():
            fake_apk(self.splits / filename, {abi})

    def test_valid_per_abi_build_keeps_model_and_saves_bytes(self):
        original, split = verify_build(self.universal, self.splits, self.models)
        self.assertEqual(set(split), set(ARCHITECTURES))
        self.assertTrue(all(n < original for n in split.values()))
        report = format_report(original, split)
        self.assertIn("arm64-v8a", report)
        self.assertIn("Whisper Tiny", report)

    def test_missing_model_fails_instead_of_claiming_savings(self):
        fake_apk(self.splits / ARCHITECTURES["arm64-v8a"], {"arm64-v8a"}, False)
        with self.assertRaisesRegex(AssertionError, "missing offline AI"):
            verify_build(self.universal, self.splits, self.models)

    def test_not_really_split_fails(self):
        fake_apk(
            self.splits / ARCHITECTURES["arm64-v8a"],
            {"arm64-v8a", "x86_64"},
        )
        with self.assertRaisesRegex(AssertionError, "Flutter native ABIs"):
            verify_build(self.universal, self.splits, self.models)

    def test_package_model_sizes_must_match_verified_files(self):
        (self.models / MODEL_FILES[0]).write_bytes(b"tampered")
        with self.assertRaisesRegex(AssertionError, "does not match"):
            inspect_apk(self.universal, self.models, set(ARCHITECTURES))

    def test_missing_split_apk_is_error(self):
        (self.splits / ARCHITECTURES["x86_64"]).unlink()
        with self.assertRaisesRegex(AssertionError, "APK is missing"):
            verify_build(self.universal, self.splits, self.models)


if __name__ == "__main__":
    unittest.main()
