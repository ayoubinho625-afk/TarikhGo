import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/lessons_repository.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import 'lesson_detail_screen.dart';
import 'welcome_screen.dart';

enum _LessonFilter { all, completed, pending }

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.repository,
    this.progressService,
  });

  final LessonsRepository? repository;
  final ProgressService? progressService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final LessonsRepository _repository;
  late final TextEditingController _searchController;

  ProgressService? _progressService;
  LessonsCatalog? _catalog;
  Object? _error;
  bool _isLoading = true;

  String _selectedLevel = '1BAC';
  String _searchQuery = '';
  _LessonFilter _statusFilter = _LessonFilter.all;
  int? _semesterFilter;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? LessonsRepository();
    _progressService = widget.progressService;
    _searchController = TextEditingController();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final progress = _progressService ?? await ProgressService.create();
      final catalog = await _repository.loadCatalog(forceRefresh: forceRefresh);
      if (!mounted) return;
      setState(() {
        _progressService = progress;
        _catalog = catalog;
        _selectedLevel = progress.getSelectedLevel();
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _isLoading = false;
      });
    }
  }

  void _refreshProgress() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _selectLevel(String level) async {
    if (_selectedLevel == level) return;
    setState(() {
      _selectedLevel = level;
      _semesterFilter = null;
    });
    await _progressService?.setSelectedLevel(level);
  }

  Future<void> _openLesson(Lesson lesson) async {
    final progress = _progressService;
    if (progress == null) return;
    final allLessons = _catalog?.lessons ?? const <Lesson>[];

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LessonDetailScreen(
          lesson: lesson,
          allLessons: allLessons,
          progressService: progress,
        ),
      ),
    );
    _refreshProgress();
  }

  List<Lesson> _filteredLessons(List<Lesson> levelLessons) {
    final progress = _progressService;
    final completedIds = progress?.getCompletedLessonIds() ?? const <String>{};
    final query = _searchQuery.trim().toLowerCase();

    return levelLessons.where((lesson) {
      if (_semesterFilter != null && lesson.semester != _semesterFilter) {
        return false;
      }

      final isCompleted = completedIds.contains(lesson.id);
      if (_statusFilter == _LessonFilter.completed && !isCompleted) {
        return false;
      }
      if (_statusFilter == _LessonFilter.pending && isCompleted) {
        return false;
      }

      if (query.isEmpty) return true;

      if (lesson.title.toLowerCase().contains(query)) return true;
      if (lesson.unit.toLowerCase().contains(query)) return true;
      if (lesson.period.toLowerCase().contains(query)) return true;
      if (lesson.summary.toLowerCase().contains(query)) return true;
      if (lesson.overview.toLowerCase().contains(query)) return true;
      for (final term in lesson.keyTerms) {
        if (term.term.toLowerCase().contains(query) ||
            term.definition.toLowerCase().contains(query)) {
          return true;
        }
      }
      return false;
    }).toList(growable: false);
  }

  TrackInfo? _currentTrack(LessonsCatalog catalog) {
    for (final track in catalog.tracks) {
      if (track.id == _selectedLevel) return track;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = AppPalette.of(context);
    final themeController = ThemeScope.maybeOf(context);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        leading: IconButton(
          key: const Key('home_back_button'),
          tooltip: 'العودة',
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => WelcomeScreen(
                    repository: _repository,
                    progressService: _progressService,
                  ),
                ),
              );
            }
          },
          icon: Icon(
            Icons.arrow_back_rounded,
            color: palette.textPrimary,
          ),
        ),
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.obsidian,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: 0.75),
                  width: 1.2,
                ),
              ),
              child: Image.asset(
                'assets/images/app_logo.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.history_edu_rounded,
                  color: AppColors.gold,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'تاريخ غو',
                    style: textTheme.titleLarge?.copyWith(height: 1.15),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'الإعداد للبكالوريا',
                    style: textTheme.bodySmall?.copyWith(
                      color: palette.goldAccent,
                      height: 1.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: _ThemeTogglePill(
              isDark: palette.isDark,
              onTap: () => themeController?.toggle(),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final palette = AppPalette.of(context);

    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null || _catalog == null || _progressService == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    color: palette.crimsonAccent,
                    size: 44,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'تعذر تحميل الدروس المحلية',
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'يرجى إعادة المحاولة لتحميل محتوى ملف الدروس.',
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => _loadData(forceRefresh: true),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final catalog = _catalog!;
    final progress = _progressService!;
    final levelLessons = catalog.lessonsForLevel(_selectedLevel);
    final filteredLessons = _filteredLessons(levelLessons);
    final track = _currentTrack(catalog);

    final completedCount = progress.countCompletedForLessons(
      levelLessons.map((lesson) => lesson.id),
    );
    final totalCount = levelLessons.length;
    final avgScore = progress.averageBestPercentForLessons(
      levelLessons.map((lesson) => lesson.id),
    );
    final attemptedCount = levelLessons
        .where(
          (lesson) => (progress.getQuizResult(lesson.id)?.attempts ?? 0) > 0,
        )
        .length;

    final accentColor = _selectedLevel == '1BAC'
        ? palette.goldAccent
        : palette.crimsonAccent;
    final accentMuted =
        _selectedLevel == '1BAC' ? palette.goldMuted : palette.crimsonMuted;

    return RefreshIndicator(
      color: AppColors.gold,
      backgroundColor: palette.surface,
      onRefresh: () => _loadData(forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          _LevelSwitcher(
            selectedLevel: _selectedLevel,
            onSelect: _selectLevel,
          ),
          const SizedBox(height: 16),
          _ProgressSummaryCard(
            level: _selectedLevel,
            examType: track?.examType ??
                (_selectedLevel == '1BAC' ? 'الجهوي' : 'الوطني'),
            description: track?.description ?? '',
            completedCount: completedCount,
            totalCount: totalCount,
            attemptedCount: attemptedCount,
            averageBestPercent: avgScore,
            accentColor: accentColor,
            accentMuted: accentMuted,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _searchController,
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'ابحث في الدروس، المصطلحات أو الفترات...',
              prefixIcon:
                  Icon(Icons.search_rounded, color: palette.goldAccent),
              suffixIcon: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'مسح البحث',
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                        });
                      },
                      icon: Icon(
                        Icons.close_rounded,
                        color: palette.textSecondary,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChipItem(
                  label: 'الكل',
                  selected: _statusFilter == _LessonFilter.all,
                  onTap: () =>
                      setState(() => _statusFilter = _LessonFilter.all),
                ),
                const SizedBox(width: 8),
                _FilterChipItem(
                  label: 'مكتمل',
                  selected: _statusFilter == _LessonFilter.completed,
                  onTap: () =>
                      setState(() => _statusFilter = _LessonFilter.completed),
                ),
                const SizedBox(width: 8),
                _FilterChipItem(
                  label: 'غير مكتمل',
                  selected: _statusFilter == _LessonFilter.pending,
                  onTap: () =>
                      setState(() => _statusFilter = _LessonFilter.pending),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 1,
                  height: 24,
                  color: palette.border,
                ),
                const SizedBox(width: 12),
                _FilterChipItem(
                  label: 'الدورة 1',
                  selected: _semesterFilter == 1,
                  onTap: () => setState(
                    () => _semesterFilter = _semesterFilter == 1 ? null : 1,
                  ),
                ),
                const SizedBox(width: 8),
                _FilterChipItem(
                  label: 'الدورة 2',
                  selected: _semesterFilter == 2,
                  onTap: () => setState(
                    () => _semesterFilter = _semesterFilter == 2 ? null : 2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Text(
                'قائمة الدروس',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Spacer(),
              Text(
                '${filteredLessons.length} من $totalCount',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (filteredLessons.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    Icon(
                      Icons.search_off_rounded,
                      color: palette.textMuted,
                      size: 40,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'لا توجد دروس مطابقة للبحث أو التصفية',
                      style: Theme.of(context).textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                          _statusFilter = _LessonFilter.all;
                          _semesterFilter = null;
                        });
                      },
                      child: const Text('إعادة ضبط الفلاتر'),
                    ),
                  ],
                ),
              ),
            )
          else
            for (var i = 0; i < filteredLessons.length; i += 2) ...[
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _BookLessonCard(
                        lesson: filteredLessons[i],
                        isCompleted:
                            progress.isLessonCompleted(filteredLessons[i].id),
                        quizResult:
                            progress.getQuizResult(filteredLessons[i].id),
                        onTap: () => _openLesson(filteredLessons[i]),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: i + 1 < filteredLessons.length
                          ? _BookLessonCard(
                              lesson: filteredLessons[i + 1],
                              isCompleted: progress.isLessonCompleted(
                                filteredLessons[i + 1].id,
                              ),
                              quizResult: progress.getQuizResult(
                                filteredLessons[i + 1].id,
                              ),
                              onTap: () => _openLesson(filteredLessons[i + 1]),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
              if (i + 2 < filteredLessons.length) const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _ThemeTogglePill extends StatelessWidget {
  const _ThemeTogglePill({
    required this.isDark,
    required this.onTap,
  });

  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Material(
      color: palette.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        key: const Key('theme_toggle_button'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark
                  ? AppColors.gold.withValues(alpha: 0.65)
                  : palette.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                size: 16,
                color: palette.goldAccent,
              ),
              const SizedBox(width: 5),
              Text(
                isDark ? 'فاتح' : 'داكن',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LevelSwitcher extends StatelessWidget {
  const _LevelSwitcher({
    required this.selectedLevel,
    required this.onSelect,
  });

  final String selectedLevel;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _LevelTab(
              label: '1BAC • الجهوي',
              subtitle: 'الأولى بكالوريا',
              isSelected: selectedLevel == '1BAC',
              activeColor: palette.goldAccent,
              activeBackground: palette.goldMuted,
              onTap: () => onSelect('1BAC'),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _LevelTab(
              label: '2BAC • الوطني',
              subtitle: 'الثانية بكالوريا',
              isSelected: selectedLevel == '2BAC',
              activeColor: palette.crimsonAccent,
              activeBackground: palette.crimsonMuted,
              onTap: () => onSelect('2BAC'),
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelTab extends StatelessWidget {
  const _LevelTab({
    required this.label,
    required this.subtitle,
    required this.isSelected,
    required this.activeColor,
    required this.activeBackground,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final bool isSelected;
  final Color activeColor;
  final Color activeBackground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Material(
      color: isSelected ? activeBackground : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? activeColor : Colors.transparent,
              width: 1.2,
            ),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: isSelected ? activeColor : palette.textPrimary,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: isSelected
                          ? palette.textPrimary.withValues(alpha: 0.9)
                          : palette.textMuted,
                      height: 1.2,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressSummaryCard extends StatelessWidget {
  const _ProgressSummaryCard({
    required this.level,
    required this.examType,
    required this.description,
    required this.completedCount,
    required this.totalCount,
    required this.attemptedCount,
    required this.averageBestPercent,
    required this.accentColor,
    required this.accentMuted,
  });

  final String level;
  final String examType;
  final String description;
  final int completedCount;
  final int totalCount;
  final int attemptedCount;
  final int? averageBestPercent;
  final Color accentColor;
  final Color accentMuted;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = AppPalette.of(context);
    final ratio = totalCount <= 0 ? 0.0 : completedCount / totalCount;
    final percent = (ratio * 100).round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: accentMuted,
                    borderRadius: BorderRadius.circular(8),
                    border:
                        Border.all(color: accentColor.withValues(alpha: 0.7)),
                  ),
                  child: Text(
                    '$level • $examType',
                    style: textTheme.labelMedium?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '$percent%',
                  style: textTheme.headlineMedium?.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                description,
                style: textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                color: accentColor,
                backgroundColor: palette.surfaceElevated,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _SummaryStat(
                    icon: Icons.check_circle_outline_rounded,
                    label: 'الدروس المكتملة',
                    value: '$completedCount / $totalCount',
                    color: palette.goldAccent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SummaryStat(
                    icon: Icons.quiz_outlined,
                    label: 'الاختبارات المنجزة',
                    value: '$attemptedCount / $totalCount',
                    color: palette.crimsonAccent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SummaryStat(
                    icon: Icons.emoji_events_outlined,
                    label: 'متوسط الأداء',
                    value: averageBestPercent == null
                        ? '—'
                        : '$averageBestPercent%',
                    color: palette.goldAccent,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: palette.textMuted,
                  fontSize: 10.5,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: palette.goldMuted,
      backgroundColor: palette.surface,
      side: BorderSide(
        color: selected ? AppColors.gold : palette.border,
      ),
      labelStyle: TextStyle(
        fontFamily: AppTheme.fontFamily,
        color: selected ? palette.goldAccent : palette.textSecondary,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        fontSize: 13,
      ),
    );
  }
}

class _BookLessonCard extends StatelessWidget {
  const _BookLessonCard({
    required this.lesson,
    required this.isCompleted,
    required this.quizResult,
    required this.onTap,
  });

  final Lesson lesson;
  final bool isCompleted;
  final QuizResult? quizResult;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = AppPalette.of(context);
    final accentColor =
        lesson.is1Bac ? palette.goldAccent : palette.crimsonAccent;
    final hasQuizAttempt = quizResult != null && quizResult!.attempts > 0;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 3 / 4,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: AppColors.background,
                    child: Hero(
                      tag: 'book-${lesson.id}',
                      child: lesson.coverImage.isNotEmpty
                          ? Image.asset(
                              lesson.coverImage,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.menu_book_rounded,
                                size: 48,
                                color: accentColor,
                              ),
                            )
                          : Icon(
                              Icons.menu_book_rounded,
                              size: 48,
                              color: accentColor,
                            ),
                    ),
                  ),
                  PositionedDirectional(
                    top: 8,
                    start: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surface.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isCompleted
                              ? palette.success
                              : accentColor.withValues(alpha: 0.6),
                        ),
                      ),
                      child: isCompleted
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 13,
                                  color: palette.success,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'مكتمل',
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: palette.success,
                                  ),
                                ),
                              ],
                            )
                          : Text(
                              'درس ${lesson.order}',
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: accentColor,
                              ),
                            ),
                    ),
                  ),
                  if (hasQuizAttempt)
                    PositionedDirectional(
                      top: 8,
                      end: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: quizResult!.isPassed
                              ? AppColors.gold
                              : AppColors.crimson,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${quizResult!.bestScore}/${quizResult!.totalQuestions}',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: quizResult!.isPassed
                                ? AppColors.obsidian
                                : Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الدورة ${lesson.semester} • ${lesson.period}',
                      style: textTheme.bodySmall?.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      lesson.title,
                      style: textTheme.titleSmall?.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                        fontSize: 13.5,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _MiniBadge(
                          icon: Icons.schedule_rounded,
                          label: '${lesson.durationMinutes} د',
                        ),
                        _MiniBadge(
                          icon: Icons.quiz_outlined,
                          label: '${lesson.quiz.length} أسئلة',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: palette.textSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: palette.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                ),
          ),
        ],
      ),
    );
  }
}
