import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/models/vocab_models.dart';
import '../../services/pwa_install_service.dart';
import '../../state/app_providers.dart';
import '../../theme/marshmallow_theme.dart';
import '../../widgets/bookmark_icon.dart';
import '../../widgets/flowing_sand_qr.dart';
import '../../widgets/pwa_install_banner.dart';
import '../../widgets/animated_count_text.dart';
import '../../widgets/squishy_tap.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _launchImportWizard(BuildContext context, WidgetRef ref) async {
    final theme = context.marshmallow;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>['csv', 'json'],
      withData: true,
    );
    if (result == null || result.files.isEmpty || !context.mounted) return;

    final picked = result.files.first;
    String rawText;
    if (picked.bytes != null) {
      rawText = utf8.decode(picked.bytes!, allowMalformed: true);
    } else if (picked.path != null) {
      rawText = await File(picked.path!).readAsString();
    } else {
      return;
    }

    // Check if the imported JSON is a Vocallow learning progress backup
    if (picked.name.toLowerCase().endsWith('.json')) {
      try {
        final decoded = jsonDecode(rawText);
        if (decoded is Map<String, dynamic> &&
            (decoded['progress'] is List ||
                decoded['progressByKey'] is Map)) {
          if (!context.mounted) return;
          final progressCount = decoded['progress'] is List
              ? (decoded['progress'] as List).length
              : (decoded['progressByKey'] as Map).length;
          final dailyCount = decoded['dailyCountsByDate'] is Map
              ? (decoded['dailyCountsByDate'] as Map).length
              : 0;
          final examCount = decoded['examProgressById'] is Map
              ? (decoded['examProgressById'] as Map).length
              : 0;
          final listCount = decoded['wordLists'] is List
              ? (decoded['wordLists'] as List).length
              : 0;

          showModalBottomSheet<void>(
            context: context,
            useRootNavigator: true,
            isScrollControlled: true,
            backgroundColor: theme.bgSurfaceElevated,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(MarshmallowRadii.sheet),
              ),
            ),
            builder: (sheetCtx) {
              return SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: theme.borderStrong,
                            borderRadius:
                                BorderRadius.circular(MarshmallowRadii.pill),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: <Widget>[
                          Icon(
                            LucideIcons.history,
                            size: 20,
                            color: theme.brandSoftText,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '學習紀錄備份還原：${picked.name}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: theme.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '偵測到學習進度備份檔，共 $progressCount 筆單字紀錄'
                        '${dailyCount > 0 ? '、$dailyCount 天打卡紀錄' : ''}'
                        '${examCount > 0 ? '、$examCount 筆歷屆試題紀錄' : ''}'
                        '${listCount > 0 ? '、$listCount 份自訂清單' : ''}。',
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.textSecondary,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: theme.brandPrimary,
                            foregroundColor: theme.brandOnPrimary,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(MarshmallowRadii.pill),
                            ),
                          ),
                          onPressed: () async {
                            final result = await ref
                                .read(vocabStoreProvider.notifier)
                                .restoreProgressBackup(decoded);
                            var restoredLists = 0;
                            if (decoded['wordLists'] is List) {
                              restoredLists = await ref
                                  .read(wordListsProvider.notifier)
                                  .mergeImportedLists(
                                    decoded['wordLists'] as List<dynamic>,
                                  );
                            }
                            if (sheetCtx.mounted) {
                              Navigator.of(sheetCtx).pop();
                            }
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '已還原 ${result.wordCount} 筆單字學習紀錄'
                                    '${restoredLists > 0 ? '與 $restoredLists 份自訂清單' : ''}！',
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          },
                          child: const Text(
                            '確認還原學習紀錄',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
          return;
        }
      } catch (_) {
        // Fall through to standard vocabulary import
      }
    }

    final parsed = _parseImportedFile(picked.name, rawText);
    if (!context.mounted) return;

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: theme.bgSurfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(MarshmallowRadii.sheet),
        ),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.borderStrong,
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.pill),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Icon(
                      LucideIcons.fileSpreadsheet,
                      size: 20,
                      color: theme.brandSoftText,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '無損匯入預覽：${picked.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: theme.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.known.bg,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.item),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        LucideIcons.shieldCheck,
                        size: 18,
                        color: theme.known.text,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '偵測到 ${parsed.length} 筆有效詞條。只更新字庫內容，完整保留「已學過」、「重點」與 FSRS 複習進度。',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: theme.known.text,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ...parsed.take(4).map(
                      (w) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: <Widget>[
                            Text(
                              w.rawHeadword,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: theme.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${w.pos}  ${w.zhMeaning}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: theme.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.brandPrimary,
                      foregroundColor: theme.brandOnPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.pill),
                      ),
                    ),
                    onPressed: parsed.isEmpty
                        ? null
                        : () {
                            final count = ref
                                .read(vocabStoreProvider.notifier)
                                .upsertImportedWords(parsed);
                            Navigator.of(sheetCtx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('已無損合併 $count 筆單字，原有進度完整保留'),
                              ),
                            );
                          },
                    child: const Text(
                      '確認無損合併匯入',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Generates a stable natural key aligned 1:1 with `tools/vocab_etl/parse_ceec_pdf.py`
  /// (`make_word_key`), preserving user progress across CSV/JSON re-imports.
  String _makeWordKey({
    required String word,
    required String pos,
    String? appendixCategory,
    String? explicitKey,
  }) {
    if (explicitKey != null && explicitKey.trim().isNotEmpty) {
      return explicitKey.trim();
    }

    const diacritics = <String, String>{
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ä': 'a',
      'é': 'e',
      'è': 'e',
      'ê': 'e',
      'ë': 'e',
      'í': 'i',
      'ì': 'i',
      'î': 'i',
      'ï': 'i',
      'ó': 'o',
      'ò': 'o',
      'ô': 'o',
      'ö': 'o',
      'ú': 'u',
      'ù': 'u',
      'û': 'u',
      'ü': 'u',
      'ñ': 'n',
      'ç': 'c',
      '\u2019': "'",
    };

    final buf = StringBuffer();
    for (final rune in word.trim().toLowerCase().runes) {
      final ch = String.fromCharCode(rune);
      buf.write(diacritics[ch] ?? ch);
    }
    final slug = buf
        .toString()
        .replaceAll(RegExp(r"[^a-z0-9\-']+"), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');

    final appCat = appendixCategory?.trim();
    if (appCat != null && appCat.isNotEmpty) {
      return 'appendix:$appCat::$slug';
    }

    final seen = <String>{};
    final posTokens = <String>[];
    for (final match in RegExp(r'[a-z]+').allMatches(pos.toLowerCase())) {
      final tok = match.group(0)!;
      if (seen.add(tok)) {
        posTokens.add(tok);
      }
    }
    final posGroup = posTokens.isEmpty ? 'all' : posTokens.join('_');
    return '$slug::$posGroup';
  }

  List<VocabWord> _parseImportedFile(String fileName, String rawText) {
    final cleaned = rawText.replaceFirst('\uFEFF', '').trim();
    if (cleaned.isEmpty) return const <VocabWord>[];

    if (fileName.toLowerCase().endsWith('.json')) {
      try {
        final decoded = jsonDecode(cleaned);
        final rawList = decoded is Map<String, dynamic>
            ? (decoded['words'] as List<dynamic>? ?? const <dynamic>[])
            : (decoded is List<dynamic> ? decoded : const <dynamic>[]);
        final out = <VocabWord>[];
        for (final item in rawList) {
          if (item is! Map<String, dynamic>) continue;
          final word = (item['word'] as String? ?? '').trim();
          final pos = (item['pos'] as String? ?? 'n.').trim();
          final meaning = (item['zh_meaning'] as String? ?? '').trim();
          if (word.isEmpty || meaning.isEmpty) continue;
          final level = (item['gsat_level'] as num?)?.toInt() ?? 0;
          final appCatRaw = item['appendix_category'] as String?;
          final key = _makeWordKey(
            word: word,
            pos: pos,
            appendixCategory: appCatRaw,
            explicitKey: item['word_key'] as String?,
          );
          out.add(
            VocabWord(
              wordKey: key,
              rawHeadword: (item['raw_headword'] as String? ?? word).trim(),
              word: word,
              pos: pos,
              zhMeaning: meaning,
              gsatLevel: level.clamp(0, 6),
              appendixCategory: AppendixCategory.fromDb(appCatRaw),
              ipa: item['ipa'] as String?,
              kkPhonetic: item['kk_phonetic'] as String?,
              ttsText: item['tts_text'] as String?,
              exampleEn: item['example_en'] as String?,
              exampleZh: item['example_zh'] as String?,
              rootBreakdown: item['root_breakdown'] as String?,
              notes: item['notes'] as String?,
            ),
          );
        }
        return out;
      } catch (_) {
        return const <VocabWord>[];
      }
    }

    // CSV parsing with column alias support
    try {
      final rows = const CsvToListConverter(eol: '\n').convert(cleaned);
      if (rows.length < 2) return const <VocabWord>[];
      final headers = rows.first
          .map((e) => e.toString().trim().toLowerCase())
          .toList();

      int colIndex(List<String> aliases) {
        for (final alias in aliases) {
          final idx = headers.indexOf(alias.toLowerCase());
          if (idx >= 0) return idx;
        }
        return -1;
      }

      final keyIdx = colIndex(const <String>['word_key']);
      final wordIdx = colIndex(const <String>['word', '單字', '英文', 'term']);
      final rawIdx = colIndex(const <String>['raw_headword']);
      final posIdx = colIndex(const <String>['pos', '詞性', 'part_of_speech']);
      final meaningIdx =
          colIndex(const <String>['zh_meaning', '中文', '解釋', '釋義', 'meaning']);
      final levelIdx =
          colIndex(const <String>['gsat_level', '級數', '級別', 'level']);
      final appCatIdx = colIndex(const <String>['appendix_category', '附錄分類']);
      final exEnIdx = colIndex(const <String>['example_en', '例句', 'sentence']);
      final exZhIdx =
          colIndex(const <String>['example_zh', '例句翻譯', 'sentence_zh']);

      if (wordIdx < 0 || meaningIdx < 0) return const <VocabWord>[];

      final out = <VocabWord>[];
      for (int i = 1; i < rows.length; i++) {
        final row = rows[i];
        String cell(int idx) =>
            (idx >= 0 && idx < row.length) ? row[idx].toString().trim() : '';

        final word = cell(wordIdx);
        final meaning = cell(meaningIdx);
        if (word.isEmpty || meaning.isEmpty) continue;
        final pos = posIdx >= 0 && cell(posIdx).isNotEmpty ? cell(posIdx) : 'n.';
        final level = int.tryParse(
              cell(levelIdx).replaceAll(RegExp(r'[^0-9]'), ''),
            ) ??
            0;
        final appCatRaw = appCatIdx >= 0 && cell(appCatIdx).isNotEmpty
            ? cell(appCatIdx)
            : null;
        final key = _makeWordKey(
          word: word,
          pos: pos,
          appendixCategory: appCatRaw,
          explicitKey: keyIdx >= 0 ? cell(keyIdx) : null,
        );
        out.add(
          VocabWord(
            wordKey: key,
            rawHeadword:
                rawIdx >= 0 && cell(rawIdx).isNotEmpty ? cell(rawIdx) : word,
            word: word,
            pos: pos,
            zhMeaning: meaning,
            gsatLevel: level.clamp(0, 6),
            appendixCategory: AppendixCategory.fromDb(appCatRaw),
            exampleEn: exEnIdx >= 0 && cell(exEnIdx).isNotEmpty
                ? cell(exEnIdx)
                : null,
            exampleZh: exZhIdx >= 0 && cell(exZhIdx).isNotEmpty
                ? cell(exZhIdx)
                : null,
          ),
        );
      }
      return out;
    } catch (_) {
      return const <VocabWord>[];
    }
  }

  Future<void> _exportProgressBackup(BuildContext context, WidgetRef ref) async {
    try {
      final payload =
          ref.read(vocabStoreProvider.notifier).exportProgressBackupJson();
      payload['wordLists'] = ref
          .read(wordListsProvider)
          .map((l) => l.toJson())
          .toList(growable: false);
      final jsonStr = const JsonEncoder.withIndent('  ').convert(payload);
      final dateStamp =
          DateTime.now().toIso8601String().substring(0, 10).replaceAll('-', '');
      final fileName = 'vocallow_progress_backup_$dateStamp.json';

      if (kIsWeb) {
        await Share.shareXFiles(
          <XFile>[
            XFile.fromData(
              utf8.encode(jsonStr),
              mimeType: 'application/json',
              name: fileName,
            ),
          ],
          subject: 'GXTRO Vocallow 學習進度備份',
        );
        return;
      }

      final dir = await getTemporaryDirectory();
      final file = File(p.join(dir.path, fileName));
      await file.writeAsString(jsonStr);

      await Share.shareXFiles(
        <XFile>[XFile(file.path)],
        subject: 'GXTRO Vocallow 學習進度備份',
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('目前無法開啟系統分享，請稍後再試')),
        );
      }
    }
  }

  Future<void> _showVoicePickerSheet(BuildContext context, WidgetRef ref) async {
    final theme = context.marshmallow;
    final tts = ref.read(pronunciationServiceProvider);
    final voices = await tts.listWebEnglishVoices();
    if (!context.mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: theme.bgSurfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(MarshmallowRadii.sheet),
        ),
      ),
      builder: (sheetCtx) {
        final activeName = tts.activeWebVoiceName;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.65,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.borderStrong,
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.pill),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '選擇例句英文聲線',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: theme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (voices.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        '目前瀏覽器未提供可切換的英文聲線，將使用系統預設語音。',
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.textSecondary,
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: voices.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final v = voices[idx];
                          final selected = v.name == activeName;
                          return SquishyTap(
                            pressedScale: 0.98,
                            onTap: () {
                              tts.setPreferredWebVoice(v.name);
                              Navigator.of(sheetCtx).pop();
                              tts.speakText(
                                'We should respect everyone\'s opinion during the group discussion.',
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? theme.brandSoftBg
                                    : theme.bgSurfaceSecondary,
                                borderRadius: BorderRadius.circular(
                                  MarshmallowRadii.item,
                                ),
                              ),
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          v.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: selected
                                                ? theme.brandSoftText
                                                : theme.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          v.lang,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: theme.textTertiary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (selected)
                                    Icon(
                                      LucideIcons.check,
                                      size: 16,
                                      color: theme.brandSoftText,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showShareQrSheet(BuildContext context) async {
    final theme = context.marshmallow;
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) {
        var isApk = false;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              top: false,
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
                decoration: BoxDecoration(
                  color: theme.isGlass
                      ? (theme.isDark
                          ? const Color(0xF01C1D20)
                          : const Color(0xF2F7F8FA))
                      : theme.bgSurface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: theme.borderSubtle),
                  boxShadow: theme.navFloatShadow,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.borderStrong,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          '分享 Vocallow',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: theme.textPrimary,
                          ),
                        ),
                        SquishyTap(
                          pressedScale: 0.92,
                          onTap: () => Navigator.of(sheetCtx).pop(),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            child: Text(
                              '完成',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: theme.brandSoftText,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    FlowingSandQrCode(
                      isApk: isApk,
                      size: 196,
                      onToggle: () => setSheetState(() => isApk = !isApk),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '點擊 QR 切換 WEB / APK',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: theme.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showResetOrDevSheet(BuildContext context, WidgetRef ref) {
    final theme = context.marshmallow;
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: theme.bgSurfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(MarshmallowRadii.sheet),
        ),
      ),
      builder: (_) => _ResetOrDevSheet(
        onResetConfirmed: () {
          ref.read(vocabStoreProvider.notifier).resetAllRecords();
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('已重置所有學習紀錄與統計')),
            );
          }
        },
        onOpenDeveloperMode: () {
          if (context.mounted) {
            _showDeveloperToolsSheet(context);
          }
        },
      ),
    );
  }

  void _showDeveloperToolsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (_) => const _DeveloperToolsSheet(),
    );
  }

  void _showStudyCalendarSheet(BuildContext context, VocabStoreState store) {
    final theme = context.marshmallow;
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: theme.bgSurfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(MarshmallowRadii.sheet),
        ),
      ),
      builder: (_) => _StudyCalendarSheet(
        dailyCountsByDate: store.dailyCountsByDate,
        streakDays: store.streakDays,
      ),
    );
  }

  void _showAcknowledgementsSheet(BuildContext context) {
    final theme = context.marshmallow;
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: theme.bgSurfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(MarshmallowRadii.sheet),
        ),
      ),
      builder: (sheetCtx) {
        Widget creditRow(String role, String name, String avatarAsset) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: theme.bgSurfaceSecondary,
              borderRadius: BorderRadius.circular(MarshmallowRadii.item),
              border: Border.all(color: theme.borderSubtle),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: theme.borderStrong, width: 1.2),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      avatarAsset,
                      width: 34,
                      height: 34,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      errorBuilder: (_, __, ___) => Container(
                        width: 34,
                        height: 34,
                        color: theme.brandSoftBg,
                        alignment: Alignment.center,
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: theme.brandSoftText,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  role,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: theme.textSecondary,
                  ),
                ),
                const Spacer(),
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: theme.textPrimary,
                  ),
                ),
              ],
            ),
          );
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.borderStrong,
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.pill),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '致謝',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: theme.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                creditRow(
                  '開發者',
                  'appy002255',
                  'assets/images/avatar_appy002255.png',
                ),
                const SizedBox(height: 10),
                creditRow(
                  '致謝',
                  'Machine',
                  'assets/images/avatar_machine.png',
                ),
                const SizedBox(height: 10),
                creditRow(
                  '致謝',
                  'bacondream',
                  'assets/images/avatar_bacondream.png',
                ),
                const SizedBox(height: 10),
                creditRow(
                  '致謝',
                  'LanX',
                  'assets/images/avatar_lanx.jpg',
                ),
                const SizedBox(height: 10),
                creditRow(
                  '致謝',
                  'C9',
                  'assets/images/avatar_c9.webp',
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.textPrimary,
                      side: BorderSide(color: theme.borderStrong),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.pill),
                      ),
                    ),
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                    child: const Text('關閉'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showAboutAttributionSheet(BuildContext context) {
    final theme = context.marshmallow;
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: theme.bgSurfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(MarshmallowRadii.sheet),
        ),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.borderStrong,
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.pill),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '關於 GXTRO Vocallow',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: theme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Package ID: com.gxtro.vocallow  |  v1.0.0（個人／非營利免費版）',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.textTertiary,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: theme.bgSurfaceSecondary,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.item),
                    border: Border.all(color: theme.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '大考中心詞彙表著作權與出處聲明',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: theme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '本軟體內建之高中英文詞彙分級表與附錄分類，資料來源為「財團法人大學入學考試中心基金會」公告之《高中英文參考詞彙表（111 學年度起適用）》。本應用程式為個人非營利教育學習用途，僅供免費自主複習使用，嚴禁作為任何營利或商業用途。',
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.textSecondary,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '開源套件與資料致謝：Flutter (BSD-3-Clause)、Drift (MIT)、dart-fsrs (MIT)、flutter_card_swiper (MIT)、lucide_icons_flutter (ISC)、ipa-dict / CMUdict / ECDICT / OpenCC。',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.textTertiary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.textPrimary,
                      side: BorderSide(color: theme.borderStrong),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.pill),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(sheetCtx).pop();
                      showLicensePage(
                        context: context,
                        applicationName: 'GXTRO Vocallow',
                        applicationVersion: '1.0.0',
                      );
                    },
                    icon: const Icon(LucideIcons.scale, size: 16),
                    label: const Text('檢視完整開源授權清單'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.marshmallow;
    final store = ref.watch(vocabStoreProvider);
    final settings = ref.watch(appSettingsProvider);
    final settingsNotifier = ref.read(appSettingsProvider.notifier);

    final maxWeekly = store.weeklyReviewCounts.fold<int>(
      10,
      (prev, curr) => math.max(prev, curr),
    );
    const weekdayLabels = <String>['一', '二', '三', '四', '五', '六', '日'];

    return Scaffold(
      backgroundColor: theme.isGlass ? Colors.transparent : theme.bgCanvas,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
          children: <Widget>[
            Text(
              '進度與設定',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: theme.textPrimary,
              ),
            ),
            const SizedBox(height: 16),

            // 3-Column Stats Summary Card (1:1 iOS Prototype)
            StudioGlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              fallbackBorder: Border.all(
                color: theme.isDark
                    ? theme.rimHighlightColor
                    : theme.borderSubtle,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _StatColumn(
                      label: '已學會',
                      value: '${store.totalLearnedCount} 字',
                      numericValue: store.totalLearnedCount,
                      valueSuffix: ' 字',
                      valueColor: theme.known.text,
                      onTap: () => context.go('/library?status=learned'),
                    ),
                  ),
                  Container(width: 1, height: 44, color: theme.borderSubtle),
                  Expanded(
                    child: _StatColumn(
                      label: '重點收藏',
                      value: '${store.totalStarredCount} 字',
                      numericValue: store.totalStarredCount,
                      valueSuffix: ' 字',
                      valueColor: theme.star.text,
                      onTap: () => context.go('/library?status=starred'),
                    ),
                  ),
                  Container(width: 1, height: 44, color: theme.borderSubtle),
                  Expanded(
                    child: _StatColumn(
                      label: '連續天數',
                      value: '${store.streakDays} 天',
                      numericValue: store.streakDays,
                      valueSuffix: ' 天',
                      valueColor: theme.textPrimary,
                      inlineIcon: LucideIcons.flame,
                      onTap: () => _showStudyCalendarSheet(context, store),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // 7-Day Review Bar Chart (Plump Marshmallow Capsules)
            StudioGlassCard(
              padding: const EdgeInsets.all(20),
              fallbackBorder: Border.all(
                color: theme.isDark
                    ? theme.rimHighlightColor
                    : theme.borderSubtle,
              ),
              child: _WeeklyReviewChart(
                counts: store.weeklyReviewCounts,
                maxWeekly: maxWeekly,
                weekdayLabels: weekdayLabels,
              ),
            ),

            const SizedBox(height: 22),

            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text(
                '學習與手勢設定',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: theme.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            StudioGlassCard(
              padding: const EdgeInsets.all(18),
              fallbackBorder: Border.all(
                color: theme.isDark
                    ? theme.rimHighlightColor
                    : theme.borderSubtle,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // 1. Study Plan: Daily Goal -> Level Range -> Shuffle
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        '每日目標字數',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: theme.textPrimary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: theme.bgSurfaceSecondary,
                          borderRadius:
                              BorderRadius.circular(MarshmallowRadii.pill),
                        ),
                        child: Text(
                          '${settings.dailyGoal} 字/日',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: theme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: settings.dailyGoal.toDouble().clamp(10, 60),
                    min: 10,
                    max: 60,
                    divisions: 10,
                    onChanged: (v) => settingsNotifier.setDailyGoal(v.round()),
                  ),
                  Divider(color: theme.borderSubtle),
                  const SizedBox(height: 12),

                  // Daily Mix Levels Multi-Select
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '每日複習級數範圍',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: theme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: List<Widget>.generate(6, (idx) {
                          final lvl = idx + 1;
                          final selected =
                              settings.dailyMixLevels.contains(lvl);
                          final palette = theme.levelPalette(lvl);
                          return SquishyTap(
                            pressedScale: 0.92,
                            onTap: () =>
                                settingsNotifier.toggleDailyMixLevel(lvl),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? palette.bg
                                    : theme.bgSurfaceSecondary,
                                borderRadius: BorderRadius.circular(
                                  MarshmallowRadii.pill,
                                ),
                              ),
                              child: Text(
                                'Lv.$lvl',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: selected
                                      ? palette.text
                                      : theme.textTertiary,
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(color: theme.borderSubtle),
                  const SizedBox(height: 10),

                  // Smart Shuffle New Words (iOS CupertinoSwitch)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '新字隨機混排複習',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: theme.textPrimary,
                          ),
                        ),
                      ),
                      CupertinoSwitch(
                        activeTrackColor: theme.brandPrimary,
                        value: settings.shuffleNewWords,
                        onChanged: settingsNotifier.setShuffleNewWords,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Divider(color: theme.borderSubtle),
                  const SizedBox(height: 10),

                  // Prioritize High-Frequency Past-Exam Words (Lv.3–6)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '高頻歷屆優先',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: theme.textPrimary,
                          ),
                        ),
                      ),
                      CupertinoSwitch(
                        activeTrackColor: theme.brandPrimary,
                        value: settings.prioritizeHighFreq,
                        onChanged: settingsNotifier.setPrioritizeHighFreq,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Divider(color: theme.borderSubtle),
                  const SizedBox(height: 12),

                  // 2. Review & Display: Swipe Direction -> EN-EN -> Phonetic
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        '左右滑動方向',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: theme.textPrimary,
                        ),
                      ),
                      SquishyTap(
                        onTap: settingsNotifier.toggleSwipeDirection,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: theme.bgSurfaceSecondary,
                            borderRadius:
                                BorderRadius.circular(MarshmallowRadii.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                settings.reverseSwipeDirection
                                    ? '左:學會 / 右:不會'
                                    : '左:不會 / 右:學會',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: theme.textPrimary,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                LucideIcons.arrowLeftRight,
                                size: 13,
                                color: theme.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(color: theme.borderSubtle),
                  const SizedBox(height: 10),

                  // English Definition First (iOS CupertinoSwitch)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '英英釋義優先模式',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: theme.textPrimary,
                          ),
                        ),
                      ),
                      CupertinoSwitch(
                        activeTrackColor: theme.brandPrimary,
                        value: settings.englishDefinitionFirst,
                        onChanged: settingsNotifier.setEnglishDefinitionFirst,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Divider(color: theme.borderSubtle),
                  const SizedBox(height: 12),

                  // Sliding IPA / KK Toggle
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        '音標顯示格式',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: theme.textPrimary,
                        ),
                      ),
                      SizedBox(
                        width: 112,
                        child: MarshmallowSlidingSegmented<PhoneticNotation>(
                          height: 32,
                          padding: const EdgeInsets.all(3),
                          fontSize: 12,
                          selectedValue: settings.phoneticNotation,
                          items: const <({
                            PhoneticNotation value,
                            String label,
                            IconData? icon
                          })>[
                            (
                              value: PhoneticNotation.ipa,
                              label: 'IPA',
                              icon: null
                            ),
                            (
                              value: PhoneticNotation.kk,
                              label: 'KK',
                              icon: null
                            ),
                          ],
                          onSelected: settingsNotifier.setPhoneticNotation,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(color: theme.borderSubtle),
                  const SizedBox(height: 10),

                  // 3. Audio: Auto-speak -> Online Human Voice -> Example Voice
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        '翻面自動唸讀發音',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: theme.textPrimary,
                        ),
                      ),
                      CupertinoSwitch(
                        activeTrackColor: theme.brandPrimary,
                        value: settings.autoSpeakOnFlip,
                        onChanged: settingsNotifier.setAutoSpeakOnFlip,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Divider(color: theme.borderSubtle),
                  const SizedBox(height: 10),

                  // Online Human Voice + Test Voice Button
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '優先線上真人美式發音',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: theme.textPrimary,
                          ),
                        ),
                      ),
                      SquishyTap(
                        pressedScale: 0.92,
                        onTap: () => ref
                            .read(pronunciationServiceProvider)
                            .speakText('vocabulary'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: theme.brandSoftBg,
                            borderRadius: BorderRadius.circular(
                              MarshmallowRadii.pill,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                LucideIcons.volume2,
                                size: 13,
                                color: theme.brandSoftText,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '試聽',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: theme.brandSoftText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      CupertinoSwitch(
                        activeTrackColor: theme.brandPrimary,
                        value: settings.preferOnlineHumanVoice,
                        onChanged: settingsNotifier.setPreferOnlineHumanVoice,
                      ),
                    ],
                  ),
                  if (ref
                      .read(pronunciationServiceProvider)
                      .supportsWebVoicePicker) ...<Widget>[
                    const SizedBox(height: 10),
                    Divider(color: theme.borderSubtle),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            '例句語音聲線',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: theme.textPrimary,
                            ),
                          ),
                        ),
                        SquishyTap(
                          pressedScale: 0.92,
                          onTap: () => ref
                              .read(pronunciationServiceProvider)
                              .speakText(
                                'We should respect everyone\'s opinion during the group discussion.',
                              ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: theme.bgSurfaceSecondary,
                              borderRadius: BorderRadius.circular(
                                MarshmallowRadii.pill,
                              ),
                            ),
                            child: Text(
                              '試聽例句',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: theme.textSecondary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SquishyTap(
                          pressedScale: 0.92,
                          onTap: () => _showVoicePickerSheet(context, ref),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: theme.brandSoftBg,
                              borderRadius: BorderRadius.circular(
                                MarshmallowRadii.pill,
                              ),
                            ),
                            child: Text(
                              '選聲線',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: theme.brandSoftText,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  Divider(color: theme.borderSubtle),
                  const SizedBox(height: 12),

                  // 4. Appearance: Theme Pill Toggle
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        '外觀主題',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: theme.textPrimary,
                        ),
                      ),
                      SquishyTap(
                        onTap: () {
                          final VocallowThemePreference next;
                          if (theme.isGlass) {
                            next = theme.isDark
                                ? VocallowThemePreference.studioLight
                                : VocallowThemePreference.studioDark;
                          } else {
                            next = theme.isDark
                                ? VocallowThemePreference.light
                                : VocallowThemePreference.dark;
                          }
                          settingsNotifier.setThemePreference(next);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: theme.brandSoftBg,
                            borderRadius:
                                BorderRadius.circular(MarshmallowRadii.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                theme.isDark
                                    ? LucideIcons.moon
                                    : LucideIcons.sun,
                                size: 14,
                                color: theme.brandSoftText,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                settings.themePreference ==
                                        VocallowThemePreference.system
                                    ? (theme.isDark ? '烤棉花糖可可夜' : '棉花糖晨光')
                                    : settings.themePreference.labelZh,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: theme.brandSoftText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            Text(
              '字庫管理與著作權聲明',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: theme.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            StudioGlassCard(
              child: Column(
                children: <Widget>[
                  ValueListenableBuilder<PwaInstallStatus>(
                    valueListenable: PwaInstallService.instance.status,
                    builder: (context, pwaInfo, _) {
                      if (!pwaInfo.shouldShowSettingsEntry) {
                        return const SizedBox.shrink();
                      }
                      return Column(
                        children: <Widget>[
                          _SettingsTile(
                            icon: LucideIcons.smartphone,
                            title: '安裝到手機桌面',
                            onTap: () => PwaInstallBanner.showInstallGuideSheet(
                              context,
                              pwaInfo,
                            ),
                          ),
                          Divider(color: theme.borderSubtle),
                        ],
                      );
                    },
                  ),
                  _SettingsTile(
                    icon: LucideIcons.upload,
                    title: '匯入 / 更新單字庫 (CSV / JSON)',
                    onTap: () => _launchImportWizard(context, ref),
                  ),
                  Divider(color: theme.borderSubtle),
                  _SettingsTile(
                    icon: LucideIcons.download,
                    title: '匯出學習紀錄備份 (JSON)',
                    onTap: () => _exportProgressBackup(context, ref),
                  ),
                  Divider(color: theme.borderSubtle),
                  _SettingsTile(
                    icon: LucideIcons.rotateCcw,
                    title: '重置所有學習紀錄',
                    onTap: () => _showResetOrDevSheet(context, ref),
                  ),
                  Divider(color: theme.borderSubtle),
                  _SettingsTile(
                    icon: LucideIcons.qrCode,
                    iconWidget: MarshmallowQrIcon(
                      color: theme.brandSoftText,
                      size: 18,
                    ),
                    title: '分享',
                    onTap: () => _showShareQrSheet(context),
                  ),
                  Divider(color: theme.borderSubtle),
                  _SettingsTile(
                    icon: LucideIcons.circleHelp,
                    iconWidget: MarshmallowHelpIcon(
                      color: theme.brandSoftText,
                      size: 18,
                    ),
                    title: '使用教學',
                    onTap: () => context.push('/tutorial'),
                  ),
                  Divider(color: theme.borderSubtle),
                  _SettingsTile(
                    icon: LucideIcons.heart,
                    iconWidget: MarshmallowHeartIcon(
                      color: theme.brandSoftText,
                      size: 18,
                    ),
                    title: '致謝',
                    onTap: () => _showAcknowledgementsSheet(context),
                  ),
                  Divider(color: theme.borderSubtle),
                  _SettingsTile(
                    icon: LucideIcons.fileText,
                    title: '關於 GXTRO Vocallow 與詞彙表著作權聲明',
                    onTap: () => _showAboutAttributionSheet(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.label,
    required this.value,
    required this.valueColor,
    this.numericValue,
    this.valueSuffix = '',
    this.inlineIcon,
    this.onTap,
  });

  final String label;
  final String value;
  final Color valueColor;
  final int? numericValue;
  final String valueSuffix;
  final IconData? inlineIcon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final valueStyle = TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w800,
      color: valueColor,
    );
    final content = Column(
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: theme.textTertiary,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (inlineIcon != null) ...<Widget>[
              Icon(inlineIcon, size: 17, color: valueColor),
              const SizedBox(width: 4),
            ],
            if (numericValue != null)
              AnimatedCountText(
                value: numericValue!,
                suffix: valueSuffix,
                style: valueStyle,
                delay: const Duration(milliseconds: 60),
                duration: const Duration(milliseconds: 360),
              )
            else
              Text(value, style: valueStyle),
          ],
        ),
      ],
    );

    if (onTap == null) return content;
    return SquishyTap(
      pressedScale: 0.94,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: content,
      ),
    );
  }
}

class _WeeklyReviewChart extends StatefulWidget {
  const _WeeklyReviewChart({
    required this.counts,
    required this.maxWeekly,
    required this.weekdayLabels,
  });

  final List<int> counts;
  final int maxWeekly;
  final List<String> weekdayLabels;

  @override
  State<_WeeklyReviewChart> createState() => _WeeklyReviewChartState();
}

class _WeeklyReviewChartState extends State<_WeeklyReviewChart> {
  static const Cubic _curve = Cubic(0.22, 1.0, 0.36, 1.0);

  bool _entered = false;
  int? _selectedIndex;
  Timer? _entryTimer;

  @override
  void initState() {
    super.initState();
    _entryTimer = Timer(const Duration(milliseconds: 60), () {
      if (!mounted) return;
      setState(() => _entered = true);
    });
  }

  @override
  void dispose() {
    _entryTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          '本週複習節奏',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: theme.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 132,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List<Widget>.generate(
              widget.counts.length,
              (i) {
                final count = widget.counts[i];
                final isToday = i == widget.counts.length - 1;
                final isSelected = _selectedIndex == i;
                final targetHeight = _entered
                    ? math.max(24.0, (count / widget.maxWeekly) * 76.0)
                    : 0.0;

                return Expanded(
                  child: SquishyTap(
                    pressedScale: 0.88,
                    onTap: () {
                      setState(() {
                        _selectedIndex = _selectedIndex == i ? null : i;
                      });
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        SizedBox(
                          height: 24,
                          child: Center(
                            child: AnimatedOpacity(
                              opacity: isSelected ? 1.0 : 0.0,
                              duration: const Duration(milliseconds: 220),
                              curve: _curve,
                              child: AnimatedScale(
                                scale: isSelected ? 1.0 : 0.7,
                                duration: const Duration(milliseconds: 280),
                                curve: const Cubic(0.22, 1.35, 0.36, 1.0),
                                child: AnimatedSlide(
                                  offset: isSelected
                                      ? Offset.zero
                                      : const Offset(0, 0.28),
                                  duration: const Duration(milliseconds: 240),
                                  curve: _curve,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme.brandPrimary.withValues(
                                        alpha: 0.16,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        MarshmallowRadii.pill,
                                      ),
                                    ),
                                    child: Text(
                                      '$count',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: theme.brandPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0.0, end: targetHeight),
                          duration: Duration(milliseconds: 340 + i * 45),
                          curve: _curve,
                          builder: (context, h, child) => AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: isSelected ? 30 : 24,
                            height: h,
                            decoration: BoxDecoration(
                              color: isSelected || isToday
                                  ? theme.brandPrimary
                                  : theme.known.surface,
                              borderRadius: BorderRadius.circular(
                                MarshmallowRadii.pill,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.weekdayLabels[i % widget.weekdayLabels.length],
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected || isToday
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: isSelected
                                ? theme.brandPrimary
                                : (isToday
                                      ? theme.textPrimary
                                      : theme.textTertiary),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _StudyCalendarSheet extends StatefulWidget {
  const _StudyCalendarSheet({
    required this.dailyCountsByDate,
    required this.streakDays,
  });

  final Map<String, int> dailyCountsByDate;
  final int streakDays;

  @override
  State<_StudyCalendarSheet> createState() => _StudyCalendarSheetState();
}

class _StudyCalendarSheetState extends State<_StudyCalendarSheet> {
  static const int _initialPage = 1200;

  late final DateTime _baseMonth;
  late final PageController _pageController;
  late int _currentPage;
  late DateTime _displayedMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _baseMonth = DateTime(now.year, now.month, 1);
    _currentPage = _initialPage;
    _pageController = PageController(initialPage: _initialPage);
    _displayedMonth = _baseMonth;
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  DateTime _monthForPage(int page) {
    return DateTime(_baseMonth.year, _baseMonth.month + (page - _initialPage), 1);
  }

  void _shiftMonth(int delta) {
    if (!_pageController.hasClients) return;
    _pageController.animateToPage(
      _currentPage + delta,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final year = _displayedMonth.year;
    final month = _displayedMonth.month;
    final daysInMonth = DateTime(year, month + 1, 0).day;

    var monthWordsTotal = 0;
    var monthActiveDays = 0;
    for (var d = 1; d <= daysInMonth; d++) {
      final key = formatLocalDateKey(DateTime(year, month, d));
      final cnt = widget.dailyCountsByDate[key] ?? 0;
      if (cnt > 0) {
        monthWordsTotal += cnt;
        monthActiveDays++;
      }
    }

    final totalActiveDays =
        widget.dailyCountsByDate.values.where((v) => v > 0).length;
    final selectedKey = formatLocalDateKey(_selectedDate);
    final selectedCount = widget.dailyCountsByDate[selectedKey] ?? 0;

    const weekdays = <String>['一', '二', '三', '四', '五', '六', '日'];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.borderStrong,
                  borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Icon(
                  LucideIcons.calendarDays,
                  size: 19,
                  color: theme.brandSoftText,
                ),
                const SizedBox(width: 8),
                Text(
                  '複習日曆',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: theme.textPrimary,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: theme.star.bg,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(LucideIcons.flame, size: 13, color: theme.star.text),
                      const SizedBox(width: 4),
                      Text(
                        '連續 ${widget.streakDays} 天 · 累計 $totalActiveDays 天',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: theme.star.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Month Switcher Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                SquishyTap(
                  pressedScale: 0.90,
                  onTap: () => _shiftMonth(-1),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: theme.bgSurfaceSecondary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      LucideIcons.chevronLeft,
                      size: 16,
                      color: theme.textPrimary,
                    ),
                  ),
                ),
                Column(
                  children: <Widget>[
                    Text(
                      '$year 年 $month 月',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: theme.textPrimary,
                      ),
                    ),
                    Text(
                      '本月打卡 $monthActiveDays 天 · 共複習 $monthWordsTotal 字',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: theme.textTertiary,
                      ),
                    ),
                  ],
                ),
                SquishyTap(
                  pressedScale: 0.90,
                  onTap: () => _shiftMonth(1),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: theme.bgSurfaceSecondary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      LucideIcons.chevronRight,
                      size: 16,
                      color: theme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Weekday Header
            Row(
              children: weekdays
                  .map(
                    (w) => Expanded(
                      child: Center(
                        child: Text(
                          w,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: theme.textTertiary,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 8),

            // Calendar Grid (Fixed 6-row height + horizontal swipe PageView)
            LayoutBuilder(
              builder: (context, constraints) {
                final cellWidth = (constraints.maxWidth - 6 * 6) / 7;
                final cellHeight = cellWidth / 1.05;
                final gridHeight = cellHeight * 6 + 6 * 5;
                return SizedBox(
                  height: gridHeight,
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: (page) {
                      setState(() {
                        _currentPage = page;
                        _displayedMonth = _monthForPage(page);
                      });
                    },
                    itemBuilder: (context, page) {
                      final pageMonth = _monthForPage(page);
                      final pYear = pageMonth.year;
                      final pMonth = pageMonth.month;
                      final pDays = DateTime(pYear, pMonth + 1, 0).day;
                      final pLeading = DateTime(pYear, pMonth, 1).weekday - 1;
                      return GridView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          mainAxisSpacing: 6,
                          crossAxisSpacing: 6,
                          childAspectRatio: 1.05,
                        ),
                        itemCount: 42,
                        itemBuilder: (context, index) {
                          if (index < pLeading || index >= pLeading + pDays) {
                            return const SizedBox.shrink();
                          }
                          final day = index - pLeading + 1;
                          final date = DateTime(pYear, pMonth, day);
                          final key = formatLocalDateKey(date);
                          final count = widget.dailyCountsByDate[key] ?? 0;
                          final isToday = date == today;
                          final isSelected = date == _selectedDate;

                          Color bg = Colors.transparent;
                          Color fg = theme.textSecondary;
                          if (count >= 20) {
                            bg = theme.brandPrimary;
                            fg = theme.brandOnPrimary;
                          } else if (count > 0) {
                            bg = theme.known.bg;
                            fg = theme.known.text;
                          } else if (isToday) {
                            bg = theme.bgSurfaceSecondary;
                            fg = theme.textPrimary;
                          }

                          return SquishyTap(
                            pressedScale: 0.90,
                            onTap: () => setState(() => _selectedDate = date),
                            child: Container(
                              decoration: BoxDecoration(
                                color: bg,
                                borderRadius: BorderRadius.circular(12),
                                border: isSelected
                                    ? Border.all(
                                        color: theme.brandPrimary,
                                        width: 1.6,
                                      )
                                    : (isToday && count == 0
                                        ? Border.all(color: theme.borderStrong)
                                        : null),
                              ),
                              alignment: Alignment.center,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  Text(
                                    '$day',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight:
                                          (count > 0 || isToday || isSelected)
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                      color: fg,
                                    ),
                                  ),
                                  if (count > 0)
                                    Container(
                                      width: 4,
                                      height: 4,
                                      margin: const EdgeInsets.only(top: 1),
                                      decoration: BoxDecoration(
                                        color: count >= 20
                                            ? theme.brandOnPrimary
                                                .withValues(alpha: 0.85)
                                            : theme.known.accent,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                );
              },
            ),
            const SizedBox(height: 14),

            // Selected Day Summary Bar
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: theme.bgSurfaceSecondary,
                borderRadius: BorderRadius.circular(MarshmallowRadii.item),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    selectedCount > 0
                        ? LucideIcons.circleCheck
                        : LucideIcons.calendar,
                    size: 16,
                    color: selectedCount > 0
                        ? theme.known.text
                        : theme.textTertiary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      selectedCount > 0
                          ? '${_selectedDate.year}/${_selectedDate.month}/${_selectedDate.day}：共複習 $selectedCount 字'
                          : '${_selectedDate.year}/${_selectedDate.month}/${_selectedDate.day}：尚無複習紀錄',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: theme.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.iconWidget,
  });

  final IconData icon;
  final Widget? iconWidget;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    return SquishyTap(
      onTap: onTap,
      pressedScale: 0.97,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: <Widget>[
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: theme.bgSurfaceSecondary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: iconWidget ??
                  Icon(icon, size: 18, color: theme.brandSoftText),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: theme.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              LucideIcons.chevronRight,
              size: 17,
              color: theme.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}

class _ResetOrDevSheet extends StatefulWidget {
  const _ResetOrDevSheet({
    required this.onResetConfirmed,
    required this.onOpenDeveloperMode,
  });

  final VoidCallback onResetConfirmed;
  final VoidCallback onOpenDeveloperMode;

  @override
  State<_ResetOrDevSheet> createState() => _ResetOrDevSheetState();
}

class _ResetOrDevSheetState extends State<_ResetOrDevSheet> {
  final TextEditingController _controller = TextEditingController();
  String _input = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isDevCode => _input.trim() == '1222';
  bool get _isResetMatch => _input.trim().toUpperCase() == 'RESET';

  void _handleSubmit() {
    if (_isDevCode) {
      Navigator.of(context).pop();
      widget.onOpenDeveloperMode();
    } else if (_isResetMatch) {
      Navigator.of(context).pop();
      widget.onResetConfirmed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final canAct = _isDevCode || _isResetMatch;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(22, 14, 22, 24 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.borderStrong,
                  borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '重置所有學習紀錄',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: theme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '此操作會清空所有已學會單字、重點收藏、複習日曆與題目歸檔。請輸入 RESET 以解鎖確認按鈕。',
              style: TextStyle(
                fontSize: 13,
                color: theme.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              autofocus: true,
              onChanged: (v) => setState(() => _input = v),
              onSubmitted: (_) => _handleSubmit(),
              decoration: InputDecoration(
                hintText: '請輸入 RESET',
                filled: true,
                fillColor: theme.bgSurfaceSecondary,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: SquishyTap(
                enabled: canAct,
                onTap: canAct ? _handleSubmit : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: _isDevCode
                        ? theme.brandPrimary
                        : (_isResetMatch
                            ? theme.unknown.accent
                            : theme.bgSurfaceSecondary),
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _isDevCode ? '進入開發者模式' : '確認重置所有紀錄',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: canAct
                          ? theme.brandOnPrimary
                          : theme.textTertiary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeveloperToolsSheet extends ConsumerWidget {
  const _DeveloperToolsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.marshmallow;
    final store = ref.watch(vocabStoreProvider);
    final notifier = ref.read(vocabStoreProvider.notifier);
    final tts = ref.read(pronunciationServiceProvider);
    final settings = ref.watch(appSettingsProvider);
    final settingsNotifier = ref.read(appSettingsProvider.notifier);

    return Container(
      decoration: BoxDecoration(
        color: theme.bgSurfaceElevated,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(MarshmallowRadii.sheet),
        ),
      ),
      child: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.borderStrong,
                  borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: theme.brandSoftBg,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  child: Text(
                    'DEV 1222',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: theme.brandSoftText,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '開發者測試面板',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: theme.textPrimary,
                    ),
                  ),
                ),
                SquishyTap(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: theme.bgSurfaceSecondary,
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.pill),
                    ),
                    child: Text(
                      '返回',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: theme.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Section 1: Experimental Studio Glass Themes + Revert
            Text(
              '實驗性外觀主題（Studio Glass）',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: theme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _devThemePill(
                  context,
                  label: '銀白玻璃',
                  selected: settings.themePreference ==
                      VocallowThemePreference.studioLight,
                  onTap: () => settingsNotifier.setThemePreference(
                    VocallowThemePreference.studioLight,
                  ),
                ),
                _devThemePill(
                  context,
                  label: '黑曜玻璃',
                  selected: settings.themePreference ==
                      VocallowThemePreference.studioDark,
                  onTap: () => settingsNotifier.setThemePreference(
                    VocallowThemePreference.studioDark,
                  ),
                ),
                _devThemePill(
                  context,
                  label: '返回棉花糖晨光',
                  selected: settings.themePreference ==
                      VocallowThemePreference.light,
                  onTap: () => settingsNotifier.setThemePreference(
                    VocallowThemePreference.light,
                  ),
                ),
                _devThemePill(
                  context,
                  label: '返回可可夜',
                  selected:
                      settings.themePreference == VocallowThemePreference.dark,
                  onTap: () => settingsNotifier.setThemePreference(
                    VocallowThemePreference.dark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Section 2: Live Diagnostics
            Text(
              '即時系統診斷',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: theme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),

            // Live Diagnostics
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.bgSurfaceSecondary,
                borderRadius: BorderRadius.circular(MarshmallowRadii.item),
              ),
              child: Text(
                '詞庫：${store.words.length} 詞 · 歷屆真題：${store.allUniqueExamQuestions.length} 題\n'
                '已學：${store.totalLearnedCount} · 收藏字：${store.totalStarredCount} · 收藏題：${store.totalStarredExamCount}\n'
                '今日：${store.todayReviewedCount} 字 · 連續：${store.streakDays} 天\n'
                '聲線：${tts.activeWebVoiceName ?? '系統預設'}',
                style: TextStyle(
                  fontSize: 12,
                  color: theme.textSecondary,
                  height: 1.55,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Section 3: Real User Data Snapshot (Save & Restore)
            Text(
              '我的真實數據快照（測試前可保存，測完一鍵還原）',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: theme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: SquishyTap(
                    pressedScale: 0.96,
                    onTap: () async {
                      await notifier.devSaveUserSnapshot();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '已保存目前學習數據（已學 ${store.totalLearnedCount} 字・連續 ${store.streakDays} 天）',
                            ),
                          ),
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: BoxDecoration(
                        color: theme.known.bg,
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.pill),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '保存目前數據',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: theme.known.text,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SquishyTap(
                    pressedScale: 0.96,
                    onTap: () async {
                      final ok = await notifier.devRestoreUserSnapshot();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok ? '已還原您先前保存的學習數據' : '尚未保存任何數據快照',
                            ),
                          ),
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: BoxDecoration(
                        color: theme.brandPrimary,
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.pill),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '還原保存數據',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: theme.brandOnPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Adjust Today's Reviewed Count
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  '調整今日複習數',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: theme.textPrimary,
                  ),
                ),
                Text(
                  '${store.todayReviewedCount} 字',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: theme.brandSoftText,
                  ),
                ),
              ],
            ),
            Slider(
              value: store.todayReviewedCount.toDouble().clamp(0, 60),
              min: 0,
              max: 60,
              divisions: 12,
              onChanged: (v) => notifier.devSetTodayReviewedCount(v.round()),
            ),
            const SizedBox(height: 10),

            // Quick Simulation Actions
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _devActionPill(
                  context,
                  label: '模擬 7 天打卡',
                  onTap: () => notifier.devSeedStreakDays(7),
                ),
                _devActionPill(
                  context,
                  label: '模擬 30 天打卡',
                  onTap: () => notifier.devSeedStreakDays(30),
                ),
                _devActionPill(
                  context,
                  label: '標記 30 個已學字',
                  onTap: () =>
                      notifier.devSeedSampleProgress(learnedCount: 30),
                ),
                _devActionPill(
                  context,
                  label: '隨機收藏 10 字',
                  onTap: () =>
                      notifier.devSeedSampleProgress(starredCount: 10),
                ),
                _devActionPill(
                  context,
                  label: '隨機收藏 5 題真題',
                  onTap: () =>
                      notifier.devSeedSampleProgress(starredExams: 5),
                ),
                _devActionPill(
                  context,
                  label: '全部歸零',
                  isDanger: true,
                  onTap: notifier.resetAllRecords,
                ),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _devThemePill(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final theme = context.marshmallow;
    return SquishyTap(
      pressedScale: 0.94,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? theme.brandPrimary : theme.bgSurfaceSecondary,
          borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
          border: Border.all(
            color: selected ? theme.brandPrimary : theme.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: selected ? theme.brandOnPrimary : theme.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _devActionPill(
    BuildContext context, {
    required String label,
    required VoidCallback onTap,
    bool isDanger = false,
  }) {
    final theme = context.marshmallow;
    return SquishyTap(
      pressedScale: 0.94,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: isDanger ? theme.unknown.bg : theme.brandSoftBg,
          borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: isDanger ? theme.unknown.text : theme.brandSoftText,
          ),
        ),
      ),
    );
  }
}
