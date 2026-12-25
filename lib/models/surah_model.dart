class AyahModel {
  final int numberInSurah;
  final String text;
  final int juz;
  final int page;
  final int hizbQuarter;
  final bool isSajda;

  const AyahModel({
    required this.numberInSurah,
    required this.text,
    required this.juz,
    required this.page,
    required this.hizbQuarter,
    this.isSajda = false,
  });

  factory AyahModel.fromCompactJson(Map<String, dynamic> json) {
    return AyahModel(
      numberInSurah: json['n'] as int,
      text: json['t'] as String,
      juz: (json['j'] as int?) ?? 1,
      page: (json['p'] as int?) ?? 1,
      hizbQuarter: (json['h'] as int?) ?? 1,
      isSajda: (json['sj'] as bool?) ?? false,
    );
  }

  /// إزالة البسملة المدمجة في أول آية من كل سورة (ما عدا الفاتحة والتوبة)
  String displayText(int surahNumber) {
    if (surahNumber == 1 || surahNumber == 9 || numberInSurah != 1) {
      return text;
    }
    const basmala1 = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ ';
    const basmala2 = 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ';
    if (text.startsWith(basmala1)) {
      return text.substring(basmala1.length).trim();
    }
    if (text.startsWith(basmala2)) {
      return text.substring(basmala2.length).trim();
    }
    return text;
  }
}

class SurahModel {
  final int number;
  final String arabicName;
  final String englishName;
  final String revelationType; // Meccan | Medinan
  final List<AyahModel> ayahs;

  const SurahModel({
    required this.number,
    required this.arabicName,
    required this.englishName,
    required this.revelationType,
    required this.ayahs,
  });

  bool get isMeccan => revelationType.toLowerCase() == 'meccan';
  String get revelationLabel => isMeccan ? 'مكية' : 'مدنية';
  int get ayahCount => ayahs.length;
  int get startJuz => ayahs.isNotEmpty ? ayahs.first.juz : 1;
  int get startPage => ayahs.isNotEmpty ? ayahs.first.page : 1;

  String get cleanName => arabicName
      .replaceAll('سُورَةُ ', '')
      .replaceAll('سورة ', '')
      .trim();

  factory SurahModel.fromCompactJson(Map<String, dynamic> json) {
    final ayahList = (json['a'] as List<dynamic>)
        .map((e) => AyahModel.fromCompactJson(e as Map<String, dynamic>))
        .toList();
    return SurahModel(
      number: json['n'] as int,
      arabicName: json['ar'] as String,
      englishName: json['en'] as String,
      revelationType: json['type'] as String,
      ayahs: ayahList,
    );
  }
}

class BookmarkModel {
  final String id; // "surah:ayah"
  final int surahNumber;
  final String surahName;
  final int ayahNumber;
  final String ayahPreview;
  final DateTime createdAt;

  const BookmarkModel({
    required this.id,
    required this.surahNumber,
    required this.surahName,
    required this.ayahNumber,
    required this.ayahPreview,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'surahNumber': surahNumber,
        'surahName': surahName,
        'ayahNumber': ayahNumber,
        'ayahPreview': ayahPreview,
        'createdAt': createdAt.toIso8601String(),
      };

  factory BookmarkModel.fromJson(Map<String, dynamic> json) => BookmarkModel(
        id: json['id'] as String,
        surahNumber: json['surahNumber'] as int,
        surahName: json['surahName'] as String,
        ayahNumber: json['ayahNumber'] as int,
        ayahPreview: json['ayahPreview'] as String,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
