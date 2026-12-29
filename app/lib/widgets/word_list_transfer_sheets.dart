import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:qr/qr.dart';
import 'package:share_plus/share_plus.dart';

import '../data/models/vocab_models.dart';
import '../state/app_providers.dart';
import '../theme/marshmallow_theme.dart';
import '../utils/word_list_transfer.dart';
import 'bookmark_icon.dart';
import 'flowing_sand_qr.dart';
import 'qr_scanner_sheet.dart';
import 'squishy_tap.dart';

/// Opens the export/share bottom sheet for an existing custom [list].
/// Supports both compact share codes (for LINE/Discord) and `.json` file export.
Future<void> showExportWordListSheet(
  BuildContext context, {
  required WordListModel list,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ExportWordListSheet(list: list),
  );
}

/// Opens the unified import bottom sheet.
/// Automatically detects Vocallow share codes / `.json` list files vs. raw
/// English paragraphs (text extraction into a custom list).
///
/// If [targetListId] is provided, defaults to adding into that list.
/// Returns the affected [WordListModel] if an import succeeded.
Future<WordListModel?> showImportWordListSheet(
  BuildContext context, {
  String? targetListId,
  String? initialRawText,
}) {
  return showModalBottomSheet<WordListModel?>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ImportWordListSheet(
      targetListId: targetListId,
      initialRawText: initialRawText,
    ),
  );
}

class _ExportWordListSheet extends ConsumerStatefulWidget {
  const _ExportWordListSheet({required this.list});

  final WordListModel list;

  @override
  ConsumerState<_ExportWordListSheet> createState() =>
      _ExportWordListSheetState();
}

class _ExportWordListSheetState extends ConsumerState<_ExportWordListSheet> {
  bool _copied = false;
  bool _exportingFile = false;
  bool _showQr = false;

  String get _shareCode => WordListTransferCodec.encodeCompactShareCode(
        widget.list,
        ref.read(vocabStoreProvider).words,
      );

  String get _shareQrUrl =>
      'https://vocallow.appy002255.workers.dev/app/#/home?import=${Uri.encodeQueryComponent(_shareCode)}';

  Future<void> _copyShareCode() async {
    await Clipboard.setData(ClipboardData(text: _shareCode));
    if (!mounted) return;
    setState(() => _copied = true);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        content: Text('已複製「${widget.list.name}」分享碼，可直接貼給同學！'),
      ),
    );
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  Future<void> _shareCodeViaSystem() async {
    try {
      await Share.share(
        'Vocallow 單字清單「${widget.list.name}」（${widget.list.count} 字）\n'
        '複製整段到 Vocallow「匯入清單」即可載入：\n$_shareCode',
        subject: 'Vocallow 單字清單：${widget.list.name}',
      );
    } catch (_) {
      await _copyShareCode();
    }
  }

  Future<void> _exportJsonFile() async {
    if (_exportingFile) return;
    setState(() => _exportingFile = true);
    try {
      final jsonStr = WordListTransferCodec.encodeJsonFile(widget.list);
      final safeTitle = widget.list.name
          .trim()
          .replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_');
      final fileName =
          'vocallow_list_${safeTitle.isEmpty ? 'custom' : safeTitle}.json';

      if (kIsWeb) {
        await Share.shareXFiles(
          <XFile>[
            XFile.fromData(
              utf8.encode(jsonStr),
              mimeType: 'application/json',
              name: fileName,
            ),
          ],
          subject: 'Vocallow 單字清單：${widget.list.name}',
        );
      } else {
        final dir = await getTemporaryDirectory();
        final file = File(p.join(dir.path, fileName));
        await file.writeAsString(jsonStr);
        await Share.shareXFiles(
          <XFile>[XFile(file.path)],
          subject: 'Vocallow 單字清單：${widget.list.name}',
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('目前瀏覽器不支援直接分享檔案，已建議改用上方「複製分享碼」。'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _exportingFile = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final hasWords = widget.list.count > 0;

    return Container(
      decoration: BoxDecoration(
        color: theme.bgSurface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(MarshmallowRadii.sheet),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.borderSubtle,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '分享清單',
                          style: TextStyle(
                            color: theme.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.list.name} · ${widget.list.count} 字',
                          style: TextStyle(
                            color: theme.textSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      LucideIcons.x,
                      size: 20,
                      color: theme.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Single flat list container with hairline dividers (no nested cards)
              Container(
                decoration: BoxDecoration(
                  color: theme.bgSurfaceSecondary,
                  borderRadius: BorderRadius.circular(MarshmallowRadii.card),
                ),
                child: Column(
                  children: <Widget>[
                    _ExportActionRow(
                      iconWidget: _copied
                          ? MarshmallowCheckIcon(
                              size: 18,
                              color: hasWords
                                  ? theme.brandSoftText
                                  : theme.textTertiary,
                            )
                          : MarshmallowCopyIcon(
                              size: 18,
                              color: hasWords
                                  ? theme.brandSoftText
                                  : theme.textTertiary,
                            ),
                      iconColor: hasWords
                          ? theme.brandSoftText
                          : theme.textTertiary,
                      title: _copied ? '已複製分享碼' : '複製分享碼',
                      enabled: hasWords,
                      onTap: _copyShareCode,
                    ),
                    Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: theme.borderSubtle.withValues(alpha: 0.45),
                    ),
                    _ExportActionRow(
                      iconWidget: MarshmallowShareIcon(
                        size: 18,
                        color: hasWords
                            ? theme.textSecondary
                            : theme.textTertiary,
                      ),
                      iconColor: hasWords
                          ? theme.textSecondary
                          : theme.textTertiary,
                      title: '傳送分享碼',
                      enabled: hasWords,
                      onTap: _shareCodeViaSystem,
                    ),
                    Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: theme.borderSubtle.withValues(alpha: 0.45),
                    ),
                    _ExportActionRow(
                      iconWidget: MarshmallowQrIcon(
                        size: 18,
                        color: hasWords
                            ? (_showQr
                                ? theme.brandSoftText
                                : theme.textSecondary)
                            : theme.textTertiary,
                      ),
                      iconColor: hasWords
                          ? (_showQr
                              ? theme.brandSoftText
                              : theme.textSecondary)
                          : theme.textTertiary,
                      title: 'QR Code',
                      enabled: hasWords,
                      isExpanded: _showQr,
                      onTap: () => setState(() => _showQr = !_showQr),
                    ),
                    ClipRect(
                      child: AnimatedAlign(
                        alignment: Alignment.topCenter,
                        heightFactor: (_showQr && hasWords) ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 280),
                        curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                        child: AnimatedOpacity(
                          opacity: (_showQr && hasWords) ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 200),
                          child: AnimatedScale(
                            scale: (_showQr && hasWords) ? 1.0 : 0.92,
                            duration: const Duration(milliseconds: 280),
                            curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: _ShareCodeQrView(
                                    data: _shareQrUrl,
                                    size: 168,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: theme.borderSubtle.withValues(alpha: 0.45),
                    ),
                    _ExportActionRow(
                      iconWidget: MarshmallowFileTextIcon(
                        size: 18,
                        color: hasWords
                            ? theme.textSecondary
                            : theme.textTertiary,
                      ),
                      iconColor: hasWords
                          ? theme.textSecondary
                          : theme.textTertiary,
                      title: '匯出 JSON 檔',
                      enabled: hasWords && !_exportingFile,
                      onTap: _exportJsonFile,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExportActionRow extends StatelessWidget {
  const _ExportActionRow({
    required this.iconWidget,
    required this.iconColor,
    required this.title,
    required this.enabled,
    required this.onTap,
    this.isExpanded = false,
  });

  final Widget iconWidget;
  final Color iconColor;
  final String title;
  final bool enabled;
  final VoidCallback onTap;
  final bool isExpanded;

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(MarshmallowRadii.card),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: <Widget>[
            iconWidget,
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: enabled ? theme.textPrimary : theme.textTertiary,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            AnimatedRotation(
              turns: isExpanded ? 0.25 : 0.0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: Icon(
                LucideIcons.chevronRight,
                size: 16,
                color: theme.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _QuickFilterPreset { lv3To6, lv4To6, all }

class _ImportWordListSheet extends ConsumerStatefulWidget {
  const _ImportWordListSheet({
    this.targetListId,
    this.initialRawText,
  });

  final String? targetListId;
  final String? initialRawText;

  @override
  ConsumerState<_ImportWordListSheet> createState() =>
      _ImportWordListSheetState();
}

class _ImportWordListSheetState extends ConsumerState<_ImportWordListSheet> {
  final TextEditingController _inputController = TextEditingController();
  final TextEditingController _newListNameController = TextEditingController();

  // Parsed state
  bool _hasParsed = false;
  bool _isSharedListMode = false;
  int _skippedKeysCount = 0;
  int _totalTokensScanned = 0;
  List<VocabWord> _matchedWords = const <VocabWord>[];
  List<String> _unmatchedTokens = const <String>[];
  final Set<String> _selectedKeys = <String>{};

  // Filter state (text extraction mode)
  _QuickFilterPreset _preset = _QuickFilterPreset.lv3To6;
  bool _excludeLearned = false;
  bool _showUnmatched = false;

  // Destination state: null => create new list; non-null => add to existing listId
  String? _selectedTargetListId;
  bool _submitting = false;

  bool _pendingAutoParse = false;

  @override
  void initState() {
    super.initState();
    _selectedTargetListId = widget.targetListId;
    final initial = widget.initialRawText?.trim() ?? '';
    if (initial.isNotEmpty) {
      _inputController.text = initial;
      if (ref.read(vocabStoreProvider).words.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _parseCurrentInput();
        });
      } else {
        _pendingAutoParse = true;
      }
    }
  }

  @override
  void dispose() {
    _inputController.dispose();
    _newListNameController.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (!mounted) return;
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('剪貼簿目前沒有文字內容'),
        ),
      );
      return;
    }
    _inputController.text = text;
    setState(() {});
    _parseCurrentInput();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>['json', 'txt'],
      withData: true,
    );
    if (result == null || result.files.isEmpty || !mounted) return;
    final picked = result.files.first;
    String rawText;
    if (picked.bytes != null) {
      rawText = utf8.decode(picked.bytes!, allowMalformed: true);
    } else if (!kIsWeb && picked.path != null) {
      rawText = await File(picked.path!).readAsString();
    } else {
      return;
    }
    _inputController.text = rawText;
    setState(() {});
    _parseCurrentInput();
  }

  void _parseCurrentInput() {
    final raw = _inputController.text.trim();
    if (raw.isEmpty) return;

    final vocabState = ref.read(vocabStoreProvider);
    final decoded = WordListTransferCodec.tryDecode(
      raw,
      dictionary: vocabState.words,
    );

    if (decoded != null) {
      final resolved = WordListTransferCodec.resolveWordKeys(
        decoded.wordKeys,
        vocabState.words,
      );
      setState(() {
        _hasParsed = true;
        _isSharedListMode = true;
        _matchedWords = resolved.validWords;
        _skippedKeysCount = resolved.skippedCount;
        _unmatchedTokens = const <String>[];
        _totalTokensScanned = decoded.wordKeys.length;
        _selectedKeys
          ..clear()
          ..addAll(resolved.validWords.map((w) => w.wordKey));
        if (_newListNameController.text.trim().isEmpty) {
          _newListNameController.text = decoded.name;
        }
      });
      return;
    }

    final extracted = WordTextExtractor.extract(raw, vocabState.words);
    setState(() {
      _hasParsed = true;
      _isSharedListMode = false;
      _matchedWords = extracted.matchedWords;
      _unmatchedTokens = extracted.unmatchedTokens;
      _totalTokensScanned = extracted.totalTokensScanned;
      _skippedKeysCount = 0;
      _preset = _QuickFilterPreset.lv3To6;
      _excludeLearned = false;
      _showUnmatched = false;
      if (_newListNameController.text.trim().isEmpty) {
        _newListNameController.text = '文章抓字清單';
      }
      _applyFilterSelection(vocabState);
    });
  }

  void _applyFilterSelection(VocabStoreState vocabState) {
    final targetKeys = _existingKeysInTarget();
    _selectedKeys.clear();
    for (final w in _matchedWords) {
      if (targetKeys.contains(w.wordKey)) continue;
      final levelOk = switch (_preset) {
        _QuickFilterPreset.lv3To6 => w.gsatLevel >= 3 && w.gsatLevel <= 6,
        _QuickFilterPreset.lv4To6 => w.gsatLevel >= 4 && w.gsatLevel <= 6,
        _QuickFilterPreset.all => true,
      };
      if (!levelOk) continue;
      if (_excludeLearned &&
          vocabState.progressFor(w.wordKey).status ==
              WordLearningStatus.learned) {
        continue;
      }
      _selectedKeys.add(w.wordKey);
    }
  }

  Set<String> _existingKeysInTarget() {
    if (_selectedTargetListId == null) return const <String>{};
    final list =
        ref.read(wordListsProvider.notifier).byId(_selectedTargetListId!);
    return list?.wordKeys.toSet() ?? const <String>{};
  }

  Future<void> _confirmImport() async {
    if (_submitting || _selectedKeys.isEmpty) return;
    setState(() => _submitting = true);
    try {
      final notifier = ref.read(wordListsProvider.notifier);
      final orderedKeys = _matchedWords
          .where((w) => _selectedKeys.contains(w.wordKey))
          .map((w) => w.wordKey)
          .toList(growable: false);

      WordListModel? affected;
      String message;

      if (_selectedTargetListId == null) {
        final name = _newListNameController.text.trim().isEmpty
            ? (_isSharedListMode ? '匯入的清單' : '文章抓字清單')
            : _newListNameController.text.trim();
        affected = await notifier.createListWithWords(name, orderedKeys);
        message = affected != null
            ? '已建立清單「${affected.name}」（共 ${affected.count} 個單字）'
            : '建立清單失敗，請確認清單名稱';
      } else {
        final target = notifier.byId(_selectedTargetListId!);
        final added = await notifier.addWords(_selectedTargetListId!, orderedKeys);
        affected = notifier.byId(_selectedTargetListId!);
        message = target != null
            ? '已加入 $added 個新單字到「${target.name}」'
            : '已加入 $added 個新單字';
      }

      if (!mounted) return;
      Navigator.of(context).pop(affected);
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(message),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final lists = ref.watch(wordListsProvider);
    final vocabState = ref.watch(vocabStoreProvider);
    if (_pendingAutoParse && vocabState.words.isNotEmpty) {
      _pendingAutoParse = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _parseCurrentInput();
      });
    }
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxHeight = MediaQuery.of(context).size.height * 0.88;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Container(
          decoration: BoxDecoration(
            color: theme.bgSurface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(MarshmallowRadii.sheet),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.borderSubtle,
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.pill),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              _hasParsed
                                  ? (_isSharedListMode ? '匯入清單' : '抓字結果')
                                  : '匯入清單',
                              style: TextStyle(
                                color: theme.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (_hasParsed) ...<Widget>[
                              const SizedBox(height: 2),
                              Text(
                                _isSharedListMode
                                    ? '${_matchedWords.length} 個單字'
                                    : '對齊 ${_matchedWords.length} / $_totalTokensScanned 字',
                                style: TextStyle(
                                  color: theme.textSecondary,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (_hasParsed)
                        TextButton(
                          onPressed: () => setState(() => _hasParsed = false),
                          child: Text(
                            '重新輸入',
                            style: TextStyle(
                              color: theme.brandSoftText,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(
                          LucideIcons.x,
                          size: 20,
                          color: theme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(
                  height: 1,
                  color: theme.borderSubtle.withValues(alpha: 0.6),
                ),
                if (!_hasParsed)
                  _buildInputStep(theme)
                else
                  Flexible(child: _buildPreviewStep(theme, lists, vocabState)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _scanQrCode() async {
    final scanned = await showQrScannerSheet(context);
    if (scanned == null || !mounted) return;
    final payload = extractImportPayloadFromScan(scanned);
    if (payload.isEmpty) return;
    _inputController.text = payload;
    setState(() {});
    _parseCurrentInput();
  }

  Widget _buildInputStep(MarshmallowTheme theme) {
    final hasText = _inputController.text.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              SquishyTap(
                onTap: _pasteFromClipboard,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: theme.bgSurfaceSecondary,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      MarshmallowPasteIcon(
                        size: 14,
                        color: theme.brandSoftText,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '貼上',
                        style: TextStyle(
                          color: theme.brandSoftText,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SquishyTap(
                onTap: _scanQrCode,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: theme.bgSurfaceSecondary,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      MarshmallowQrIcon(
                        size: 14,
                        color: theme.brandSoftText,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '掃描',
                        style: TextStyle(
                          color: theme.brandSoftText,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SquishyTap(
                onTap: _pickFile,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: theme.bgSurfaceSecondary,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      MarshmallowUploadIcon(
                        size: 14,
                        color: theme.brandSoftText,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '選檔',
                        style: TextStyle(
                          color: theme.brandSoftText,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _inputController,
            maxLines: 6,
            minLines: 4,
            style: TextStyle(
              color: theme.textPrimary,
              fontSize: 14,
              height: 1.5,
            ),
            decoration: InputDecoration(
              hintText: '貼上英文文章或分享碼…',
              hintStyle: TextStyle(
                color: theme.textTertiary,
                fontSize: 13.5,
                height: 1.5,
              ),
              filled: true,
              fillColor: theme.bgSurfaceSecondary,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(MarshmallowRadii.item),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.all(14),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: hasText ? _parseCurrentInput : null,
            style: FilledButton.styleFrom(
              backgroundColor: theme.brandSoftBg,
              foregroundColor: theme.brandSoftText,
              disabledBackgroundColor: theme.bgSurfaceSecondary,
              disabledForegroundColor: theme.textTertiary,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
              ),
            ),
            icon: MarshmallowSparklesIcon(
              size: 15,
              color: hasText ? theme.brandSoftText : theme.textTertiary,
            ),
            label: const Text(
              '解析',
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewStep(
    MarshmallowTheme theme,
    List<WordListModel> lists,
    VocabStoreState vocabState,
  ) {
    final existingInTarget = _existingKeysInTarget();
    final selectableCount = _matchedWords
        .where((w) => !existingInTarget.contains(w.wordKey))
        .length;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Destination selector (create new list vs merge into existing)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '匯入目標清單',
                style: TextStyle(
                  color: theme.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    _TargetPill(
                      label: '＋ 建立新清單',
                      selected: _selectedTargetListId == null,
                      onTap: () {
                        setState(() {
                          _selectedTargetListId = null;
                          if (!_isSharedListMode) {
                            _applyFilterSelection(vocabState);
                          }
                        });
                      },
                    ),
                    for (final list in lists) ...<Widget>[
                      const SizedBox(width: 8),
                      _TargetPill(
                        label: '${list.name} (${list.count})',
                        selected: _selectedTargetListId == list.id,
                        onTap: () {
                          setState(() {
                            _selectedTargetListId = list.id;
                            final existing = list.wordKeys.toSet();
                            _selectedKeys.removeWhere(existing.contains);
                          });
                        },
                      ),
                    ],
                  ],
                ),
              ),
              if (_selectedTargetListId == null) ...<Widget>[
                const SizedBox(height: 10),
                TextField(
                  controller: _newListNameController,
                  maxLength: WordListModel.maxNameLength,
                  style: TextStyle(color: theme.textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '輸入新清單名稱…',
                    hintStyle: TextStyle(
                      color: theme.textTertiary,
                      fontSize: 13,
                    ),
                    filled: true,
                    fillColor: theme.bgSurfaceSecondary,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        // Quick Filter Pills (Text Extraction Mode)
        if (!_isSharedListMode && _matchedWords.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  _FilterChip(
                    label: 'Lv.3–6',
                    active: _preset == _QuickFilterPreset.lv3To6,
                    onTap: () {
                      setState(() {
                        _preset = _QuickFilterPreset.lv3To6;
                        _applyFilterSelection(vocabState);
                      });
                    },
                  ),
                  const SizedBox(width: 6),
                  _FilterChip(
                    label: 'Lv.4–6',
                    active: _preset == _QuickFilterPreset.lv4To6,
                    onTap: () {
                      setState(() {
                        _preset = _QuickFilterPreset.lv4To6;
                        _applyFilterSelection(vocabState);
                      });
                    },
                  ),
                  const SizedBox(width: 6),
                  _FilterChip(
                    label: '全選 ($selectableCount)',
                    active: _preset == _QuickFilterPreset.all,
                    onTap: () {
                      setState(() {
                        _preset = _QuickFilterPreset.all;
                        _applyFilterSelection(vocabState);
                      });
                    },
                  ),
                  const SizedBox(width: 6),
                  _FilterChip(
                    label: '排除已學會',
                    active: _excludeLearned,
                    onTap: () {
                      setState(() {
                        _excludeLearned = !_excludeLearned;
                        _applyFilterSelection(vocabState);
                      });
                    },
                  ),
                ],
              ),
            ),
          ),

        if (_skippedKeysCount > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              '已自動略過 $_skippedKeysCount 筆不在官方 6,160 詞庫內的詞條。',
              style: TextStyle(color: theme.textTertiary, fontSize: 12),
            ),
          ),

        // Matched words list
        Flexible(
          child: _matchedWords.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 32,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        LucideIcons.searchX,
                        size: 28,
                        color: theme.textTertiary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '沒有在文字中找到學測詞庫單字',
                        style: TextStyle(
                          color: theme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '請貼上包含英文單字的段落，或確認分享碼是否複製完整。',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: theme.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  children: <Widget>[
                    if (!_isSharedListMode &&
                        _selectedKeys.isEmpty &&
                        _preset != _QuickFilterPreset.all)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: theme.bgSurfaceSecondary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '目前篩選條件下沒有符合的單字，可點上方「全選」查看 Lv.1–2 基礎字。',
                          style: TextStyle(
                            color: theme.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    Container(
                      decoration: BoxDecoration(
                        color: theme.bgSurfaceSecondary,
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.item),
                      ),
                      child: Column(
                        children: <Widget>[
                          for (var i = 0; i < _matchedWords.length; i++) ...<Widget>[
                            if (i > 0)
                              Divider(
                                height: 1,
                                indent: 14,
                                endIndent: 14,
                                color:
                                    theme.borderSubtle.withValues(alpha: 0.45),
                              ),
                            _buildWordRow(
                              theme,
                              _matchedWords[i],
                              alreadyInTarget: existingInTarget
                                  .contains(_matchedWords[i].wordKey),
                              isLearned: vocabState
                                      .progressFor(_matchedWords[i].wordKey)
                                      .status ==
                                  WordLearningStatus.learned,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (_unmatchedTokens.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 12),
                      SquishyTap(
                        onTap: () =>
                            setState(() => _showUnmatched = !_showUnmatched),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: theme.bgSurfaceSecondary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  '未收錄表外詞（${_unmatchedTokens.length}）',
                                  style: TextStyle(
                                    color: theme.textSecondary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Icon(
                                _showUnmatched
                                    ? LucideIcons.chevronUp
                                    : LucideIcons.chevronDown,
                                size: 16,
                                color: theme.textTertiary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_showUnmatched)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: _unmatchedTokens
                                .take(60)
                                .map(
                                  (tok) => Container(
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
                                      tok,
                                      style: TextStyle(
                                        color: theme.textTertiary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(growable: false),
                          ),
                        ),
                    ],
                  ],
                ),
        ),

        // Bottom Action Bar
        Divider(height: 1, color: theme.borderSubtle.withValues(alpha: 0.6)),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '已選 ${_selectedKeys.length} 個單字',
                  style: TextStyle(
                    color: theme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              FilledButton(
                onPressed: _selectedKeys.isNotEmpty && !_submitting
                    ? _confirmImport
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: theme.brandSoftBg,
                  foregroundColor: theme.brandSoftText,
                  disabledBackgroundColor: theme.bgSurfaceSecondary,
                  disabledForegroundColor: theme.textTertiary,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                ),
                child: Text(
                  _selectedTargetListId == null ? '建立並匯入' : '加入清單',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWordRow(
    MarshmallowTheme theme,
    VocabWord w, {
    required bool alreadyInTarget,
    required bool isLearned,
  }) {
    final selected = _selectedKeys.contains(w.wordKey);
    final levelLabel = w.gsatLevel > 0 ? 'Lv.${w.gsatLevel}' : '附錄';

    return InkWell(
      onTap: alreadyInTarget
          ? null
          : () {
              setState(() {
                if (selected) {
                  _selectedKeys.remove(w.wordKey);
                } else {
                  _selectedKeys.add(w.wordKey);
                }
              });
            },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: <Widget>[
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: alreadyInTarget
                    ? theme.bgSurface
                    : (selected ? theme.brandPrimary : theme.bgSurface),
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: alreadyInTarget
                      ? theme.borderSubtle
                      : (selected ? theme.brandPrimary : theme.borderStrong),
                ),
              ),
              alignment: Alignment.center,
              child: alreadyInTarget || selected
                  ? Icon(
                      LucideIcons.check,
                      size: 14,
                      color: alreadyInTarget
                          ? theme.textTertiary
                          : theme.brandOnPrimary,
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          w.word,
                          style: TextStyle(
                            color: alreadyInTarget
                                ? theme.textTertiary
                                : theme.textPrimary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: theme.bgSurface,
                          borderRadius:
                              BorderRadius.circular(MarshmallowRadii.pill),
                        ),
                        child: Text(
                          levelLabel,
                          style: TextStyle(
                            color: theme.textSecondary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (alreadyInTarget) ...<Widget>[
                        const SizedBox(width: 6),
                        Text(
                          '已在清單',
                          style: TextStyle(
                            color: theme.textTertiary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ] else if (isLearned) ...<Widget>[
                        const SizedBox(width: 6),
                        Text(
                          '已學過',
                          style: TextStyle(
                            color: theme.known.text,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    w.zhMeaning,
                    style: TextStyle(
                      color: theme.textSecondary,
                      fontSize: 12.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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

class _TargetPill extends StatelessWidget {
  const _TargetPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    return SquishyTap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? theme.brandSoftBg : theme.bgSurfaceSecondary,
          borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? theme.brandSoftText : theme.textSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ShareCodeQrView extends StatelessWidget {
  const _ShareCodeQrView({
    required this.data,
    this.size = 176,
  });

  final String data;
  final double size;

  @override
  Widget build(BuildContext context) {
    final qr = QrCode(
      payload: QrPayload.fromString(data),
      errorCorrectLevel: QrErrorCorrectLevel.medium,
    );
    final img = QrImage(qr);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SimpleQrPainter(img),
      ),
    );
  }
}

class _SimpleQrPainter extends CustomPainter {
  _SimpleQrPainter(this.qrImage);

  final QrImage qrImage;

  void _drawFinder(Canvas canvas, double x, double y, double cell, Paint ink) {
    final outer = Rect.fromLTWH(x, y, 7 * cell, 7 * cell);
    final innerBg = Rect.fromLTWH(x + cell, y + cell, 5 * cell, 5 * cell);
    final core = Rect.fromLTWH(x + 2 * cell, y + 2 * cell, 3 * cell, 3 * cell);

    canvas.drawRRect(
      RRect.fromRectAndRadius(outer, Radius.circular(cell * 1.6)),
      ink,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(innerBg, Radius.circular(cell * 1.0)),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(core, Radius.circular(cell * 0.7)),
      ink,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final count = qrImage.moduleCount;
    final cell = size.width / count;
    final ink = Paint()
      ..color = const Color(0xFF1D1819)
      ..isAntiAlias = true
      ..style = PaintingStyle.fill;

    // Rounded finder eyes (top-left, top-right, bottom-left)
    _drawFinder(canvas, 0, 0, cell, ink);
    _drawFinder(canvas, (count - 7) * cell, 0, cell, ink);
    _drawFinder(canvas, 0, (count - 7) * cell, cell, ink);

    // Smooth circular dot-matrix modules (Marshmallow aesthetic, no seam lines)
    final radius = cell * 0.43;
    for (var r = 0; r < count; r++) {
      for (var c = 0; c < count; c++) {
        if (!qrImage.isDark(r, c)) continue;
        final inFinder = (r < 7 && c < 7) ||
            (r < 7 && c >= count - 7) ||
            (r >= count - 7 && c < 7);
        if (inFinder) continue;
        canvas.drawCircle(
          Offset((c + 0.5) * cell, (r + 0.5) * cell),
          radius,
          ink,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SimpleQrPainter oldDelegate) =>
      oldDelegate.qrImage != qrImage;
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    return SquishyTap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: active ? theme.brandSoftBg : theme.bgSurfaceSecondary,
          borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? theme.brandSoftText : theme.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
