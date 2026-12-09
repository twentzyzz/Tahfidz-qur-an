# Tajwid Berwarna — provenance, mapping, validation

## Provenance

- Corpus: https://github.com/quran-ws/quran-tajweed
- Pinned upstream commit: b8e45f4e0a10fc72ffb31568db0e0309d5195c05 (2026-11-23).
- Source files: editions/uthmani-hafs.json, packages/annotations/uthmani-hafs.json, packages/rules/rules.json
- Edition: Hafs an Asim, uthmani-hafs; corpus version 0.4.2.
- License: CC BY 4.0, https://creativecommons.org/licenses/by/4.0/
- Canonical edition SHA-256: b5d29736bb3ef49d9d331c4e60a59d83fe899b921e9e8dc35911bd4a18ce55f3
- Documentation: https://quran.ws/docs/build/tajweed/

This project retains upstream attribution. Every Uthmani Hafs ayah uses
exactly the source string for which the source annotations were computed.
The primary Quran, 30 Juz, memorization, search, and quiz readers now use this exact verified Uthmani Hafs Arabic source. EQuran.id remains the source for Indonesian translations and reciter URLs. Stable surah:ayah IDs are unchanged.

## Derived offline asset

The file assets/tajweed/uthmani_hafs_0_4_2.json is shared by the main reader and Tajwid Berwarna, and contains 6,236 rows:
"surah:ayah": ["unchanged Arabic source edition", [[start, end, group], ...]].

Seven selected category groups:
0 iqlab; 1 ikhfa; 2 idgham; 3 ghunnah (noon/meem mushaddadah);
4 qalqalah; 5 madd; 6 izhar.

Original rule ids map to source hukum and its topic. Categories are
classified by these identifiers, not inferred from the displayed Arabic.
Spans from unselected rules are omitted. When source rules overlap,
the order above determines display priority. Adjacent runs of the same
category are compacted to reduce file size. Original text is never
rewritten, transliterated or normalized.

This is NOT complete Tajwid coverage and not pronunciation grading.
Some rules and stop-dependent conditions are not annotated; the upstream
source also documents outstanding scholarly audit questions.

## Automated verification

- Count 6,236 verses in reference order from 1:1 through 114:6.
- Calculate SHA-256 at runtime and in tests over the UTF-8 canonical edition: numeric-ordered
  records (reference + U+0000 + Arabic text) joined by U+0001, without a
  trailing separator. It must match the digest above.
- Check every span lies within the source text and does not overlap.
- Reassemble every colored span and confirm exact text preservation.
- Check turning colors off leaves one unaltered Arabic text span.
- Widget smoke test checks navigation from the existing surah reader.
- QuranRepository.surah() validates sequence and reads Arabic only from TajweedRepository; no silent fallback to a different source for missing verses.
- Regression tests compare every primary Arabic verse against the verified edition, preserving translations and six qari audio mappings.
- Manual Android verification remains required for colored Arabic layout, the
  toggle, tapping colored spans/legend, dark mode and narrow screens.

If the data does not validate, display a failure message rather than
assigning a guessed color. A source upgrade must be pinned and re-tested.

## Android Studio smoke checklist

On branch feature/rasm-utsmani-hafs-pembaca-utama, launch the app and open
Al-Qur'an → Al-Fatihah → palette (Tajwid Berwarna). Check that the Arabic text
is visible, category colors and the explanation sheet work, and turning colors
off does not change any Arabic letters. Repeat on Al-Baqarah and An-Nas,
dark mode and a narrow emulator screen. Navigate back and compare the normal
Mushaf, 30 Juz, and Hafalan for the same Uthmani Hafs text. Confirm qari audio,
Indonesian translation, memorization marks, and existing auto-slide still work.
