import '../data/models/vocab_models.dart';
import '../state/app_providers.dart';
import 'extra_derivations_map.dart';
import 'verified_compound_map.dart';
import 'verified_stem_map.dart';

enum DecompRole { baseWord, prefix, root, suffix }

extension DecompRoleX on DecompRole {
  String get labelZh {
    switch (this) {
      case DecompRole.baseWord:
        return '詞幹';
      case DecompRole.prefix:
        return '字首';
      case DecompRole.root:
        return '字根';
      case DecompRole.suffix:
        return '字尾';
    }
  }
}

class WordDecompPiece {
  const WordDecompPiece({
    required this.role,
    required this.title,
    required this.meaningZh,
    this.linkedWord,
    this.morphemeKey,
  });

  final DecompRole role;
  final String title;
  final String meaningZh;
  final VocabWord? linkedWord;
  final String? morphemeKey;
}

/// Formats a morpheme's display title like `vers (vert)` or `ible (able)`
/// using the matched surface and canonical form.
String _formatMorphemeTitle(
  MorphemeItem? item,
  String fallbackCanonical,
  String surface,
) {
  final cleanSurf = surface.replaceAll('-', '').trim();
  final canon =
      (item?.canonicalForm ?? fallbackCanonical).replaceAll('-', '').trim();
  if (canon.contains('/')) {
    final parts = canon
        .split('/')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      final primary = cleanSurf.isNotEmpty ? cleanSurf : parts.first;
      final others =
          parts.where((p) => p.toLowerCase() != primary.toLowerCase()).toList();
      if (others.isNotEmpty) {
        return '$primary (${others.first})';
      }
      return primary;
    }
  }
  return cleanSurf.isNotEmpty ? cleanSurf : canon;
}

/// Transparent, low-ambiguity affixes allowed as a fallback for custom/imported
/// words not covered by [verifiedStemMap]. High-ambiguity suffixes like `-ish`
/// or `-age` are intentionally excluded to prevent false friends (`flourish`, `manage`).
const Set<String> _safeFallbackSuffixKeys = <String>{
  'suffix:-able',
  'suffix:-ness',
  'suffix:-less',
  'suffix:-ful',
  'suffix:-ment',
  'suffix:-ly',
};

const Set<String> _safeFallbackPrefixKeys = <String>{
  'prefix:un-',
  'prefix:dis-',
  'prefix:mis-',
  'prefix:non-',
  'prefix:re-',
};

/// Words explicitly marked as indivisible (display pure syllable breakdown).
const Set<String> _noDecomposeWords = <String>{
  'family',
  'missing',
  'recent',
  'mirror',
  'scissors',
  'theory',
  'reward',
  'stress',
  'ambassador',
  'better',
  'letter',
  'liver',
  'tower',
  'afraid',
  'dinner',
  'later',
  'tender',
  'behave',
  'recover',
  'hostage',
  'costume',
  'engineer',
  'expertise',
  'former',
};

/// Words where Tier-2 transparent affix fallback produces false-friend cuts
/// (e.g. `report -> re- + port(harbor)`, `retire -> re- + tire`, `reside -> re- + side`).
/// Skipping Tier 2 lets them fall through cleanly to Tier 3 curated SQLite morphemes.
const Set<String> _fallbackExcludeWords = <String>{
  'remember',
  'report',
  'display',
  'record',
  'refuse',
  'relate',
  'repair',
  'release',
  'remain',
  'republic',
  'dismiss',
  'mischief',
  'portable',
  'retire',
  'retreat',
  'resort',
  'retail',
  'reverse',
  'discard',
  'reside',
  'department',
  'compliment',
  'probable',
};

String _formatBaseMeaning(VocabWord w) {
  final zh = w.zhMeaning.trim();
  if (zh.startsWith('[') ||
      w.pos.trim().isEmpty ||
      RegExp(r'^[a-z]+(\./[a-z]+)*\.\s').hasMatch(zh)) {
    return zh;
  }
  return '(${w.pos}) $zh';
}

/// Decomposes [word] by one recursive layer ("剝洋蔥"):
/// 1. Looks up [verifiedStemMap] (910 Princeton WordNet-verified parent stems
///    across all 6,166 GSAT words, covering irregulars like `decision -> decide`
///    and `convenient -> convene` while eliminating false friends like `flourish`).
/// 2. Falls back to safe transparent prefix/suffix peeling for custom/imported words.
/// 3. Otherwise returns the word's direct `[字首] / [字根] / [字尾]` morphemes.
/// 4. Returns empty list for atomic base words (UI displays clean syllable breakdown).
List<WordDecompPiece> decomposeWordLayer(VocabStoreState store, VocabWord word) {
  final clean = word.word
      .replaceAll(RegExp(r'\([^)]*\)'), '')
      .trim()
      .toLowerCase();

  if (_noDecomposeWords.contains(clean)) {
    return const <WordDecompPiece>[];
  }

  if (clean.length >= 4 && RegExp(r'^[a-z]+$').hasMatch(clean)) {
    final byLower = <String, VocabWord>{};
    for (final w in store.words) {
      final lw =
          w.word.replaceAll(RegExp(r'\([^)]*\)'), '').trim().toLowerCase();
      if (lw.isNotEmpty) {
        byLower.putIfAbsent(lw, () => w);
      }
    }

    // Tier 0: Verified Compound Words (e.g. butterfly -> butter + fly)
    final compoundParts = verifiedCompoundMap[clean];
    if (compoundParts != null && compoundParts.length >= 2) {
      return compoundParts.map((spec) {
        final subWord = byLower[spec.word];
        if (subWord != null && subWord.wordKey != word.wordKey) {
          return WordDecompPiece(
            role: DecompRole.baseWord,
            title: subWord.word,
            meaningZh: _formatBaseMeaning(subWord),
            linkedWord: subWord,
          );
        }
        return WordDecompPiece(
          role: DecompRole.baseWord,
          title: spec.word,
          meaningZh: spec.zh.isNotEmpty ? spec.zh : '複合字詞幹',
        );
      }).toList();
    }

    // Tier 1: Curated extra derivations + WordNet-verified parent stem map (O(1))
    final verified = extraDerivationsMap[clean] ?? verifiedStemMap[clean];
    if (verified != null) {
      final base = byLower[verified.base];
      if (base != null && base.wordKey != word.wordKey) {
        final affixItem = store.morphemeByKey(verified.affixKey);
        final basePiece = WordDecompPiece(
          role: DecompRole.baseWord,
          title: base.word,
          meaningZh: _formatBaseMeaning(base),
          linkedWord: base,
        );
        final affixPiece = WordDecompPiece(
          role: verified.isPrefix ? DecompRole.prefix : DecompRole.suffix,
          title: _formatMorphemeTitle(
            affixItem,
            affixItem?.canonicalForm ?? verified.affixSurface,
            verified.affixSurface,
          ),
          meaningZh: affixItem?.meaningZh ??
              (verified.isPrefix ? '字首構詞' : '字尾構詞'),
          morphemeKey: affixItem != null ? verified.affixKey : null,
        );
        return verified.isPrefix
            ? <WordDecompPiece>[affixPiece, basePiece]
            : <WordDecompPiece>[basePiece, affixPiece];
      }
    }

    // Tier 2: Safe transparent affix fallback (requires base word length >= 4)
    VocabWord? findSafeBaseFromStem(String stem) {
      if (stem.length < 4) return null;
      final candidates = <String>[
        stem,
        '${stem}e',
        if (stem.endsWith('i') && stem.length >= 4)
          '${stem.substring(0, stem.length - 1)}y',
        if (stem.endsWith('i') && stem.length >= 4)
          '${stem.substring(0, stem.length - 1)}e',
        if (stem.length >= 4 && stem[stem.length - 1] == stem[stem.length - 2])
          stem.substring(0, stem.length - 1),
      ];
      for (final c in candidates) {
        if (c == clean) continue;
        final hit = byLower[c];
        if (hit != null && hit.wordKey != word.wordKey) {
          return hit;
        }
      }
      return null;
    }

    if (clean.length >= 5 && !_fallbackExcludeWords.contains(clean)) {
      for (final m in store.morphemes) {
        if (m.type != MorphemeType.suffix ||
            !_safeFallbackSuffixKeys.contains(m.morphemeKey)) {
          continue;
        }
        final variants = List<String>.from(m.variants)
          ..sort((a, b) => b.length.compareTo(a.length));
        for (final v in variants) {
          final vClean = v.replaceAll('-', '').toLowerCase();
          if (vClean.isEmpty || !clean.endsWith(vClean)) continue;
          final stem = clean.substring(0, clean.length - vClean.length);
          final base = findSafeBaseFromStem(stem);
          if (base != null) {
            return <WordDecompPiece>[
              WordDecompPiece(
                role: DecompRole.baseWord,
                title: base.word,
                meaningZh: _formatBaseMeaning(base),
                linkedWord: base,
              ),
              WordDecompPiece(
                role: DecompRole.suffix,
                title: _formatMorphemeTitle(m, m.canonicalForm, vClean),
                meaningZh: m.meaningZh,
                morphemeKey: m.morphemeKey,
              ),
            ];
          }
        }
      }

      for (final m in store.morphemes) {
        if (m.type != MorphemeType.prefix ||
            !_safeFallbackPrefixKeys.contains(m.morphemeKey)) {
          continue;
        }
        final variants = List<String>.from(m.variants)
          ..sort((a, b) => b.length.compareTo(a.length));
        for (final v in variants) {
          final vClean = v.replaceAll('-', '').toLowerCase();
          if (vClean.length < 2 || !clean.startsWith(vClean)) continue;
          final rem = clean.substring(vClean.length);
          if (rem.length < 4 || rem == clean) continue;
          final base = byLower[rem];
          if (base != null && base.wordKey != word.wordKey) {
            return <WordDecompPiece>[
              WordDecompPiece(
                role: DecompRole.prefix,
                title: _formatMorphemeTitle(m, m.canonicalForm, vClean),
                meaningZh: m.meaningZh,
                morphemeKey: m.morphemeKey,
              ),
              WordDecompPiece(
                role: DecompRole.baseWord,
                title: base.word,
                meaningZh: _formatBaseMeaning(base),
                linkedWord: base,
              ),
            ];
          }
        }
      }
    }
  }

  // Tier 3: Direct morpheme breakdown from the 760-morpheme catalog
  if (word.morphemes.isNotEmpty) {
    return word.morphemes.map((chip) {
      final item = store.morphemeByKey(chip.morphemeKey);
      final role = switch (chip.type) {
        MorphemeType.prefix => DecompRole.prefix,
        MorphemeType.root => DecompRole.root,
        MorphemeType.suffix => DecompRole.suffix,
      };
      return WordDecompPiece(
        role: role,
        title: _formatMorphemeTitle(item, chip.canonicalForm, chip.matchedSurface),
        meaningZh: chip.meaningZh,
        morphemeKey: chip.morphemeKey,
      );
    }).toList(growable: false);
  }

  // Tier 4: Parse curated rootBreakdown string (e.g. "aqu(水) + -arium(場所)")
  final bd = word.rootBreakdown?.trim();
  if (bd != null && bd.isNotEmpty) {
    final parts = bd.split(' + ');
    final pieces = <WordDecompPiece>[];
    for (final raw in parts) {
      final part = raw.trim();
      if (part.isEmpty) continue;
      final openIdx = part.indexOf('(');
      final closeIdx = part.lastIndexOf(')');
      final title = openIdx > 0 ? part.substring(0, openIdx).trim() : part;
      final meaning = (openIdx > 0 && closeIdx > openIdx)
          ? part.substring(openIdx + 1, closeIdx).trim()
          : '';
      VocabWord? linked;
      String? matchedMorphemeKey;
      final DecompRole role;
      if (title.endsWith('-')) {
        role = DecompRole.prefix;
      } else if (title.startsWith('-')) {
        role = DecompRole.suffix;
      } else {
        final lower = title.toLowerCase();
        for (final w in store.words) {
          if (w.wordKey != word.wordKey && w.word.toLowerCase() == lower) {
            linked = w;
            break;
          }
        }
        role = linked != null ? DecompRole.baseWord : DecompRole.root;
      }
      if (role != DecompRole.baseWord) {
        final cleanTitle =
            title.toLowerCase().replaceAll('-', '').split('/').first.trim();
        if (cleanTitle.length >= 2) {
          final targetType = switch (role) {
            DecompRole.prefix => MorphemeType.prefix,
            DecompRole.suffix => MorphemeType.suffix,
            _ => MorphemeType.root,
          };
          for (final m in store.morphemes) {
            if (m.type != targetType) continue;
            final forms = m.canonicalForm
                .toLowerCase()
                .replaceAll('-', '')
                .split('/');
            if (forms.contains(cleanTitle) ||
                m.variants.any(
                  (v) => v.toLowerCase().replaceAll('-', '') == cleanTitle,
                )) {
              matchedMorphemeKey = m.morphemeKey;
              break;
            }
          }
        }
      }
      pieces.add(WordDecompPiece(
        role: role,
        title: title,
        meaningZh: meaning.isNotEmpty
            ? meaning
            : (linked != null ? _formatBaseMeaning(linked) : ''),
        linkedWord: linked,
        morphemeKey: matchedMorphemeKey,
      ));
    }
    if (pieces.isNotEmpty) return pieces;
  }

  return const <WordDecompPiece>[];
}

/// Bidirectional derivation family member resolved from memory.
typedef WordDerivationFamilyMember = ({
  VocabWord word,
  String relationLabel,
  String shortZh,
});

Map<String, VerifiedStemEntry>? _mergedDerivationsCache;
Map<String, List<({String deriv, VerifiedStemEntry entry})>>?
    _reverseDerivationsCache;

Map<String, VerifiedStemEntry> _getMergedDerivations() {
  return _mergedDerivationsCache ??= <String, VerifiedStemEntry>{
    ...verifiedStemMap,
    ...extraDerivationsMap,
  };
}

Map<String, List<({String deriv, VerifiedStemEntry entry})>>
    _getReverseDerivations() {
  if (_reverseDerivationsCache != null) return _reverseDerivationsCache!;
  final rev = <String, List<({String deriv, VerifiedStemEntry entry})>>{};
  for (final e in _getMergedDerivations().entries) {
    rev.putIfAbsent(e.value.base, () => <({String deriv, VerifiedStemEntry entry})>[]).add(
          (deriv: e.key, entry: e.value),
        );
  }
  for (final list in rev.values) {
    list.sort((a, b) => a.deriv.compareTo(b.deriv));
  }
  return _reverseDerivationsCache = rev;
}

/// Looks up the bidirectional derivation family (parent base, children, and
/// sibling derivations) for [word] directly in memory, including each member's
/// POS and concise Chinese meaning.
List<WordDerivationFamilyMember> lookupDerivationFamily(
  VocabStoreState store,
  VocabWord word,
) {
  final clean = word.word
      .replaceAll(RegExp(r'\([^)]*\)'), '')
      .trim()
      .toLowerCase();
  if (clean.isEmpty || _noDecomposeWords.contains(clean)) {
    return const <WordDerivationFamilyMember>[];
  }

  final byLower = <String, VocabWord>{};
  for (final w in store.words) {
    final key = w.word
        .replaceAll(RegExp(r'\([^)]*\)'), '')
        .trim()
        .toLowerCase();
    byLower.putIfAbsent(key, () => w);
  }

  final merged = _getMergedDerivations();
  final rev = _getReverseDerivations();
  final seen = <String>{clean};
  final result = <WordDerivationFamilyMember>[];

  void addMember(String targetKey, String relation) {
    if (!seen.add(targetKey)) return;
    final targetWord = byLower[targetKey];
    if (targetWord == null) return;
    result.add((
      word: targetWord,
      relationLabel: relation,
      shortZh: _formatBaseMeaning(targetWord),
    ));
  }

  String formatAffixRel(VerifiedStemEntry entry) {
    return entry.isPrefix
        ? '${entry.affixSurface}+'
        : '+${entry.affixSurface}';
  }

  // 1. If this word derives from a base word, include the base + sibling derivations.
  final selfEntry = merged[clean];
  if (selfEntry != null) {
    addMember(selfEntry.base, '基礎原詞');
    final siblings = rev[selfEntry.base];
    if (siblings != null) {
      for (final sib in siblings) {
        addMember(sib.deriv, formatAffixRel(sib.entry));
      }
    }
  }

  // 2. Include all words directly derived from this word.
  final children = rev[clean];
  if (children != null) {
    for (final child in children) {
      addMember(child.deriv, formatAffixRel(child.entry));
    }
  }

  return result;
}

/// Lightweight list-card chip for words that have no direct `word.morphemes`
/// but are decomposable via the verified compound / stem / extra maps.
class WordFallbackChip {
  const WordFallbackChip({
    required this.role,
    required this.label,
    this.morphemeKey,
  });

  final DecompRole role;
  final String label;
  final String? morphemeKey;
}

final Map<String, List<WordFallbackChip>> _fallbackChipCache =
    <String, List<WordFallbackChip>>{};

/// Cached, O(1)-after-first-call fallback chips for library list cards.
/// Mirrors the Tier 0 (compound) and Tier 1 (extra/verified stem) priority of
/// [decomposeWordLayer] without scanning the full vocabulary.
List<WordFallbackChip> fallbackChipsForWord(
  VocabStoreState store,
  VocabWord word,
) {
  return _fallbackChipCache.putIfAbsent(word.wordKey, () {
    final clean = word.word
        .replaceAll(RegExp(r'\([^)]*\)'), '')
        .trim()
        .toLowerCase();
    if (clean.length < 4 ||
        !RegExp(r'^[a-z]+$').hasMatch(clean) ||
        _noDecomposeWords.contains(clean)) {
      return const <WordFallbackChip>[];
    }

    final compound = verifiedCompoundMap[clean];
    if (compound != null && compound.length >= 2) {
      return compound
          .map((p) => WordFallbackChip(role: DecompRole.root, label: p.word))
          .toList(growable: false);
    }

    final entry = extraDerivationsMap[clean] ?? verifiedStemMap[clean];
    if (entry == null || entry.base == clean) {
      return const <WordFallbackChip>[];
    }
    final affixItem = store.morphemeByKey(entry.affixKey);
    final surf = entry.affixSurface.replaceAll('-', '').trim();
    final baseChip = WordFallbackChip(role: DecompRole.root, label: entry.base);
    final affixChip = WordFallbackChip(
      role: entry.isPrefix ? DecompRole.prefix : DecompRole.suffix,
      label: entry.isPrefix ? '$surf-' : '-$surf',
      morphemeKey: affixItem != null ? entry.affixKey : null,
    );
    return entry.isPrefix
        ? <WordFallbackChip>[affixChip, baseChip]
        : <WordFallbackChip>[baseChip, affixChip];
  });
}
