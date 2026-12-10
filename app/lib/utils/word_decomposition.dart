import '../data/models/vocab_models.dart';
import '../state/app_providers.dart';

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
String _formatMorphemeTitle(MorphemeItem? item, String fallbackCanonical, String surface) {
  final cleanSurf = surface.replaceAll('-', '').trim();
  final canon = (item?.canonicalForm ?? fallbackCanonical).replaceAll('-', '').trim();
  if (canon.contains('/')) {
    final parts = canon.split('/').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (parts.length >= 2) {
      final primary = cleanSurf.isNotEmpty ? cleanSurf : parts.first;
      final others = parts.where((p) => p.toLowerCase() != primary.toLowerCase()).toList();
      if (others.isNotEmpty) {
        return '$primary (${others.first})';
      }
      return primary;
    }
  }
  return cleanSurf.isNotEmpty ? cleanSurf : canon;
}

/// Decomposes [word] by one recursive layer ("剝洋蔥"):
/// 1. First checks if [word] is formed by a shorter real base word in [store]
///    plus a prefix or suffix (e.g., `reversible` -> `[字] reverse` + `[尾] ible (able)`).
/// 2. Otherwise falls back to its direct `[首] / [根] / [尾]` morphemes
///    (e.g., `reverse` -> `[首] re` + `[根] vers (vert)`).
/// 3. Returns an empty list for atomic base words without affixes (caller shows syllables).
List<WordDecompPiece> decomposeWordLayer(VocabStoreState store, VocabWord word) {
  final clean = word.word
      .replaceAll(RegExp(r'\([^)]*\)'), '')
      .trim()
      .toLowerCase();

  if (clean.length >= 5 && RegExp(r'^[a-z]+$').hasMatch(clean)) {
    final byLower = <String, VocabWord>{};
    for (final w in store.words) {
      final lw = w.word.replaceAll(RegExp(r'\([^)]*\)'), '').trim().toLowerCase();
      if (lw.isNotEmpty) {
        byLower.putIfAbsent(lw, () => w);
      }
    }

    VocabWord? findBaseFromStem(String stem) {
      if (stem.length < 3) return null;
      final candidates = <String>[
        stem,
        '${stem}e',
        if (stem.endsWith('i') && stem.length >= 4)
          '${stem.substring(0, stem.length - 1)}y',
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

    // 1A. Try peeling a suffix off to reveal a real base word (e.g. reversible -> reverse + ible)
    final suffixMorphemes = store.morphemes
        .where((m) => m.type == MorphemeType.suffix)
        .toList();
    for (final m in suffixMorphemes) {
      final variants = List<String>.from(m.variants)
        ..sort((a, b) => b.length.compareTo(a.length));
      for (final v in variants) {
        final vClean = v.replaceAll('-', '').toLowerCase();
        if (vClean.isEmpty || !clean.endsWith(vClean)) continue;
        final stem = clean.substring(0, clean.length - vClean.length);
        final base = findBaseFromStem(stem);
        if (base != null) {
          return <WordDecompPiece>[
            WordDecompPiece(
              role: DecompRole.baseWord,
              title: base.word,
              meaningZh: '(${base.pos}) ${base.zhMeaning}',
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

    // 1B. Try peeling a prefix off to reveal a real base word (e.g. unhappy -> un + happy)
    final prefixMorphemes = store.morphemes
        .where((m) => m.type == MorphemeType.prefix)
        .toList();
    for (final m in prefixMorphemes) {
      final variants = List<String>.from(m.variants)
        ..sort((a, b) => b.length.compareTo(a.length));
      for (final v in variants) {
        final vClean = v.replaceAll('-', '').toLowerCase();
        if (vClean.length < 2 || !clean.startsWith(vClean)) continue;
        final rem = clean.substring(vClean.length);
        if (rem.length < 3 || rem == clean) continue;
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
              meaningZh: '(${base.pos}) ${base.zhMeaning}',
              linkedWord: base,
            ),
          ];
        }
      }
    }
  }

  // 2. Direct morpheme breakdown from the 197-morpheme catalog (e.g. reverse -> re + vers)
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

  return const <WordDecompPiece>[];
}
