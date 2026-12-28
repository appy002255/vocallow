const _syllableOverrides = <String, List<String>>{
  'acknowledge': <String>['ac', 'knowl', 'edge'],
};

/// Lightweight English syllable splitter for base words that do not have
/// prefix/root/suffix morphemes (e.g., `above` -> `['a', 'bove']`,
/// `apple` -> `['ap', 'ple']`, `garden` -> `['gar', 'den']`).
List<String> splitEnglishSyllables(String rawWord) {
  final cleaned = rawWord
      .replaceAll(RegExp(r'\([^)]*\)'), '')
      .trim()
      .toLowerCase();
  if (cleaned.isEmpty) return const <String>[];

  final override = _syllableOverrides[cleaned];
  if (override != null) return override;

  // Multi-word phrases or hyphenated words split naturally on separators first.
  if (cleaned.contains(' ') || cleaned.contains('-')) {
    return cleaned
        .split(RegExp(r'[\s\-]+'))
        .where((s) => s.isNotEmpty)
        .toList(growable: false);
  }

  if (cleaned.length <= 3 || !RegExp(r'^[a-z]+$').hasMatch(cleaned)) {
    return <String>[cleaned];
  }

  bool isVowel(String ch) => 'aeiouy'.contains(ch);

  // Locate vowel-cluster nuclei (ignoring silent final 'e' unless word ends in C+le).
  final nuclei = <({int start, int end})>[];
  var i = 0;
  while (i < cleaned.length) {
    if (isVowel(cleaned[i])) {
      final start = i;
      while (i < cleaned.length && isVowel(cleaned[i])) {
        i++;
      }
      nuclei.add((start: start, end: i));
    } else {
      i++;
    }
  }

  // Drop trailing silent 'e' nucleus if there is an earlier vowel and it's not consonant + 'le'.
  if (nuclei.length > 1) {
    final last = nuclei.last;
    final isTrailingSingleE =
        last.start == cleaned.length - 1 && cleaned[last.start] == 'e';
    final isConsonantLe = cleaned.length >= 3 &&
        cleaned.endsWith('le') &&
        !isVowel(cleaned[cleaned.length - 3]);
    if (isTrailingSingleE && !isConsonantLe) {
      nuclei.removeLast();
    }
  }

  if (nuclei.length <= 1) {
    return <String>[cleaned];
  }

  const onsetBlends = <String>{
    'bl', 'br', 'ch', 'cl', 'cr', 'dr', 'fl', 'fr', 'gh', 'gl', 'gr',
    'ph', 'pl', 'pr', 'sc', 'sh', 'sk', 'sl', 'sm', 'sn', 'sp', 'st',
    'sw', 'th', 'tr', 'tw', 'wh', 'wr',
  };
  const inseparableDigraphs = <String>{
    'ck', 'ch', 'gh', 'sh', 'th', 'ph', 'wh', 'ng', 'qu',
  };

  final cuts = <int>[];
  for (var k = 0; k < nuclei.length - 1; k++) {
    final cStart = nuclei[k].end;
    final cEnd = nuclei[k + 1].start;
    final cLen = cEnd - cStart;
    if (cLen <= 0) {
      cuts.add(cStart);
    } else if (cLen == 1) {
      cuts.add(cStart);
    } else if (cLen == 2) {
      final pair = cleaned.substring(cStart, cEnd);
      if (pair == 'ck') {
        cuts.add(cEnd);
      } else if (onsetBlends.contains(pair)) {
        cuts.add(cStart);
      } else {
        cuts.add(cStart + 1);
      }
    } else {
      final firstTwo = cleaned.substring(cStart, cStart + 2);
      final lastTwo = cleaned.substring(cEnd - 2, cEnd);
      if (onsetBlends.contains(lastTwo) &&
          (!inseparableDigraphs.contains(firstTwo) || cEnd - 2 >= cStart + 2)) {
        cuts.add(cEnd - 2);
      } else if (inseparableDigraphs.contains(firstTwo)) {
        cuts.add(cStart + 2);
      } else {
        cuts.add(cStart + 1);
      }
    }
  }

  final parts = <String>[];
  var prev = 0;
  for (final cut in cuts) {
    if (cut > prev && cut < cleaned.length) {
      parts.add(cleaned.substring(prev, cut));
      prev = cut;
    }
  }
  if (prev < cleaned.length) {
    parts.add(cleaned.substring(prev));
  }
  return parts.isEmpty ? <String>[cleaned] : parts;
}
