/// A compact, offline-only collection of invocations with explicit sources.
///
/// Arabic from hadith is transcribed as a short invocation, not the full
/// narration. Quranic invocations may be a clearly indicated excerpt of an
/// ayah. Transliteration is a reading aid, not a substitute for Arabic.
class DailyDua {
  const DailyDua({
    required this.id,
    required this.title,
    required this.titleEn,
    required this.category,
    required this.arabic,
    required this.latin,
    required this.meaning,
    required this.meaningEn,
    required this.source,
    required this.sourceUrl,
  });

  final String id, title, titleEn, category, arabic, latin, meaning,
      meaningEn, source, sourceUrl;
}

abstract final class DailyDuaCatalog {
  static const categories = <String>[
    'Semua',
    'Makan',
    'Tidur',
    'Kebersihan',
    'Aktivitas',
    'Al-Qur’an',
    'Keluarga',
  ];

  static const items = <DailyDua>[
    DailyDua(
      id: 'sebelum-makan',
      title: 'Sebelum Makan',
      titleEn: 'Before eating',
      category: 'Makan',
      arabic: 'بِسْمِ اللَّهِ',
      latin: 'Bismillāh.',
      meaning: 'Dengan nama Allah.',
      meaningEn: 'In the name of Allah.',
      source: 'Jami’ at-Tirmidhi 1858',
      sourceUrl: 'https://sunnah.com/tirmidhi/25/75',
    ),
    DailyDua(
      id: 'lupa-bismillah-makan',
      title: 'Jika Lupa Membaca Bismillah Saat Makan',
      titleEn: 'If you forgot Bismillah before eating',
      category: 'Makan',
      arabic: 'بِسْمِ اللَّهِ فِي أَوَّلِهِ وَآخِرِهِ',
      latin: 'Bismillāhi fī awwalihi wa ākhirih.',
      meaning: 'Dengan nama Allah pada awal dan akhirnya.',
      meaningEn: 'In the name of Allah at its beginning and its end.',
      source: 'Jami’ at-Tirmidhi 1858',
      sourceUrl: 'https://sunnah.com/tirmidhi/25/75',
    ),
    DailyDua(
      id: 'sebelum-tidur',
      title: 'Sebelum Tidur',
      titleEn: 'Before sleeping',
      category: 'Tidur',
      arabic: 'بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا',
      latin: 'Bismikallāhumma amūtu wa aḥyā.',
      meaning: 'Dengan nama-Mu, ya Allah, aku mati dan aku hidup.',
      meaningEn: 'In Your name, O Allah, I die and I live.',
      source: 'Sahih al-Bukhari 6324',
      sourceUrl: 'https://sunnah.com/bukhari/80/21',
    ),
    DailyDua(
      id: 'bangun-tidur',
      title: 'Bangun Tidur',
      titleEn: 'Upon waking',
      category: 'Tidur',
      arabic: 'الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ',
      latin: 'Alḥamdulillāhilladzī aḥyānā ba’da mā amātanā wa ilaihin-nusyūr.',
      meaning: 'Segala puji bagi Allah yang telah menghidupkan kami setelah mematikan kami (tidur), dan kepada-Nya kebangkitan.',
      meaningEn: 'Praise be to Allah who gave us life after causing us to die (sleep), and to Him is the resurrection.',
      source: 'Sahih al-Bukhari 6324',
      sourceUrl: 'https://sunnah.com/bukhari/80/21',
    ),
    DailyDua(
      id: 'masuk-kamar-mandi',
      title: 'Sebelum Masuk Kamar Mandi',
      titleEn: 'Before entering the bathroom',
      category: 'Kebersihan',
      arabic: 'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْخُبُثِ وَالْخَبَائِثِ',
      latin: 'Allāhumma innī a’ūdzu bika minal-khubutsi wal-khabā’its.',
      meaning: 'Ya Allah, aku berlindung kepada-Mu dari keburukan dan setan laki-laki serta perempuan.',
      meaningEn: 'O Allah, I seek refuge in You from evil and from male and female devils.',
      source: 'Sahih al-Bukhari 142',
      sourceUrl: 'https://sunnah.com/bukhari/4/8',
    ),
    DailyDua(
      id: 'keluar-kamar-mandi',
      title: 'Sesudah Keluar Kamar Mandi',
      titleEn: 'After leaving the bathroom',
      category: 'Kebersihan',
      arabic: 'غُفْرَانَكَ',
      latin: 'Ghufrānak.',
      meaning: 'Aku memohon ampunan-Mu.',
      meaningEn: 'I seek Your forgiveness.',
      source: 'Sunan Abi Dawud 30',
      sourceUrl: 'https://sunnah.com/abudawud/1/30',
    ),
    DailyDua(
      id: 'keluar-rumah',
      title: 'Keluar Rumah',
      titleEn: 'Leaving home',
      category: 'Aktivitas',
      arabic: 'بِسْمِ اللَّهِ تَوَكَّلْتُ عَلَى اللَّهِ لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
      latin: 'Bismillāhi tawakkaltu ’alallāh, lā ḥaula wa lā quwwata illā billāh.',
      meaning: 'Dengan nama Allah, aku bertawakal kepada Allah. Tidak ada daya dan kekuatan kecuali dengan pertolongan Allah.',
      meaningEn: 'In Allah’s name, I rely upon Allah. There is no might and no power except through Allah.',
      source: 'Sunan Abi Dawud 5095',
      sourceUrl: 'https://sunnah.com/abudawud:5095',
    ),
    DailyDua(
      id: 'menambah-ilmu',
      title: 'Memohon Tambahan Ilmu',
      titleEn: 'Seeking more knowledge',
      category: 'Al-Qur’an',
      arabic: 'رَبِّ زِدْنِي عِلْمًا',
      latin: 'Rabbi zidnī ’ilmā.',
      meaning: 'Wahai Tuhanku, tambahkanlah ilmu kepadaku.',
      meaningEn: 'My Lord, increase me in knowledge.',
      source: 'QS. Taha 20:114 (petikan ayat)',
      sourceUrl: 'https://quran.com/20/114',
    ),
    DailyDua(
      id: 'untuk-orang-tua',
      title: 'Memohon Rahmat untuk Orang Tua',
      titleEn: 'Mercy for parents',
      category: 'Keluarga',
      arabic: 'رَبِّ ارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا',
      latin: 'Rabbirḥamhumā kamā rabbayānī ṣaghīrā.',
      meaning: 'Wahai Tuhanku, sayangilah keduanya sebagaimana mereka menyayangiku ketika kecil.',
      meaningEn: 'My Lord, have mercy upon them as they raised me when I was small.',
      source: 'QS. Al-Isra 17:24 (petikan ayat)',
      sourceUrl: 'https://quran.com/17/24',
    ),
    DailyDua(
      id: 'kebaikan-dunia-akhirat',
      title: 'Kebaikan Dunia dan Akhirat',
      titleEn: 'Good in this life and the next',
      category: 'Al-Qur’an',
      arabic: 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
      latin: 'Rabbanā ātinā fid-dunyā ḥasanah, wa fil-ākhirati ḥasanah, wa qinā ’adzāban-nār.',
      meaning: 'Ya Tuhan kami, berilah kami kebaikan di dunia dan kebaikan di akhirat, serta lindungilah kami dari azab neraka.',
      meaningEn: 'Our Lord, grant us good in this world and good in the Hereafter, and protect us from the Fire.',
      source: 'QS. Al-Baqarah 2:201 (petikan ayat)',
      sourceUrl: 'https://quran.com/2/201',
    ),
    DailyDua(
      id: 'memohon-ampun',
      title: 'Memohon Ampunan',
      titleEn: 'Seeking forgiveness',
      category: 'Al-Qur’an',
      arabic: 'رَبَّنَا ظَلَمْنَا أَنْفُسَنَا وَإِنْ لَمْ تَغْفِرْ لَنَا وَتَرْحَمْنَا لَنَكُونَنَّ مِنَ الْخَاسِرِينَ',
      latin: 'Rabbanā ẓalamnā anfusanā, wa illam taghfir lanā wa tarḥamnā lanakūnanna minal-khāsirīn.',
      meaning: 'Ya Tuhan kami, kami telah menzalimi diri sendiri. Jika Engkau tidak mengampuni dan merahmati kami, pasti kami termasuk orang yang rugi.',
      meaningEn: 'Our Lord, we have wronged ourselves. Unless You forgive us and have mercy on us, we will surely be among the losers.',
      source: 'QS. Al-A’raf 7:23 (petikan ayat)',
      sourceUrl: 'https://quran.com/7/23',
    ),
    DailyDua(
      id: 'keluarga',
      title: 'Kebaikan Keluarga',
      titleEn: 'Blessings for family',
      category: 'Keluarga',
      arabic: 'رَبَّنَا هَبْ لَنَا مِنْ أَزْوَاجِنَا وَذُرِّيَّاتِنَا قُرَّةَ أَعْيُنٍ وَاجْعَلْنَا لِلْمُتَّقِينَ إِمَامًا',
      latin: 'Rabbanā hab lanā min azwājinā wa dzurriyyātinā qurrata a’yunin waj’alnā lil-muttaqīna imāmā.',
      meaning: 'Ya Tuhan kami, anugerahkanlah kepada kami pasangan dan keturunan sebagai penyejuk hati, dan jadikanlah kami teladan bagi orang yang bertakwa.',
      meaningEn: 'Our Lord, grant us from our spouses and offspring comfort to our eyes, and make us an example for the mindful.',
      source: 'QS. Al-Furqan 25:74 (petikan ayat)',
      sourceUrl: 'https://quran.com/25/74',
    ),
  ];

  static DailyDua? find(String id) {
    for (final dua in items) {
      if (dua.id == id) return dua;
    }
    return null;
  }

  static String normalize(String input) => input.toLowerCase()
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
      // Treat Latin vowels with macrons the same as their plain forms.
      .replaceAll(RegExp(r'[āáàâä]'), 'a')
      .replaceAll(RegExp(r'[īíìîï]'), 'i')
      .replaceAll(RegExp(r'[ūúùûü]'), 'u')
      .replaceAll('ḥ', 'h')
      .replaceAll('ṣ', 's')
      .replaceAll('ẓ', 'z')
      .replaceAll('ḍ', 'd')
      .trim();

  static List<DailyDua> filter({
    String query = '',
    String category = 'Semua',
    bool favoritesOnly = false,
    Set<String> favoriteIds = const {},
    List<DailyDua> extraItems = const [],
  }) {
    final needle = normalize(query);
    return [
      for (final dua in [...items, ...extraItems])
        if ((category == 'Semua' || dua.category == category) &&
            (!favoritesOnly || favoriteIds.contains(dua.id)) &&
            (needle.isEmpty ||
                normalize(dua.title).contains(needle) ||
                normalize(dua.titleEn).contains(needle) ||
                normalize(dua.arabic).contains(needle) ||
                normalize(dua.latin).contains(needle) ||
                normalize(dua.meaning).contains(needle) ||
                normalize(dua.meaningEn).contains(needle)))
          dua,
    ];
  }
}
