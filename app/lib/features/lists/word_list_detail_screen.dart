import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/models/vocab_models.dart';
import '../../state/app_providers.dart';
import '../../theme/marshmallow_theme.dart';
import '../../widgets/bookmark_icon.dart';
import '../../widgets/squishy_tap.dart';
import '../../widgets/word_list_transfer_sheets.dart';

class _RemovedListEntry {
  const _RemovedListEntry({
    required this.wordKey,
    required this.wordLabel,
    required this.index,
  });

  final String wordKey;
  final String wordLabel;
  final int index;
}

class WordListDetailScreen extends ConsumerStatefulWidget {
  const WordListDetailScreen({
    super.key,
    required this.listId,
  });

  final String listId;

  @override
  ConsumerState<WordListDetailScreen> createState() =>
      _WordListDetailScreenState();
}

class _WordListDetailScreenState extends ConsumerState<WordListDetailScreen> {
  final List<_RemovedListEntry> _undoStack = <_RemovedListEntry>[];
  bool _chineseFront = false;
  String? _draggingWordKey;
  String? _hoverWordKey;
  bool _hoverDeleteWord = false;

  Future<void> _showAddWordSheet(
    BuildContext context,
    WordListModel list,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddWordToListModal(listId: list.id),
    );
  }

  Future<void> _handleRemoveWord(
    BuildContext context,
    WordListModel list,
    VocabWord w,
  ) async {
    final originalIndex = list.wordKeys.indexOf(w.wordKey);
    if (originalIndex < 0) return;

    final entry = _RemovedListEntry(
      wordKey: w.wordKey,
      wordLabel: w.word,
      index: originalIndex,
    );
    setState(() {
      _undoStack.add(entry);
      if (_undoStack.length > 20) {
        _undoStack.removeAt(0);
      }
    });

    await ref.read(wordListsProvider.notifier).removeWord(list.id, w.wordKey);
    if (!context.mounted) return;

    final theme = context.marshmallow;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        backgroundColor: theme.bgSurfaceElevated,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        content: Text(
          '已從清單移出「${w.word}」',
          style: TextStyle(
            color: theme.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        action: SnackBarAction(
          label: '復原',
          textColor: theme.brandSoftText,
          onPressed: () => _restoreEntry(entry),
        ),
      ),
    );
  }

  Future<void> _restoreEntry(_RemovedListEntry entry) async {
    if (!_undoStack.remove(entry)) return;
    if (mounted) {
      setState(() {});
    }
    await ref.read(wordListsProvider.notifier).restoreWordAt(
          widget.listId,
          entry.wordKey,
          entry.index,
        );
  }

  Future<void> _handleUndoTopBar() async {
    if (_undoStack.isEmpty) return;
    final entry = _undoStack.removeLast();
    setState(() {});
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    await ref.read(wordListsProvider.notifier).restoreWordAt(
          widget.listId,
          entry.wordKey,
          entry.index,
        );
  }

  Future<void> _showRenameDialog(
    BuildContext context,
    WidgetRef ref,
    WordListModel list,
  ) async {
    final controller = TextEditingController(text: list.name);
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final theme = ctx.marshmallow;
        return StatefulBuilder(
          builder: (ctx, setState) {
            final canSave = controller.text.trim().isNotEmpty;
            return AlertDialog(
              backgroundColor: theme.bgSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: Text(
                '重新命名清單',
                style: TextStyle(
                  color: theme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              content: TextField(
                controller: controller,
                autofocus: true,
                maxLength: WordListModel.maxNameLength,
                style: TextStyle(color: theme.textPrimary, fontSize: 15),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: theme.bgSurfaceSecondary,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) async {
                  if (!canSave) return;
                  await ref
                      .read(wordListsProvider.notifier)
                      .renameList(list.id, controller.text);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    '取消',
                    style: TextStyle(color: theme.textSecondary),
                  ),
                ),
                FilledButton(
                  onPressed: canSave
                      ? () async {
                          await ref
                              .read(wordListsProvider.notifier)
                              .renameList(list.id, controller.text);
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        }
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.brandPrimary,
                    foregroundColor: theme.brandOnPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('儲存'),
                ),
              ],
            );
          },
        );
      },
    );
    controller.dispose();
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    WordListModel list,
  ) async {
    final theme = context.marshmallow;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.bgSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MarshmallowRadii.card),
        ),
        titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 10),
        contentPadding: const EdgeInsets.fromLTRB(24, 4, 24, 10),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
        title: Text(
          '刪除清單？',
          style: TextStyle(
            color: theme.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          '確定要刪除「${list.name}」嗎？\n裡面的單字與 FSRS 複習進度都不會受到影響。',
          style: TextStyle(
            color: theme.textSecondary,
            fontSize: 14,
            height: 1.5,
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
              ),
            ),
            child: Text(
              '取消',
              style: TextStyle(
                color: theme.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: theme.unknown.bg,
              foregroundColor: theme.unknown.text,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
              ),
            ),
            child: const Text(
              '刪除',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(wordListsProvider.notifier).deleteList(list.id);
      if (context.mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final lists = ref.watch(wordListsProvider);
    final list = lists.where((l) => l.id == widget.listId).firstOrNull;
    final vocabState = ref.watch(vocabStoreProvider);

    if (list == null) {
      return Scaffold(
        backgroundColor: theme.isGlass ? Colors.transparent : theme.bgCanvas,
        body: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Row(
                  children: <Widget>[
                    SquishyTap(
                      pressedScale: 0.90,
                      onTap: () => context.pop(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: theme.bgSurface,
                          shape: BoxShape.circle,
                          border: Border.all(color: theme.borderSubtle),
                        ),
                        child: Icon(
                          LucideIcons.arrowLeft,
                          size: 18,
                          color: theme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    '找不到這份清單',
                    style: TextStyle(color: theme.textSecondary, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final words = list.wordKeys
        .map(vocabState.wordByKey)
        .whereType<VocabWord>()
        .toList(growable: false);

    return Scaffold(
      backgroundColor: theme.isGlass ? Colors.transparent : theme.bgCanvas,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Top Navigation Bar (matching WordDetailScreen)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
                children: <Widget>[
                  SquishyTap(
                    pressedScale: 0.90,
                    onTap: () => context.pop(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: theme.bgSurface,
                        shape: BoxShape.circle,
                        border: Border.all(color: theme.borderSubtle),
                      ),
                      child: Icon(
                        LucideIcons.arrowLeft,
                        size: 18,
                        color: theme.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '我的清單',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: theme.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Undo Remove Button
                  Semantics(
                    button: true,
                    label: '復原移出',
                    child: SquishyTap(
                      pressedScale: 0.90,
                      onTap: _undoStack.isEmpty ? null : _handleUndoTopBar,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 160),
                        opacity: _undoStack.isEmpty ? 0.38 : 1.0,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: theme.bgSurface,
                            shape: BoxShape.circle,
                            border: Border.all(color: theme.borderSubtle),
                          ),
                          alignment: Alignment.center,
                          child: MarshmallowUndoIcon(
                            size: 17,
                            color: theme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Share / Export Button
                  Semantics(
                    button: true,
                    label: '分享／匯出清單',
                    child: SquishyTap(
                      pressedScale: 0.90,
                      onTap: () => showExportWordListSheet(context, list: list),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: theme.bgSurface,
                          shape: BoxShape.circle,
                          border: Border.all(color: theme.borderSubtle),
                        ),
                        alignment: Alignment.center,
                        child: MarshmallowShareIcon(
                          size: 16,
                          color: theme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Rename Button
                  Semantics(
                    button: true,
                    label: '重新命名',
                    child: SquishyTap(
                      pressedScale: 0.90,
                      onTap: () => _showRenameDialog(context, ref, list),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: theme.bgSurface,
                          shape: BoxShape.circle,
                          border: Border.all(color: theme.borderSubtle),
                        ),
                        alignment: Alignment.center,
                        child: MarshmallowPencilIcon(
                          size: 17,
                          color: theme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Delete Button
                  Semantics(
                    button: true,
                    label: '刪除清單',
                    child: SquishyTap(
                      pressedScale: 0.90,
                      onTap: () => _confirmDelete(context, ref, list),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: theme.bgSurface,
                          shape: BoxShape.circle,
                          border: Border.all(color: theme.borderSubtle),
                        ),
                        alignment: Alignment.center,
                        child: MarshmallowTrashIcon(
                          size: 17,
                          color: theme.unknown.accent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable Body matching WordDetailScreen spacing & cards
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 40),
                children: <Widget>[
                  // Hero Summary Card
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: theme.bgSurface,
                      borderRadius: BorderRadius.circular(MarshmallowRadii.card),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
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
                                  MarshmallowBookmarkIcon(
                                    filled: true,
                                    size: 13,
                                    color: theme.brandSoftText,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '自訂清單',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: theme.brandSoftText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${words.length} 個單字',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: theme.textTertiary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          list.name,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: theme.textPrimary,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Divider(
                          height: 1,
                          color: theme.borderSubtle.withValues(alpha: 0.6),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: SquishyTap(
                                pressedScale: 0.96,
                                onTap: words.isEmpty
                                    ? null
                                    : () {
                                        final deck = ref
                                            .read(vocabStoreProvider.notifier)
                                            .buildCustomListDeck(
                                              list,
                                              chineseFront: _chineseFront,
                                            );
                                        context.push('/review', extra: deck);
                                      },
                                child: Container(
                                  height: 44,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  decoration: BoxDecoration(
                                    color: words.isEmpty
                                        ? theme.bgSurfaceSecondary
                                        : theme.brandSoftBg,
                                    borderRadius: BorderRadius.circular(
                                      MarshmallowRadii.pill,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: <Widget>[
                                      Icon(
                                        LucideIcons.play,
                                        size: 15,
                                        color: words.isEmpty
                                            ? theme.textTertiary
                                            : theme.brandSoftText,
                                      ),
                                      const SizedBox(width: 7),
                                      Text(
                                        '開始滑卡複習',
                                        style: TextStyle(
                                          color: words.isEmpty
                                              ? theme.textTertiary
                                              : theme.brandSoftText,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Semantics(
                              button: true,
                              label: _chineseFront
                                  ? '封面：中文（點此切回英文）'
                                  : '封面：英文（點此切為中文）',
                              child: SquishyTap(
                                pressedScale: 0.90,
                                onTap: () {
                                  setState(
                                    () => _chineseFront = !_chineseFront,
                                  );
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  curve: Curves.easeOutCubic,
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: _chineseFront
                                        ? theme.brandSoftBg
                                        : theme.bgSurfaceSecondary,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    _chineseFront ? '中' : '英',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: _chineseFront
                                          ? theme.brandSoftText
                                          : theme.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Words Section Card
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
                    decoration: BoxDecoration(
                      color: theme.bgSurface,
                      borderRadius: BorderRadius.circular(MarshmallowRadii.card),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Row(
                            children: <Widget>[
                              MarshmallowListIcon(
                                size: 15,
                                color: theme.brandSoftText,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                '清單單字',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: theme.textPrimary,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${words.length} 字',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: theme.textTertiary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Semantics(
                                button: true,
                                label: '新增單字到清單',
                                child: SquishyTap(
                                  pressedScale: 0.90,
                                  onTap: () => _showAddWordSheet(context, list),
                                  child: Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: theme.bgSurfaceSecondary,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: MarshmallowPlusIcon(
                                      size: 14,
                                      color: theme.brandSoftText,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Semantics(
                                button: true,
                                label: '文字抓字匯入',
                                child: SquishyTap(
                                  pressedScale: 0.90,
                                  onTap: () => showImportWordListSheet(
                                    context,
                                    targetListId: list.id,
                                  ),
                                  child: Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: theme.bgSurfaceSecondary,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: MarshmallowSparklesIcon(
                                      size: 14,
                                      color: theme.brandSoftText,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          child: _draggingWordKey != null
                              ? Padding(
                                  padding: const EdgeInsets.only(
                                    right: 4,
                                    bottom: 10,
                                  ),
                                  child: DragTarget<String>(
                                    onWillAcceptWithDetails: (_) {
                                      if (!_hoverDeleteWord) {
                                        setState(() => _hoverDeleteWord = true);
                                      }
                                      return true;
                                    },
                                    onLeave: (_) {
                                      if (_hoverDeleteWord) {
                                        setState(
                                            () => _hoverDeleteWord = false);
                                      }
                                    },
                                    onAcceptWithDetails: (details) {
                                      final targetWord = words
                                          .where(
                                              (x) => x.wordKey == details.data)
                                          .firstOrNull;
                                      setState(() {
                                        _draggingWordKey = null;
                                        _hoverWordKey = null;
                                        _hoverDeleteWord = false;
                                      });
                                      if (targetWord != null) {
                                        HapticFeedback.heavyImpact();
                                        _handleRemoveWord(
                                          context,
                                          list,
                                          targetWord,
                                        );
                                      }
                                    },
                                    builder: (context, candidateData, _) {
                                      final active = _hoverDeleteWord ||
                                          candidateData.isNotEmpty;
                                      return AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 150),
                                        height: 40,
                                        width: double.infinity,
                                        decoration: BoxDecoration(
                                          color: active
                                              ? theme.unknown.bg
                                              : theme.bgSurfaceSecondary,
                                          borderRadius: BorderRadius.circular(
                                            MarshmallowRadii.pill,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: <Widget>[
                                            MarshmallowTrashIcon(
                                              size: 14.5,
                                              color: active
                                                  ? theme.unknown.text
                                                  : theme.textSecondary,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              active
                                                  ? '放開以移出清單'
                                                  : '拖曳至此移出清單',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                                color: active
                                                    ? theme.unknown.text
                                                    : theme.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                        if (words.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 28,
                              horizontal: 12,
                            ),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  MarshmallowBookmarkIcon(
                                    filled: false,
                                    size: 36,
                                    color: theme.textTertiary,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    '這份清單目前是空的',
                                    style: TextStyle(
                                      color: theme.textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '到單字庫點單字右側的書籤圖示，\n或是在單字詳情頁就能加入這份清單。',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: theme.textSecondary,
                                      fontSize: 13,
                                      height: 1.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          for (var i = 0; i < words.length; i++) ...<Widget>[
                            if (i > 0)
                              Divider(
                                height: 1,
                                color:
                                    theme.borderSubtle.withValues(alpha: 0.45),
                              ),
                            DragTarget<String>(
                              onWillAcceptWithDetails: (details) {
                                final accept =
                                    details.data != words[i].wordKey;
                                if (accept &&
                                    _hoverWordKey != words[i].wordKey) {
                                  setState(
                                    () => _hoverWordKey = words[i].wordKey,
                                  );
                                }
                                return accept;
                              },
                              onLeave: (_) {
                                if (_hoverWordKey == words[i].wordKey) {
                                  setState(() => _hoverWordKey = null);
                                }
                              },
                              onAcceptWithDetails: (details) {
                                final fromKey = details.data;
                                final toKey = words[i].wordKey;
                                final oldIdx = list.wordKeys.indexOf(fromKey);
                                final newIdx = list.wordKeys.indexOf(toKey);
                                if (oldIdx >= 0 &&
                                    newIdx >= 0 &&
                                    oldIdx != newIdx) {
                                  HapticFeedback.selectionClick();
                                  ref
                                      .read(wordListsProvider.notifier)
                                      .reorderWord(list.id, oldIdx, newIdx);
                                }
                                setState(() => _hoverWordKey = null);
                              },
                              builder: (context, candidateData, _) {
                                final w = words[i];
                                final highlighted =
                                    _hoverWordKey == w.wordKey &&
                                        candidateData.isNotEmpty;
                                final row = _buildWordRow(
                                  context,
                                  ref,
                                  theme,
                                  list,
                                  w,
                                  highlighted: highlighted,
                                );
                                return LongPressDraggable<String>(
                                  data: w.wordKey,
                                  delay: const Duration(milliseconds: 260),
                                  onDragStarted: () {
                                    HapticFeedback.mediumImpact();
                                    setState(() => _draggingWordKey = w.wordKey);
                                  },
                                  onDragEnd: (_) {
                                    if (mounted) {
                                      setState(() {
                                        _draggingWordKey = null;
                                        _hoverWordKey = null;
                                        _hoverDeleteWord = false;
                                      });
                                    }
                                  },
                                  feedback: Material(
                                    color: Colors.transparent,
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(
                                        maxWidth:
                                            MediaQuery.of(context).size.width -
                                                72,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: theme.bgSurfaceElevated,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: Text(
                                          w.word,
                                          style: TextStyle(
                                            color: theme.textPrimary,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  childWhenDragging: Opacity(
                                    opacity: 0.30,
                                    child: row,
                                  ),
                                  child: row,
                                );
                              },
                            ),
                          ],
                      ],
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

  Widget _buildWordRow(
    BuildContext context,
    WidgetRef ref,
    MarshmallowTheme theme,
    WordListModel list,
    VocabWord w, {
    bool highlighted = false,
  }) {
    final levelPalette = theme.levelPalette(w.gsatLevel);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => context.push('/word/${Uri.encodeComponent(w.wordKey)}'),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        decoration: BoxDecoration(
          color: highlighted ? theme.brandSoftBg : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          w.word,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: theme.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (w.gsatLevel >= 1 && w.gsatLevel <= 6) ...<Widget>[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: levelPalette.bg,
                            borderRadius: BorderRadius.circular(
                              MarshmallowRadii.pill,
                            ),
                          ),
                          child: Text(
                            'Lv.${w.gsatLevel}',
                            style: TextStyle(
                              color: levelPalette.text,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    w.zhMeaning,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Semantics(
              button: true,
              label: '從清單移出',
              child: IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  LucideIcons.x,
                  size: 16,
                  color: theme.textTertiary,
                ),
                onPressed: () => _handleRemoveWord(context, list, w),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddWordToListModal extends ConsumerStatefulWidget {
  const _AddWordToListModal({required this.listId});

  final String listId;

  @override
  ConsumerState<_AddWordToListModal> createState() =>
      _AddWordToListModalState();
}

class _AddWordToListModalState extends ConsumerState<_AddWordToListModal> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final store = ref.watch(vocabStoreProvider);
    final list = ref
        .watch(wordListsProvider)
        .where((l) => l.id == widget.listId)
        .firstOrNull;
    final memberSet = list?.wordKeys.toSet() ?? const <String>{};
    final q = _query.trim().toLowerCase();

    final matches = store.words.where((w) {
      if (q.isEmpty) return true;
      return w.word.toLowerCase().contains(q) ||
          w.zhMeaning.toLowerCase().contains(q);
    }).take(40).toList(growable: false);

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.78,
          ),
          decoration: BoxDecoration(
            color: theme.bgSurface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: <Widget>[
              const SizedBox(height: 10),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.borderSubtle,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
                child: Row(
                  children: <Widget>[
                    Text(
                      '新增單字',
                      style: TextStyle(
                        color: theme.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        LucideIcons.x,
                        size: 18,
                        color: theme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  style: TextStyle(color: theme.textPrimary, fontSize: 14.5),
                  decoration: InputDecoration(
                    hintText: '搜尋英文或中文…',
                    hintStyle: TextStyle(
                      color: theme.textTertiary,
                      fontSize: 14,
                    ),
                    filled: true,
                    fillColor: theme.bgSurfaceSecondary,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              Expanded(
                child: matches.isEmpty
                    ? Center(
                        child: Text(
                          '找不到符合的單字',
                          style: TextStyle(
                            color: theme.textTertiary,
                            fontSize: 14,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        itemCount: matches.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          color: theme.borderSubtle.withValues(alpha: 0.4),
                        ),
                        itemBuilder: (context, idx) {
                          final w = matches[idx];
                          final added = memberSet.contains(w.wordKey);
                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              ref
                                  .read(wordListsProvider.notifier)
                                  .toggleWord(widget.listId, w.wordKey);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 11,
                              ),
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          w.word,
                                          style: TextStyle(
                                            color: theme.textPrimary,
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          w.zhMeaning,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: theme.textSecondary,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: added
                                          ? theme.brandSoftBg
                                          : theme.bgSurfaceSecondary,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: added
                                        ? MarshmallowCheckIcon(
                                            size: 14,
                                            color: theme.brandSoftText,
                                          )
                                        : MarshmallowPlusIcon(
                                            size: 14,
                                            color: theme.textSecondary,
                                          ),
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
  }
}
