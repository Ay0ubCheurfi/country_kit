import 'diacritics.dart';

/// One record of a relevance-ranked search index: [value]'s pre-folded
/// searchable text, plus its position in the source list so ties can break
/// deterministically.
///
/// Shared by [Countries.search] and [SpecialFlags.search] so both rank with
/// identical scoring bands.
class SearchEntry<T> {
  SearchEntry({
    required this.index,
    required this.value,
    required String name,
    String? native,
    Iterable<String> alternates = const [],
    List<String> codes = const [],
    this.dial,
  })  : name = foldDiacritics(name),
        native = native == null ? null : foldDiacritics(native),
        alternates = {
          for (final a in alternates) foldDiacritics(a),
        }.toList(growable: false),
        codes = [for (final c in codes) c.toLowerCase()];

  /// Position in the (name-sorted) source list; the tie-break key.
  final int index;
  final T value;
  final String name;
  final String? native;

  /// Secondary searchable strings: name translations for countries, aliases
  /// for special flags. Folded and deduplicated.
  final List<String> alternates;

  /// Codes matched by equality only — substring matching on 2-3 letter codes
  /// would flood results.
  final List<String> codes;
  final String? dial;

  /// Relevance of this entry for the already-folded [q]; 0 means no match.
  ///
  /// Bands are coarse and ordered by how strong a signal each field is. The
  /// first band that matches wins, so an entry never scores twice.
  int score(String q) {
    for (final code in codes) {
      if (code == q) return 100;
    }

    final dial = this.dial;
    if (dial != null && (dial == q || dial == '+$q')) return 95;

    if (name == q) return 90;
    if (name.startsWith(q)) return 80;
    // Word-prefix: makes 'ind' rank India above "British Indian Ocean
    // Territory", and 'states'/'islands'/'guinea' behave as users expect.
    if (_hasWordStart(name, q)) return 70;
    if (name.contains(q)) return 60;

    final native = this.native;
    if (native != null) {
      if (native.startsWith(q)) return 50;
      if (native.contains(q)) return 45;
    }

    var best = 0;
    for (final t in alternates) {
      if (t.startsWith(q)) {
        best = 40;
        break;
      }
      if (t.contains(q)) best = 35;
    }
    if (best > 0) return best;

    if (dial != null && dial.contains(q)) return 20;
    return 0;
  }

  /// Whether any word of [text] (after a space or hyphen) starts with [q].
  static bool _hasWordStart(String text, String q) {
    for (var i = 0; i < text.length - 1; i++) {
      final c = text.codeUnitAt(i);
      if (c == 0x20 || c == 0x2D) {
        if (text.startsWith(q, i + 1)) return true;
      }
    }
    return false;
  }
}

/// Entries of [index] matching [query], most relevant first, unmodifiable.
/// Empty query returns an empty list.
List<T> searchRanked<T>(List<SearchEntry<T>> index, String query) {
  final q = foldDiacritics(query.trim());
  if (q.isEmpty) return const [];

  final matches = <({int score, SearchEntry<T> entry})>[];
  for (final entry in index) {
    final score = entry.score(q);
    if (score > 0) matches.add((score: score, entry: entry));
  }
  // List.sort is an introsort and is NOT stable, so ties must be broken
  // explicitly or the order within a score band varies between runs.
  // `index` is the position in the source list, which is name-sorted.
  matches.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    return byScore != 0 ? byScore : a.entry.index.compareTo(b.entry.index);
  });
  return List.unmodifiable(matches.map((m) => m.entry.value));
}
