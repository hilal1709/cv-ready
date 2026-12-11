import '../data/models.dart';

extension ResumeOrder on ResumeData {
  bool sortExperiencesNewestFirst() => _sort(experiences, (e) => _period(e.start, e.end, current: e.current));

  bool sortEducationNewestFirst() => _sort(education, (e) => _period(e.start, e.end));

  bool sortCertificationsNewestFirst() => _sort(certifications, (c) => (_date(c.year), 0));
}

// Keep equal dates in their original order, including entries with no date.
bool _sort<T>(List<T> entries, (int, int) Function(T) key) {
  final ranked = [for (final (i, item) in entries.indexed) (index: i, item: item, date: key(item))];
  ranked.sort((a, b) {
    final end = b.date.$1.compareTo(a.date.$1);
    if (end != 0) return end;
    final start = b.date.$2.compareTo(a.date.$2);
    return start != 0 ? start : a.index.compareTo(b.index);
  });
  if (ranked.indexed.every((entry) => entry.$1 == entry.$2.index)) return false;
  entries.setAll(0, ranked.map((entry) => entry.item));
  return true;
}

final _ongoing = RegExp(r'\b(present|current|ongoing|sekarang|saat ini|kini)\b', caseSensitive: false);

(int, int) _period(String start, String end, {bool current = false}) {
  final from = _date(start);
  if (current || _ongoing.hasMatch(end)) return (1000000, from);
  final until = _date(end);
  return (until == 0 ? from : until, from);
}

final _year = RegExp(r'\b[1-9]\d{3}\b');
final _monthName = RegExp(r'[a-z]{3,}');
final _monthBefore = RegExp(r'\b(0?[1-9]|1[0-2])[-/.]$');
final _monthAfter = RegExp(r'^[-/.](0?[1-9]|1[0-2])\b');

// Free-text fields accept a year, Indonesian/English month names, MM/YYYY or YYYY-MM.
int _date(String value) {
  final year = _year.firstMatch(value);
  if (year == null) return 0;
  final before = _monthBefore.firstMatch(value.substring(0, year.start));
  final after = _monthAfter.firstMatch(value.substring(year.end));
  var month = int.parse(before?[1] ?? after?[1] ?? '0');
  for (final word in _monthName.allMatches(value.toLowerCase())) {
    month = switch (word[0]!.substring(0, 3)) {
      'jan' => 1,
      'feb' => 2,
      'mar' => 3,
      'apr' => 4,
      'mei' || 'may' => 5,
      'jun' => 6,
      'jul' => 7,
      'agu' || 'aug' => 8,
      'sep' => 9,
      'okt' || 'oct' => 10,
      'nov' => 11,
      'des' || 'dec' => 12,
      _ => month,
    };
  }
  return int.parse(year[0]!) * 100 + month;
}
