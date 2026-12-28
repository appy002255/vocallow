import 'dart:convert';

import '../data/models/vocab_models.dart';

/// Parsed payload from either a compact `VL2:` share code, legacy
/// `VOCALLOW-LIST-1:` share code, or an exported `.json` word list file.
class DecodedWordListPayload {
  const DecodedWordListPayload({
    required this.name,
    required this.wordKeys,
    required this.sourceType,
  });

  final String name;
  final List<String> wordKeys;

  /// `'share_code_v2'`, `'share_code'`, or `'json_file'`.
  final String sourceType;
}

/// Result of extracting official Vocallow vocabulary from arbitrary raw text.
class TextExtractionResult {
  const TextExtractionResult({
    required this.matchedWords,
    required this.unmatchedTokens,
    required this.totalTokensScanned,
  });

  final List<VocabWord> matchedWords;
  final List<String> unmatchedTokens;
  final int totalTokensScanned;
}

/// Encodes/decodes Vocallow custom word lists for sharing (share codes & `.json`),
/// and extracts official 6,160 vocabulary words from pasted English paragraphs.
///
/// Never includes personal FSRS progress so shared lists stay clean and private.
class WordListTransferCodec {
  WordListTransferCodec._();

  static const String shareCodePrefix = 'VOCALLOW-LIST-1:';
  static const String compactPrefix = 'VL2:';
  static const String jsonFormatTag = 'vocallow_word_list';
  static const int currentVersion = 1;

  static final RegExp _compactCodePattern = RegExp(
    r'VL2:([A-Za-z0-9\-_=]+)',
  );

  static final RegExp _shareCodePattern = RegExp(
    r'VOCALLOW-LIST-1:([A-Za-z0-9\-_=]+)',
  );

  static List<String> _sortedUniqueKeys(List<VocabWord> dictionary) {
    final keys = dictionary.map((w) => w.wordKey).toSet().toList()..sort();
    return keys;
  }

  /// Deterministic 16-bit FNV-1a checksum over sorted dictionary keys.
  static int _dictChecksum16(List<String> sortedKeys) {
    var hash = 0x811c9dc5;
    for (final key in sortedKeys) {
      for (final unit in utf8.encode(key)) {
        hash ^= unit;
        hash = (hash * 0x01000193) & 0xFFFFFFFF;
      }
      hash ^= 0x0A;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return ((hash >> 16) ^ (hash & 0xFFFF)) & 0xFFFF;
  }

  static void _writeVarint(List<int> out, int value) {
    var v = value;
    while (v >= 0x80) {
      out.add((v & 0x7F) | 0x80);
      v >>= 7;
    }
    out.add(v);
  }

  static ({int value, int nextOffset})? _readVarint(
    List<int> bytes,
    int offset,
  ) {
    var result = 0;
    var shift = 0;
    var i = offset;
    while (i < bytes.length) {
      final b = bytes[i++];
      result |= (b & 0x7F) << shift;
      if ((b & 0x80) == 0) {
        return (value: result, nextOffset: i);
      }
      shift += 7;
      if (shift > 35) return null;
    }
    return null;
  }

  /// Encodes a [WordListModel] into an ultra-compact `VL2:` share code using
  /// sorted dictionary indices + delta varint compression (~88% shorter than v1).
  /// Falls back to legacy `VOCALLOW-LIST-1:` if [dictionary] is empty.
  static String encodeCompactShareCode(
    WordListModel list,
    List<VocabWord> dictionary,
  ) {
    if (dictionary.isEmpty) {
      return encodeShareCode(list);
    }
    final sortedKeys = _sortedUniqueKeys(dictionary);
    final indexByKey = <String, int>{
      for (var i = 0; i < sortedKeys.length; i++) sortedKeys[i]: i,
    };
    final indices = <int>[];
    final seen = <int>{};
    for (final k in list.wordKeys) {
      final idx = indexByKey[k];
      if (idx != null && seen.add(idx)) {
        indices.add(idx);
      }
    }
    indices.sort();

    final checksum = _dictChecksum16(sortedKeys);
    final nameBytes = utf8.encode(list.name.trim());
    final out = <int>[
      (checksum >> 8) & 0xFF,
      checksum & 0xFF,
    ];
    _writeVarint(out, nameBytes.length);
    out.addAll(nameBytes);
    _writeVarint(out, indices.length);
    var prev = 0;
    for (final idx in indices) {
      _writeVarint(out, idx - prev);
      prev = idx;
    }
    final b64 = base64Url.encode(out).replaceAll('=', '');
    return '$compactPrefix$b64';
  }

  /// Encodes a [WordListModel] into a legacy JSON-based share code.
  static String encodeShareCode(WordListModel list) {
    final payload = <String, dynamic>{
      'v': currentVersion,
      'n': list.name.trim(),
      'k': list.wordKeys.toSet().toList(growable: false),
    };
    final bytes = utf8.encode(jsonEncode(payload));
    final b64 = base64Url.encode(bytes).replaceAll('=', '');
    return '$shareCodePrefix$b64';
  }

  /// Encodes a [WordListModel] into a human-readable `.json` export string.
  static String encodeJsonFile(WordListModel list) {
    final payload = <String, dynamic>{
      'format': jsonFormatTag,
      'version': currentVersion,
      'name': list.name.trim(),
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'wordKeys': list.wordKeys.toSet().toList(growable: false),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Attempts to decode a `VL2:` compact share code, legacy `VOCALLOW-LIST-1:`
  /// share code, or JSON word list from [raw].
  /// Returns `null` if [raw] does not look like a shared list.
  static DecodedWordListPayload? tryDecode(
    String raw, {
    List<VocabWord> dictionary = const <VocabWord>[],
  }) {
    final cleaned = raw.replaceFirst('\uFEFF', '').trim();
    if (cleaned.isEmpty) return null;

    // 1. Try compact VL2 share code first (even embedded inside chat text).
    if (dictionary.isNotEmpty) {
      final v2Match = _compactCodePattern.firstMatch(cleaned);
      if (v2Match != null) {
        final decoded = _tryDecodeCompact(v2Match.group(1)!, dictionary);
        if (decoded != null) return decoded;
      }
    }

    // 2. Try legacy JSON share code (even if embedded inside chat text).
    final codeMatch = _shareCodePattern.firstMatch(cleaned);
    if (codeMatch != null) {
      final token = codeMatch.group(1)!;
      try {
        final normalized = base64Url.normalize(token);
        final decodedText = utf8.decode(base64Url.decode(normalized));
        final decoded = jsonDecode(decodedText);
        if (decoded is Map<String, dynamic>) {
          final parsed = _parseMap(decoded, sourceType: 'share_code');
          if (parsed != null) return parsed;
        }
      } catch (_) {
        // Malformed share code; fall through.
      }
    }

    // 3. Try raw JSON file / pasted JSON object.
    if (cleaned.startsWith('{') && cleaned.endsWith('}')) {
      try {
        final decoded = jsonDecode(cleaned);
        if (decoded is Map<String, dynamic>) {
          return _parseMap(decoded, sourceType: 'json_file');
        }
      } catch (_) {
        return null;
      }
    }

    return null;
  }

  static DecodedWordListPayload? _tryDecodeCompact(
    String token,
    List<VocabWord> dictionary,
  ) {
    try {
      final normalized = base64Url.normalize(token);
      final bytes = base64Url.decode(normalized);
      if (bytes.length < 4) return null;

      final sortedKeys = _sortedUniqueKeys(dictionary);
      final expectedChecksum = _dictChecksum16(sortedKeys);
      final actualChecksum = ((bytes[0] << 8) | bytes[1]) & 0xFFFF;
      if (actualChecksum != expectedChecksum) {
        return null;
      }

      var offset = 2;
      final nameLenRes = _readVarint(bytes, offset);
      if (nameLenRes == null) return null;
      final nameLen = nameLenRes.value;
      offset = nameLenRes.nextOffset;
      if (offset + nameLen > bytes.length) return null;
      final rawName =
          utf8.decode(bytes.sublist(offset, offset + nameLen)).trim();
      offset += nameLen;

      final countRes = _readVarint(bytes, offset);
      if (countRes == null) return null;
      final count = countRes.value;
      offset = countRes.nextOffset;

      final keys = <String>[];
      var prev = 0;
      for (var i = 0; i < count; i++) {
        final deltaRes = _readVarint(bytes, offset);
        if (deltaRes == null) return null;
        final idx = prev + deltaRes.value;
        offset = deltaRes.nextOffset;
        if (idx < 0 || idx >= sortedKeys.length) return null;
        keys.add(sortedKeys[idx]);
        prev = idx;
      }

      final safeName = rawName.isEmpty
          ? '匯入的清單'
          : (rawName.length > WordListModel.maxNameLength
              ? rawName.substring(0, WordListModel.maxNameLength)
              : rawName);

      return DecodedWordListPayload(
        name: safeName,
        wordKeys: keys,
        sourceType: 'share_code_v2',
      );
    } catch (_) {
      return null;
    }
  }

  static DecodedWordListPayload? _parseMap(
    Map<String, dynamic> map, {
    required String sourceType,
  }) {
    final rawKeys = map['wordKeys'] ?? map['k'];
    if (rawKeys is! List) return null;

    // Verify this is actually a list payload (not a full progress backup).
    final hasFormat = map['format'] == jsonFormatTag;
    final hasCompactVersion = map['v'] is num && map['k'] is List;
    final hasExplicitWordKeys = map['wordKeys'] is List;
    if (!hasFormat && !hasCompactVersion && !hasExplicitWordKeys) {
      return null;
    }

    final rawName = (map['name'] ?? map['n'] ?? '').toString().trim();
    final safeName = rawName.isEmpty
        ? '匯入的清單'
        : (rawName.length > WordListModel.maxNameLength
            ? rawName.substring(0, WordListModel.maxNameLength)
            : rawName);

    final seen = <String>{};
    final keys = <String>[];
    for (final item in rawKeys) {
      final k = item?.toString().trim() ?? '';
      if (k.isNotEmpty && seen.add(k)) {
        keys.add(k);
      }
    }
    return DecodedWordListPayload(
      name: safeName,
      wordKeys: keys,
      sourceType: sourceType,
    );
  }

  /// Resolves valid [VocabWord] entries from decoded [wordKeys] against [words].
  static ({List<VocabWord> validWords, int skippedCount}) resolveWordKeys(
    List<String> wordKeys,
    List<VocabWord> words,
  ) {
    final byKey = <String, VocabWord>{
      for (final w in words) w.wordKey: w,
    };
    final valid = <VocabWord>[];
    final seen = <String>{};
    var skipped = 0;
    for (final key in wordKeys) {
      final w = byKey[key];
      if (w != null) {
        if (seen.add(w.wordKey)) {
          valid.add(w);
        }
      } else {
        skipped++;
      }
    }
    return (validWords: valid, skippedCount: skipped);
  }
}

/// Fast O(1)-indexed extractor that scans arbitrary English or bilingual text
/// and maps tokens to official Vocallow [VocabWord] entries.
class WordTextExtractor {
  WordTextExtractor._();

  static final RegExp _urlOrEmailPattern = RegExp(
    r'(https?:\/\/\S+|www\.\S+|\b[\w.+-]+@[\w-]+\.[\w.-]+\b)',
    caseSensitive: false,
  );

  // Matches English words including internal hyphens or apostrophes (e.g. well-known, don't).
  static final RegExp _tokenPattern = RegExp(
    r"[A-Za-z]+(?:[-'][A-Za-z]+)*",
  );

  /// Extracts unique official vocabulary words from [rawText], preserving order
  /// of first appearance.
  static TextExtractionResult extract(
    String rawText,
    List<VocabWord> dictionary,
  ) {
    if (rawText.trim().isEmpty || dictionary.isEmpty) {
      return const TextExtractionResult(
        matchedWords: <VocabWord>[],
        unmatchedTokens: <String>[],
        totalTokensScanned: 0,
      );
    }

    // Build fast lookup maps once per extraction call.
    // Prefer core GSAT words (gsatLevel 1..6) over appendix entries when spellings collide.
    final exactMap = <String, VocabWord>{};
    final variantMap = <String, VocabWord>{};

    void putPreferred(Map<String, VocabWord> target, String key, VocabWord w) {
      final existing = target[key];
      if (existing == null) {
        target[key] = w;
        return;
      }
      final existingCore = existing.gsatLevel >= 1 && existing.gsatLevel <= 6;
      final candidateCore = w.gsatLevel >= 1 && w.gsatLevel <= 6;
      if (candidateCore && !existingCore) {
        target[key] = w;
      }
    }

    for (final w in dictionary) {
      putPreferred(exactMap, w.word.toLowerCase(), w);
    }
    for (final w in dictionary) {
      for (final v in w.variants) {
        final k = v.trim().toLowerCase();
        if (k.isNotEmpty) putPreferred(variantMap, k, w);
      }
      for (final v in w.inflections) {
        final k = v.trim().toLowerCase();
        if (k.isNotEmpty) putPreferred(variantMap, k, w);
      }
      for (final d in w.derivedForms) {
        final k = d.word.trim().toLowerCase();
        if (k.isNotEmpty) putPreferred(variantMap, k, w);
      }
    }

    final sanitized = rawText.replaceAll(_urlOrEmailPattern, ' ');
    final matched = <VocabWord>[];
    final seenWordKeys = <String>{};
    final unmatched = <String>[];
    final seenUnmatched = <String>{};
    var scanned = 0;

    void processToken(String rawToken) {
      var token = rawToken.trim().toLowerCase();
      if (token.isEmpty) return;

      // Strip possessive "'s" or trailing apostrophe.
      if (token.endsWith("'s") && token.length > 2) {
        token = token.substring(0, token.length - 2);
      } else if (token.contains("'")) {
        // Skip contractions like don't / it's / we're unless exact match exists.
        final direct = exactMap[token] ?? variantMap[token];
        if (direct != null) {
          if (seenWordKeys.add(direct.wordKey)) {
            matched.add(direct);
          }
        }
        return;
      }

      if (token.length < 2) return;
      scanned++;

      final hit = _lookupIndexed(token, exactMap, variantMap);
      if (hit != null) {
        if (seenWordKeys.add(hit.wordKey)) {
          matched.add(hit);
        }
        return;
      }

      // If hyphenated compound wasn't in dictionary as a whole, try its parts.
      if (token.contains('-')) {
        var anyPartHit = false;
        for (final part in token.split('-')) {
          if (part.length < 2) continue;
          final partHit = _lookupIndexed(part, exactMap, variantMap);
          if (partHit != null) {
            anyPartHit = true;
            if (seenWordKeys.add(partHit.wordKey)) {
              matched.add(partHit);
            }
          }
        }
        if (anyPartHit) return;
      }

      if (seenUnmatched.add(token)) {
        unmatched.add(token);
      }
    }

    for (final m in _tokenPattern.allMatches(sanitized)) {
      processToken(m.group(0)!);
    }

    return TextExtractionResult(
      matchedWords: matched,
      unmatchedTokens: unmatched,
      totalTokensScanned: scanned,
    );
  }

  static VocabWord? _lookupIndexed(
    String clean,
    Map<String, VocabWord> exactMap,
    Map<String, VocabWord> variantMap,
  ) {
    final direct = exactMap[clean] ?? variantMap[clean];
    if (direct != null) return direct;

    final candidates = <String>{};
    if (clean.endsWith('ies') && clean.length > 4) {
      candidates.add('${clean.substring(0, clean.length - 3)}y');
    }
    if (clean.endsWith('ied') && clean.length > 4) {
      candidates.add('${clean.substring(0, clean.length - 3)}y');
    }
    if (clean.endsWith('es') && clean.length > 3) {
      candidates.add(clean.substring(0, clean.length - 2));
      candidates.add(clean.substring(0, clean.length - 1));
    } else if (clean.endsWith('s') && clean.length > 2) {
      candidates.add(clean.substring(0, clean.length - 1));
    }
    if (clean.endsWith('ed') && clean.length > 3) {
      final stem = clean.substring(0, clean.length - 2);
      candidates.add(stem);
      candidates.add(clean.substring(0, clean.length - 1));
      if (stem.length >= 2 && stem[stem.length - 1] == stem[stem.length - 2]) {
        candidates.add(stem.substring(0, stem.length - 1));
      }
    }
    if (clean.endsWith('ing') && clean.length > 4) {
      final stem = clean.substring(0, clean.length - 3);
      candidates.add(stem);
      candidates.add('${stem}e');
      if (stem.length >= 2 && stem[stem.length - 1] == stem[stem.length - 2]) {
        candidates.add(stem.substring(0, stem.length - 1));
      }
    }

    void addStemForms(String stem, {bool allowY = false, bool allowDropE = false}) {
      if (stem.length < 3) return;
      candidates.add(stem);
      if (allowDropE) candidates.add('${stem}e');
      if (allowY) candidates.add('${stem}y');
    }

    if (clean.endsWith('ments') && clean.length > 7) {
      addStemForms(clean.substring(0, clean.length - 5), allowDropE: true);
    }
    if (clean.endsWith('ment') && clean.length > 6) {
      addStemForms(clean.substring(0, clean.length - 4), allowDropE: true);
    }
    if (clean.endsWith('ably') && clean.length > 6) {
      final stem = clean.substring(0, clean.length - 4);
      addStemForms(stem, allowDropE: true, allowY: true);
      candidates.add('${stem}able');
    }
    if (clean.endsWith('ibly') && clean.length > 6) {
      final stem = clean.substring(0, clean.length - 4);
      addStemForms(stem, allowDropE: true);
      candidates.add('${stem}ible');
    }
    if (clean.endsWith('able') && clean.length > 6) {
      addStemForms(clean.substring(0, clean.length - 4), allowDropE: true, allowY: true);
    }
    if (clean.endsWith('ation') && clean.length > 7) {
      addStemForms(clean.substring(0, clean.length - 5), allowDropE: true);
      candidates.add('${clean.substring(0, clean.length - 5)}ate');
    }
    if (clean.endsWith('ful') && clean.length > 5) {
      final stem = clean.substring(0, clean.length - 3);
      addStemForms(stem, allowDropE: true);
      if (stem.endsWith('i') && stem.length > 3) {
        candidates.add('${stem.substring(0, stem.length - 1)}y');
      }
    }
    if (clean.endsWith('ious') && clean.length > 6) {
      addStemForms(clean.substring(0, clean.length - 4), allowDropE: true, allowY: true);
    }
    if (clean.endsWith('al') && clean.length > 4) {
      addStemForms(clean.substring(0, clean.length - 2), allowDropE: true);
    }
    if (clean.endsWith('ily') && clean.length > 5) {
      candidates.add('${clean.substring(0, clean.length - 3)}y');
    } else if (clean.endsWith('ly') && clean.length > 4) {
      final stem = clean.substring(0, clean.length - 2);
      addStemForms(stem, allowDropE: true);
      if (stem.endsWith('b')) {
        candidates.add('${stem}le');
      }
    }
    if (clean.endsWith('er') && clean.length > 4) {
      final stem = clean.substring(0, clean.length - 2);
      addStemForms(stem, allowDropE: true);
      if (stem.length >= 2 && stem[stem.length - 1] == stem[stem.length - 2]) {
        candidates.add(stem.substring(0, stem.length - 1));
      }
    }
    if (clean.endsWith('est') && clean.length > 5) {
      final stem = clean.substring(0, clean.length - 3);
      addStemForms(stem, allowDropE: true);
      if (stem.endsWith('i') && stem.length > 3) {
        candidates.add('${stem.substring(0, stem.length - 1)}y');
      }
      if (stem.length >= 2 && stem[stem.length - 1] == stem[stem.length - 2]) {
        candidates.add(stem.substring(0, stem.length - 1));
      }
    }

    for (final cand in candidates) {
      final hit = exactMap[cand];
      if (hit != null) return hit;
    }
    for (final cand in candidates) {
      final hit = variantMap[cand];
      if (hit != null) return hit;
    }
    return null;
  }
}
