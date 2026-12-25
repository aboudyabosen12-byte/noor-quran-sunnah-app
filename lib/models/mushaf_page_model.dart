/// نموذج السطر والكلمة في مصحف المدينة الشريف (15 سطراً مطابقة للمطبوع 100%)
class MushafWordToken {
  final int surahNumber;
  final int ayahNumber;
  final bool isAyahEnd;
  final String text;

  const MushafWordToken({
    required this.surahNumber,
    required this.ayahNumber,
    required this.isAyahEnd,
    required this.text,
  });

  factory MushafWordToken.fromCompactList(List<dynamic> list) {
    return MushafWordToken(
      surahNumber: list[0] as int,
      ayahNumber: list[1] as int,
      isAyahEnd: (list[2] as int) == 1,
      text: list[3] as String,
    );
  }
}

class MushafSurahStart {
  final int surahNumber;
  final int firstTextLine; // السطر الذي تبدأ فيه الآية الأولى (1..15)

  const MushafSurahStart({
    required this.surahNumber,
    required this.firstTextLine,
  });
}

class MushafPageLayout {
  final int pageNumber;
  final int juzNumber;
  final int rubElHizb;
  final List<MushafSurahStart> surahStarts;
  final Map<int, List<MushafWordToken>> lines;

  const MushafPageLayout({
    required this.pageNumber,
    required this.juzNumber,
    required this.rubElHizb,
    required this.surahStarts,
    required this.lines,
  });

  factory MushafPageLayout.fromJson(int page, Map<String, dynamic> json) {
    final starts = ((json['s'] as List<dynamic>?) ?? const [])
        .whereType<List<dynamic>>()
        .map((e) => MushafSurahStart(
              surahNumber: e[0] as int,
              firstTextLine: e[1] as int,
            ))
        .toList();

    final linesMap = <int, List<MushafWordToken>>{};
    for (final entry in ((json['l'] as List<dynamic>?) ?? const [])) {
      if (entry is List<dynamic> && entry.length == 2) {
        final lineNum = entry[0] as int;
        final tokens = (entry[1] as List<dynamic>)
            .whereType<List<dynamic>>()
            .map(MushafWordToken.fromCompactList)
            .toList();
        linesMap[lineNum] = tokens;
      }
    }

    return MushafPageLayout(
      pageNumber: page,
      juzNumber: (json['j'] as int?) ?? 1,
      rubElHizb: (json['h'] as int?) ?? 1,
      surahStarts: starts,
      lines: linesMap,
    );
  }
}
