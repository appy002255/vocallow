import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/models/vocab_models.dart';
import '../../services/pronunciation_service.dart';
import '../../state/app_providers.dart';
import '../../theme/marshmallow_theme.dart';
import '../../utils/word_decomposition.dart';
import '../../widgets/add_to_list_sheet.dart';
import '../../widgets/bookmark_icon.dart';
import '../../widgets/squishy_tap.dart';
import '../../widgets/star_icon.dart';

enum _LibrarySegment {
  levels('級數'),
  prefixes('字首'),
  roots('字根'),
  suffixes('字尾'),
  appendix('附錄');

  const _LibrarySegment(this.label);
  final String label;
}

enum _StatusFilter {
  all('全部'),
  highFreq('歷屆'),
  newWord('未學'),
  learning('學習中'),
  learned('已學過'),
  starred('重點');

  const _StatusFilter(this.label);
  final String label;
}

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({
    super.key,
    this.initialSegment,
    this.initialLevel,
    this.initialStatusFilter,
  });

  final String? initialSegment;
  final int? initialLevel;
  final String? initialStatusFilter;

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  late final PageController _pageController;
  late _LibrarySegment _segment;
  late _StatusFilter _statusFilter;
  int? _selectedLevel;
  AppendixCategory? _selectedAppendix;
  String _searchQuery = '';
  final ValueNotifier<bool> _controlsVisible = ValueNotifier<bool>(true);

  bool _handleWordListScroll(ScrollUpdateNotification notification) {
    final delta = notification.scrollDelta ?? 0;
    final pixels = notification.metrics.pixels;
    if (pixels <= 8 && !_controlsVisible.value) {
      _controlsVisible.value = true;
    } else if (delta > 6 && pixels > 24 && _controlsVisible.value) {
      _controlsVisible.value = false;
    } else if (delta < -6 && !_controlsVisible.value) {
      _controlsVisible.value = true;
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    _segment = _parseSegment(widget.initialSegment);
    _pageController = PageController(initialPage: _segment.index);
    _statusFilter = _parseStatus(widget.initialStatusFilter);
    _selectedLevel = widget.initialLevel;
  }

  @override
  void didUpdateWidget(covariant LibraryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSegment != oldWidget.initialSegment) {
      _segment = _parseSegment(widget.initialSegment);
      if (_segment != _LibrarySegment.appendix) {
        _selectedAppendix = null;
      }
      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _segment.index,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        );
      }
    }
    if (widget.initialLevel != oldWidget.initialLevel) {
      _selectedLevel = widget.initialLevel;
    }
    if (widget.initialStatusFilter != oldWidget.initialStatusFilter) {
      _statusFilter = _parseStatus(widget.initialStatusFilter);
    }
  }

  _LibrarySegment _parseSegment(String? raw) {
    switch (raw) {
      case 'prefixes':
        return _LibrarySegment.prefixes;
      case 'roots':
        return _LibrarySegment.roots;
      case 'suffixes':
        return _LibrarySegment.suffixes;
      case 'appendix':
        return _LibrarySegment.appendix;
      default:
        return _LibrarySegment.levels;
    }
  }

  _StatusFilter _parseStatus(String? raw) {
    switch (raw) {
      case 'high_freq':
      case 'highfreq':
        return _StatusFilter.highFreq;
      case 'new':
        return _StatusFilter.newWord;
      case 'learning':
        return _StatusFilter.learning;
      case 'learned':
        return _StatusFilter.learned;
      case 'starred':
        return _StatusFilter.starred;
      default:
        return _StatusFilter.all;
    }
  }

  @override
  void dispose() {
    _controlsVisible.dispose();
    _pageController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Strips common Latin diacritics (e.g. café -> cafe) for seamless offline search.
  String _normalizeForSearch(String input) {
    const map = <String, String>{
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
    final lower = input.toLowerCase();
    final buffer = StringBuffer();
    for (final rune in lower.runes) {
      final ch = String.fromCharCode(rune);
      buffer.write(map[ch] ?? ch);
    }
    return buffer.toString();
  }

  bool _matchesQuery(VocabWord word, String normalizedQuery) {
    if (normalizedQuery.isEmpty) return true;
    final haystack = <String>[
      word.word,
      word.rawHeadword,
      word.zhMeaning,
      word.rootBreakdown ?? '',
      ...word.variants,
      ...word.inflections,
      ...word.derivedForms.map((d) => d.word),
    ].join(' ');
    return _normalizeForSearch(haystack).contains(normalizedQuery);
  }

  bool _matchesStatus(VocabWord word, WordProgress progress) {
    switch (_statusFilter) {
      case _StatusFilter.all:
        return true;
      case _StatusFilter.highFreq:
        return word.gsatLevel >= 3 &&
            word.gsatLevel <= 6 &&
            word.examQuestions.isNotEmpty;
      case _StatusFilter.newWord:
        return progress.status == WordLearningStatus.newWord;
      case _StatusFilter.learning:
        return progress.status == WordLearningStatus.learning;
      case _StatusFilter.learned:
        return progress.status == WordLearningStatus.learned;
      case _StatusFilter.starred:
        return progress.isStarred;
    }
  }

  IconData _appendixIcon(AppendixCategory category) {
    switch (category) {
      case AppendixCategory.numbers:
        return LucideIcons.hash;
      case AppendixCategory.weekdays:
        return LucideIcons.calendarDays;
      case AppendixCategory.months:
        return LucideIcons.calendar;
      case AppendixCategory.seasons:
        return LucideIcons.sun;
      case AppendixCategory.countriesRegions:
        return LucideIcons.globe;
      case AppendixCategory.continents:
        return LucideIcons.map;
      case AppendixCategory.oceans:
        return LucideIcons.waves;
      case AppendixCategory.religions:
        return LucideIcons.landmark;
      case AppendixCategory.posTerms:
        return LucideIcons.tag;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final store = ref.watch(vocabStoreProvider);
    final tts = ref.read(pronunciationServiceProvider);
    final normalizedQuery = _normalizeForSearch(_searchQuery.trim());

    // Filtered word list when viewing Levels or an opened Appendix category
    final filteredWords = store.words.where((w) {
      if (_segment == _LibrarySegment.appendix && _selectedAppendix != null) {
        if (w.appendixCategory != _selectedAppendix) return false;
      } else {
        if (w.appendixCategory != null) return false;
        if (_selectedLevel != null && w.gsatLevel != _selectedLevel) {
          return false;
        }
      }
      if (!_matchesStatus(w, store.progressFor(w.wordKey))) return false;
      return _matchesQuery(w, normalizedQuery);
    }).toList();

    final showFloatingStudyCta =
        (_segment == _LibrarySegment.levels ||
            (_segment == _LibrarySegment.appendix &&
                _selectedAppendix != null)) &&
        filteredWords.isNotEmpty;

    return Scaffold(
      backgroundColor: theme.isGlass ? Colors.transparent : theme.bgCanvas,
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
        bottom: false,
        child: Stack(
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        '單字庫',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: theme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),

                // Search Bar (Vanilla Milk rounded input)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _searchQuery = value),
                    style: TextStyle(
                      fontSize: 14,
                      color: theme.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: '搜尋單字或中文',
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: theme.textTertiary,
                      ),
                      prefixIcon: Icon(
                        LucideIcons.search,
                        size: 18,
                        color: theme.textTertiary,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                LucideIcons.x,
                                size: 16,
                                color: theme.textTertiary,
                              ),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: theme.bgSurfaceSecondary,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.item),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // 5-Segment Marshmallow Sliding Pill Switcher (級數 / 字首 / 字根 / 字尾 / 附錄)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: MarshmallowSlidingSegmented<_LibrarySegment>(
                    height: 42,
                    padding: const EdgeInsets.all(4),
                    fontSize: 13,
                    selectedValue: _segment,
                    pageController: _pageController,
                    items: _LibrarySegment.values
                        .map(
                          (seg) => (
                            value: seg,
                            label: seg.label,
                            icon: null as IconData?,
                          ),
                        )
                        .toList(),
                    onSelected: (seg) {
                      setState(() {
                        _segment = seg;
                        _controlsVisible.value = true;
                        if (seg != _LibrarySegment.appendix) {
                          _selectedAppendix = null;
                        }
                      });
                      if (_pageController.hasClients) {
                        _pageController.animateToPage(
                          seg.index,
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                        );
                      }
                    },
                  ),
                ),

                const SizedBox(height: 10),

                // Main Content Body (horizontal swipe between segments)
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (index) {
                      final nextSeg = _LibrarySegment.values[index];
                      if (_segment != nextSeg) {
                        setState(() {
                          _segment = nextSeg;
                          _controlsVisible.value = true;
                          if (nextSeg != _LibrarySegment.appendix) {
                            _selectedAppendix = null;
                          }
                        });
                      }
                    },
                    children: <Widget>[
                      NotificationListener<ScrollUpdateNotification>(
                        onNotification: _handleWordListScroll,
                        child: _buildWordListView(
                          context,
                          filteredWords,
                          store,
                          tts,
                          hasFloatingCta: showFloatingStudyCta,
                          headerSliver: SliverAppBar(
                            floating: true,
                            snap: false,
                            pinned: false,
                            automaticallyImplyLeading: false,
                            backgroundColor: theme.isGlass
                                ? Colors.transparent
                                : theme.bgCanvas,
                            surfaceTintColor: Colors.transparent,
                            elevation: 0,
                            scrolledUnderElevation: 0,
                            toolbarHeight: 96,
                            titleSpacing: 0,
                            title: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                _buildStatusFilterBar(context),
                                const SizedBox(height: 10),
                                ScrollConfiguration(
                                  behavior: ScrollConfiguration.of(context)
                                      .copyWith(scrollbars: false),
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    physics: const BouncingScrollPhysics(),
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      0,
                                      20,
                                      0,
                                    ),
                                    child: Row(
                                      children: <Widget>[
                                        _LevelFilterChip(
                                          label: '全部級數',
                                          selected: _selectedLevel == null,
                                          bg: theme.bgSurfaceSecondary,
                                          textColor: theme.textPrimary,
                                          onTap: () => setState(
                                            () => _selectedLevel = null,
                                          ),
                                        ),
                                        for (int lv = 1;
                                            lv <= 6;
                                            lv++) ...<Widget>[
                                          const SizedBox(width: 5),
                                          _LevelFilterChip(
                                            label: 'Lv.$lv',
                                            selected: _selectedLevel == lv,
                                            bg: theme.levelPalette(lv).bg,
                                            textColor:
                                                theme.levelPalette(lv).text,
                                            onTap: () => setState(
                                              () => _selectedLevel = lv,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                              ],
                            ),
                          ),
                        ),
                      ),
                      _buildMorphemeGrid(
                        context,
                        MorphemeType.prefix,
                        store,
                        normalizedQuery,
                      ),
                      _buildMorphemeGrid(
                        context,
                        MorphemeType.root,
                        store,
                        normalizedQuery,
                      ),
                      _buildMorphemeGrid(
                        context,
                        MorphemeType.suffix,
                        store,
                        normalizedQuery,
                      ),
                      _selectedAppendix == null
                          ? _buildAppendixGrid(context, store)
                          : Column(
                              children: <Widget>[
                                _buildStatusFilterBar(context),
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(20, 10, 20, 0),
                                  child: Row(
                                    children: <Widget>[
                                      TextButton.icon(
                                        onPressed: () => setState(
                                            () => _selectedAppendix = null),
                                        icon: Icon(
                                          LucideIcons.arrowLeft,
                                          size: 15,
                                          color: theme.brandSoftText,
                                        ),
                                        label: Text(
                                          '返回 9 大附錄分類',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: theme.brandSoftText,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        _selectedAppendix!.labelZh,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: theme.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Expanded(
                                  child: _buildWordListView(
                                    context,
                                    filteredWords,
                                    store,
                                    tts,
                                    hasFloatingCta: showFloatingStudyCta,
                                  ),
                                ),
                              ],
                            ),
                    ],
                  ),
                ),
              ],
            ),

            // Sticky Study CTA Pill above Floating Bottom Nav (auto-hides on scroll down)
            if (showFloatingStudyCta)
              Positioned(
                left: 20,
                right: 20,
                bottom: 92 + MediaQuery.paddingOf(context).bottom,
                child: ValueListenableBuilder<bool>(
                  valueListenable: _controlsVisible,
                  builder: (context, visible, child) {
                    return IgnorePointer(
                      ignoring: !visible,
                      child: AnimatedSlide(
                        offset: visible ? Offset.zero : const Offset(0, 2.2),
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        child: child,
                      ),
                    );
                  },
                  child: Center(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.pill),
                      boxShadow: theme.ctaGlowShadow,
                    ),
                    child: Material(
                      color: theme.brandPrimary,
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.pill),
                      child: InkWell(
                      onTap: () {
                        final deck = ReviewDeckRequest(
                          title: _selectedAppendix != null
                              ? '附錄：${_selectedAppendix!.labelZh}'
                              : (_selectedLevel != null
                                  ? '學測 Level $_selectedLevel (${_statusFilter.label})'
                                  : '篩選清單 (${_statusFilter.label})'),
                          deckType: _selectedAppendix != null
                              ? StudyDeckType.appendix
                              : StudyDeckType.customFilter,
                          wordKeys: filteredWords
                              .map((w) => w.wordKey)
                              .toList(growable: false),
                        );
                        context.push('/review', extra: deck);
                      },
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.pill),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 13,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              LucideIcons.play,
                              size: 16,
                              color: theme.brandOnPrimary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '滑動複習此篩選清單',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: theme.brandOnPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              ),
              ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildStatusFilterBar(BuildContext context) {
    final theme = context.marshmallow;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: SizedBox(
        height: 36,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: _StatusFilter.values.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final filter = _StatusFilter.values[index];
            final selected = _statusFilter == filter;
            return GestureDetector(
              onTap: () => setState(() => _statusFilter = filter),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: selected ? theme.brandSoftBg : theme.bgSurfaceSecondary,
                  borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (filter == _StatusFilter.starred) ...<Widget>[
                      MarshmallowStarIcon(
                        filled: true,
                        size: 14,
                        color: selected ? theme.brandSoftText : theme.star.accent,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      filter.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? theme.brandSoftText
                            : theme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildWordListView(
    BuildContext context,
    List<VocabWord> words,
    VocabStoreState store,
    PronunciationService tts, {
    required bool hasFloatingCta,
    Widget? headerSliver,
  }) {
    final theme = context.marshmallow;

    if (words.isEmpty) {
      final emptyBody = Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                LucideIcons.searchX,
                size: 40,
                color: theme.textTertiary,
              ),
              const SizedBox(height: 12),
              Text(
                '找不到符合條件的單字',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: theme.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.brandSoftBg,
                  foregroundColor: theme.brandSoftText,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                ),
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _searchQuery = '';
                    _selectedLevel = null;
                    _statusFilter = _StatusFilter.all;
                  });
                },
                child: const Text('清除篩選條件'),
              ),
            ],
          ),
        ),
      );
      if (headerSliver != null) {
        return CustomScrollView(
          slivers: <Widget>[
            headerSliver,
            SliverFillRemaining(hasScrollBody: false, child: emptyBody),
          ],
        );
      }
      return emptyBody;
    }

    Widget itemBuilder(BuildContext context, int index) {
        final word = words[index];
        final progress = store.progressFor(word.wordKey);
        final levelPalette = theme.levelPalette(word.gsatLevel);

        final extraCount = word.variants.length + word.derivedForms.length;
        final compactTitle = extraCount >= 3
            ? word.word
            : word.rawHeadword;
        final overflowHint = extraCount >= 3 ? '(+$extraCount 變體)' : null;

        return RepaintBoundary(
          child: Material(
            color: theme.isGlass
                ? theme.bgSurface.withValues(alpha: 0.72)
                : theme.bgSurface,
            borderRadius: BorderRadius.circular(MarshmallowRadii.item),
            child: InkWell(
              onTap: () {
                context.push('/word/${Uri.encodeComponent(word.wordKey)}');
              },
              borderRadius: BorderRadius.circular(MarshmallowRadii.item),
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(MarshmallowRadii.item),
                  border: Border.all(
                    color: theme.isGlass
                        ? theme.rimHighlightColor.withValues(alpha: 0.65)
                        : theme.borderSubtle.withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Row(
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                compactTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: theme.textPrimary,
                                ),
                              ),
                            ),
                            if (overflowHint != null) ...<Widget>[
                              const SizedBox(width: 6),
                              Text(
                                overflowHint,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: theme.textTertiary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: levelPalette.bg,
                          borderRadius:
                              BorderRadius.circular(MarshmallowRadii.pill),
                        ),
                        child: Text(
                          word.gsatLevel > 0 ? 'Lv.${word.gsatLevel}' : '附錄',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: levelPalette.text,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Consumer(
                        builder: (context, ref, _) {
                          final inAnyList = ref
                              .watch(wordListsProvider)
                              .any((l) => l.contains(word.wordKey));
                          return GestureDetector(
                            onTap: () => showAddToListSheet(
                              context,
                              wordKey: word.wordKey,
                              wordLabel: word.word,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: MarshmallowBookmarkIcon(
                                filled: inAnyList,
                                size: 18,
                                color: inAnyList
                                    ? theme.brandPrimary
                                    : theme.borderStrong.withValues(alpha: 0.7),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: () => ref
                            .read(vocabStoreProvider.notifier)
                            .toggleStar(word.wordKey),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: MarshmallowStarIcon(
                            filled: progress.isStarred,
                            size: 19,
                            color: progress.isStarred
                                ? theme.star.accent
                                : theme.borderStrong,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          word.zhMeaning.trimLeft().startsWith('[') ||
                                  word.pos.trim().isEmpty ||
                                  RegExp(r'^[a-z]+(\./[a-z]+)*\.\s')
                                      .hasMatch(word.zhMeaning.trimLeft())
                              ? word.zhMeaning
                              : '${word.pos}  ${word.zhMeaning}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => tts.speakWord(word),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            LucideIcons.volume2,
                            size: 16,
                            color: theme.textTertiary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _StatusDotBadge(status: progress.status),
                    ],
                  ),
                  if (word.morphemes.isEmpty)
                    ..._buildFallbackChips(context, theme, store, word),
                  if (word.morphemes.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: word.morphemes.map((chip) {
                        final palette = switch (chip.type) {
                          MorphemeType.prefix => theme.prefix,
                          MorphemeType.root => theme.root,
                          MorphemeType.suffix => theme.suffix,
                        };
                        final rawSurf =
                            chip.matchedSurface.replaceAll('-', '').trim();
                        final chipLabel = rawSurf.isNotEmpty
                            ? switch (chip.type) {
                                MorphemeType.prefix => '$rawSurf-',
                                MorphemeType.root => rawSurf,
                                MorphemeType.suffix => '-$rawSurf',
                              }
                            : chip.canonicalForm.split('/').first;
                        return SquishyTap(
                          pressedScale: 0.94,
                          onTap: () => context.push(
                            '/morpheme/${Uri.encodeComponent(chip.morphemeKey)}',
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: palette.bg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              chipLabel,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: palette.text,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    final listBottomPad = hasFloatingCta ? 168.0 : 116.0;
    if (headerSliver != null) {
      return CustomScrollView(
        slivers: <Widget>[
          headerSliver,
          SliverPadding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, listBottomPad),
            sliver: SliverList.separated(
              itemCount: words.length,
              addAutomaticKeepAlives: false,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: itemBuilder,
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(20, 4, 20, listBottomPad),
      addAutomaticKeepAlives: false,
      itemCount: words.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: itemBuilder,
    );
  }

  List<Widget> _buildFallbackChips(
    BuildContext context,
    MarshmallowTheme theme,
    VocabStoreState store,
    VocabWord word,
  ) {
    final chips = fallbackChipsForWord(store, word);
    if (chips.isEmpty) return const <Widget>[];
    return <Widget>[
      const SizedBox(height: 8),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: chips.map((chip) {
          final palette = switch (chip.role) {
            DecompRole.prefix => theme.prefix,
            DecompRole.suffix => theme.suffix,
            _ => theme.root,
          };
          final key = chip.morphemeKey;
          final body = Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: palette.bg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              chip.label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: palette.text,
              ),
            ),
          );
          if (key == null) return body;
          return SquishyTap(
            pressedScale: 0.94,
            onTap: () =>
                context.push('/morpheme/${Uri.encodeComponent(key)}'),
            child: body,
          );
        }).toList(growable: false),
      ),
    ];
  }

  Widget _buildMorphemeGrid(
    BuildContext context,
    MorphemeType type,
    VocabStoreState store,
    String normalizedQuery,
  ) {
    final theme = context.marshmallow;
    final palette = switch (type) {
      MorphemeType.prefix => theme.prefix,
      MorphemeType.root => theme.root,
      MorphemeType.suffix => theme.suffix,
    };

    final list = store.morphemes.where((m) {
      if (m.type != type) return false;
      if (normalizedQuery.isEmpty) return true;
      final text =
          '${m.canonicalForm} ${m.meaningZh} ${m.meaningEn ?? ''} ${m.variants.join(' ')}';
      return _normalizeForSearch(text).contains(normalizedQuery);
    }).toList();

    final activeKeys = list.map((m) => m.morphemeKey).toSet();
    final totalByKey = <String, int>{};
    final learnedByKey = <String, int>{};
    final seenInWord = <String>{};
    for (final w in store.words) {
      if (w.morphemes.isEmpty) continue;
      seenInWord.clear();
      final isLearned =
          store.progressFor(w.wordKey).status == WordLearningStatus.learned;
      for (final m in w.morphemes) {
        final key = m.morphemeKey;
        if (!activeKeys.contains(key) || !seenInWord.add(key)) continue;
        totalByKey[key] = (totalByKey[key] ?? 0) + 1;
        if (isLearned) {
          learnedByKey[key] = (learnedByKey[key] ?? 0) + 1;
        }
      }
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
      addAutomaticKeepAlives: false,
      itemCount: list.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.18,
      ),
      itemBuilder: (context, index) {
        final item = list[index];
        final totalCount = totalByKey[item.morphemeKey] ?? 0;
        final learnedCount = learnedByKey[item.morphemeKey] ?? 0;
        final ratio = totalCount == 0 ? 0.0 : learnedCount / totalCount;

        return RepaintBoundary(
          child: Material(
            color: theme.bgSurface,
            borderRadius: BorderRadius.circular(MarshmallowRadii.card),
            child: InkWell(
              onTap: () => context.push(
                '/morpheme/${Uri.encodeComponent(item.morphemeKey)}',
              ),
              borderRadius: BorderRadius.circular(MarshmallowRadii.card),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(MarshmallowRadii.card),
                  border: Border.all(color: theme.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: palette.bg,
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.morpheme),
                      ),
                      child: Text(
                        item.canonicalForm,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: palette.text,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item.meaningZh,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: theme.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          '已學 $learnedCount / $totalCount 字',
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.textTertiary,
                          ),
                        ),
                        Icon(
                          LucideIcons.chevronRight,
                          size: 14,
                          color: theme.textTertiary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: ratio,
                      minHeight: 5,
                      borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                      backgroundColor: theme.bgSurfaceSecondary,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(theme.known.accent),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAppendixGrid(BuildContext context, VocabStoreState store) {
    final theme = context.marshmallow;
    const categories = AppendixCategory.values;
    final countsByCategory = <AppendixCategory, int>{};
    for (final w in store.words) {
      final cat = w.appendixCategory;
      if (cat != null) {
        countsByCategory[cat] = (countsByCategory[cat] ?? 0) + 1;
      }
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
      addAutomaticKeepAlives: false,
      itemCount: categories.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.15,
      ),
      itemBuilder: (context, index) {
        final cat = categories[index];
        final catCount = countsByCategory[cat] ?? 0;
        final palette = theme.levelPalette((index % 6) + 1);

        return RepaintBoundary(
          child: Material(
            color: theme.isGlass ? Colors.transparent : theme.bgSurface,
            borderRadius: BorderRadius.circular(MarshmallowRadii.card),
            child: InkWell(
              onTap: () => setState(() => _selectedAppendix = cat),
              borderRadius: BorderRadius.circular(MarshmallowRadii.card),
              child: StudioGlassCard(
                padding: const EdgeInsets.all(16),
                fallbackColor: Colors.transparent,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: palette.bg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _appendixIcon(cat),
                        size: 19,
                        color: palette.text,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      cat.labelZh,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: theme.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '$catCount 詞',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: palette.text,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LevelFilterChip extends StatelessWidget {
  const _LevelFilterChip({
    required this.label,
    required this.selected,
    required this.bg,
    required this.textColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color bg;
  final Color textColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    return SquishyTap(
      pressedScale: 0.94,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9.5, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? bg : theme.bgSurfaceSecondary,
          borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? textColor : theme.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _StatusDotBadge extends StatelessWidget {
  const _StatusDotBadge({required this.status});

  final WordLearningStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final (Color dotColor, Color textColor) = switch (status) {
      WordLearningStatus.learned => (theme.known.accent, theme.known.text),
      WordLearningStatus.learning => (theme.star.accent, theme.star.text),
      WordLearningStatus.newWord => (theme.borderStrong, theme.textTertiary),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: dotColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          status.labelZh,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      ],
    );
  }
}
