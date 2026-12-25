class WordMeaning {
  final String word;
  final String meaning;

  const WordMeaning({
    required this.word,
    required this.meaning,
  });

  factory WordMeaning.fromJson(Map<String, dynamic> json) => WordMeaning(
        word: (json['word'] ?? '').toString(),
        meaning: (json['meaning'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'word': word,
        'meaning': meaning,
      };
}

class HadithCategory {
  final String id;
  final String title;
  final int count;
  final String? parentId;

  const HadithCategory({
    required this.id,
    required this.title,
    required this.count,
    this.parentId,
  });

  factory HadithCategory.fromJson(Map<String, dynamic> json) => HadithCategory(
        id: (json['id'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        count: int.tryParse((json['hadeeths_count'] ?? '0').toString()) ?? 0,
        parentId: json['parent_id']?.toString(),
      );
}

class HadithSummary {
  final String id;
  final String title;

  const HadithSummary({
    required this.id,
    required this.title,
  });

  factory HadithSummary.fromJson(Map<String, dynamic> json) => HadithSummary(
        id: (json['id'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
      );
}

class HadithDetail {
  final String id;
  final String title;
  final String text;
  final String attribution;
  final String grade;
  final String explanation;
  final List<String> hints;
  final List<WordMeaning> wordsMeanings;
  final String? reference;
  final String sourceName;

  const HadithDetail({
    required this.id,
    required this.title,
    required this.text,
    required this.attribution,
    required this.grade,
    required this.explanation,
    this.hints = const [],
    this.wordsMeanings = const [],
    this.reference,
    this.sourceName = 'موسوعة الأحاديث النبوية',
  });

  factory HadithDetail.fromHadeethEncJson(Map<String, dynamic> json) {
    final rawWords = (json['words_meanings'] as List<dynamic>?) ?? const [];
    final rawHints = (json['hints'] as List<dynamic>?) ?? const [];
    return HadithDetail(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      text: (json['hadeeth'] ?? '').toString(),
      attribution: (json['attribution'] ?? '').toString(),
      grade: (json['grade'] ?? '').toString(),
      explanation: (json['explanation'] ?? '').toString(),
      hints: rawHints.map((e) => e.toString()).toList(),
      wordsMeanings: rawWords
          .whereType<Map<String, dynamic>>()
          .map(WordMeaning.fromJson)
          .toList(),
      reference: json['reference']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'hadeeth': text,
        'attribution': attribution,
        'grade': grade,
        'explanation': explanation,
        'hints': hints,
        'words_meanings': wordsMeanings.map((e) => e.toJson()).toList(),
        'reference': reference,
        'sourceName': sourceName,
      };
}

class BookHadith {
  final int number;
  final String text;
  final String grade;
  final String bookName;

  const BookHadith({
    required this.number,
    required this.text,
    this.grade = '',
    required this.bookName,
  });

  factory BookHadith.fromCompactJson(
    Map<String, dynamic> json,
    String bookName,
  ) {
    return BookHadith(
      number: (json['n'] as num?)?.toInt() ?? 0,
      text: (json['t'] ?? '').toString(),
      grade: (json['g'] ?? '').toString(),
      bookName: bookName,
    );
  }
}
