import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/models/vocab_models.dart';
import '../state/app_providers.dart';
import '../theme/marshmallow_theme.dart';
import 'squishy_tap.dart';

/// Opens the reusable "加入清單" bottom sheet for a single word.
Future<void> showAddToListSheet(
  BuildContext context, {
  required String wordKey,
  required String wordLabel,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => AddToListSheet(
      wordKey: wordKey,
      wordLabel: wordLabel,
    ),
  );
}

/// Opens a lightweight dialog to create a new custom word list.
Future<WordListModel?> showCreateWordListDialog(
  BuildContext context,
  WidgetRef ref, {
  String? initialWordKey,
}) async {
  final controller = TextEditingController();
  var submitting = false;
  final created = await showDialog<WordListModel?>(
    context: context,
    useRootNavigator: true,
    builder: (ctx) {
      final theme = ctx.marshmallow;
      return StatefulBuilder(
        builder: (ctx, setState) {
          final canSubmit = !submitting && controller.text.trim().isNotEmpty;
          Future<void> submit() async {
            if (submitting || controller.text.trim().isEmpty) return;
            setState(() => submitting = true);
            final list = await ref
                .read(wordListsProvider.notifier)
                .createList(
                  controller.text,
                  initialWordKey: initialWordKey,
                );
            if (ctx.mounted) Navigator.of(ctx).pop(list);
          }

          return AlertDialog(
            backgroundColor: theme.bgSurface,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(MarshmallowRadii.card),
            ),
            titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 10),
            contentPadding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
            actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
            title: Text(
              '建立新清單',
              style: TextStyle(
                color: theme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            content: TextField(
              controller: controller,
              autofocus: true,
              enabled: !submitting,
              maxLength: WordListModel.maxNameLength,
              style: TextStyle(color: theme.textPrimary, fontSize: 15),
              decoration: InputDecoration(
                hintText: '例如：模考易錯字、小考範圍',
                hintStyle: TextStyle(color: theme.textTertiary, fontSize: 14),
                counterStyle: TextStyle(
                  color: theme.textTertiary,
                  fontSize: 12,
                ),
                filled: true,
                fillColor: theme.bgSurfaceSecondary,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => submit(),
            ),
            actions: <Widget>[
              TextButton(
                onPressed:
                    submitting ? null : () => Navigator.of(ctx).pop(null),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 11,
                  ),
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
                onPressed: canSubmit ? submit : null,
                style: FilledButton.styleFrom(
                  backgroundColor: theme.brandSoftBg,
                  foregroundColor: theme.brandSoftText,
                  disabledBackgroundColor: theme.bgSurfaceSecondary,
                  disabledForegroundColor: theme.textTertiary,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                ),
                child: Text(
                  submitting ? '建立中…' : '建立',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          );
        },
      );
    },
  );
  controller.dispose();
  if (created != null && context.mounted) {
    final theme = context.marshmallow;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 92),
        duration: const Duration(seconds: 2),
        backgroundColor: theme.bgSurfaceElevated,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        content: Text(
          '已建立清單「${created.name}」',
          style: TextStyle(
            color: theme.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
  return created;
}

class AddToListSheet extends ConsumerStatefulWidget {
  const AddToListSheet({
    super.key,
    required this.wordKey,
    required this.wordLabel,
  });

  final String wordKey;
  final String wordLabel;

  @override
  ConsumerState<AddToListSheet> createState() => _AddToListSheetState();
}

class _AddToListSheetState extends ConsumerState<AddToListSheet> {
  final TextEditingController _newNameController = TextEditingController();
  bool _creating = false;

  @override
  void dispose() {
    _newNameController.dispose();
    super.dispose();
  }

  Future<void> _handleCreateAndAdd() async {
    final text = _newNameController.text.trim();
    if (text.isEmpty || _creating) return;
    setState(() => _creating = true);
    try {
      await ref.read(wordListsProvider.notifier).createList(
            text,
            initialWordKey: widget.wordKey,
          );
      _newNameController.clear();
    } finally {
      if (mounted) {
        setState(() => _creating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final lists = ref.watch(wordListsProvider);
    final vocabState = ref.watch(vocabStoreProvider);
    final isStarred = vocabState.progressFor(widget.wordKey).isStarred;
    final starredCount = vocabState.progressByKey.values
        .where((p) => p.isStarred)
        .length;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: theme.bgSurface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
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
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '加入清單',
                          style: TextStyle(
                            color: theme.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.wordLabel,
                          style: TextStyle(
                            color: theme.textSecondary,
                            fontSize: 13,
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
            ),
            Divider(height: 1, color: theme.borderSubtle.withValues(alpha: 0.6)),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                children: <Widget>[
                  _ListToggleRow(
                    icon: LucideIcons.star,
                    iconColor: theme.star.accent,
                    title: '收藏單字',
                    subtitle: '$starredCount 字',
                    selected: isStarred,
                    onTap: () => ref
                        .read(vocabStoreProvider.notifier)
                        .toggleStar(widget.wordKey),
                  ),
                  if (lists.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 6),
                    for (final list in lists) ...<Widget>[
                      _ListToggleRow(
                        icon: LucideIcons.bookmark,
                        iconColor: theme.brandPrimary,
                        title: list.name,
                        subtitle: '${list.count} 字',
                        selected: list.contains(widget.wordKey),
                        onTap: () => ref
                            .read(wordListsProvider.notifier)
                            .toggleWord(list.id, widget.wordKey),
                      ),
                      const SizedBox(height: 6),
                    ],
                  ] else ...<Widget>[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Text(
                        '還沒有自訂清單，在下方輸入名稱就能直接建立並加入。',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: theme.textTertiary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Divider(height: 1, color: theme.borderSubtle.withValues(alpha: 0.6)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _newNameController,
                      maxLength: WordListModel.maxNameLength,
                      style: TextStyle(color: theme.textPrimary, fontSize: 14),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: '直接新增清單名稱…',
                        hintStyle: TextStyle(
                          color: theme.textTertiary,
                          fontSize: 13,
                        ),
                        filled: true,
                        fillColor: theme.bgSurfaceSecondary,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                      ),
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _handleCreateAndAdd(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SquishyTap(
                    onTap: _newNameController.text.trim().isNotEmpty &&
                            !_creating
                        ? _handleCreateAndAdd
                        : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: _newNameController.text.trim().isNotEmpty
                            ? theme.brandPrimary
                            : theme.bgSurfaceSecondary,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '新增並加入',
                        style: TextStyle(
                          color: _newNameController.text.trim().isNotEmpty
                              ? theme.brandOnPrimary
                              : theme.textTertiary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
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

class _ListToggleRow extends StatelessWidget {
  const _ListToggleRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    return SquishyTap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? theme.brandSoftBg : theme.bgSurfaceSecondary,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 18, color: iconColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: TextStyle(
                      color: theme.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: theme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected ? LucideIcons.circleCheck : LucideIcons.circle,
              size: 20,
              color: selected ? theme.brandPrimary : theme.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
