import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import 'quiz_screen.dart';

class LessonDetailScreen extends StatefulWidget {
  const LessonDetailScreen({
    super.key,
    required this.lesson,
    required this.progressService,
    this.allLessons = const [],
  });

  final Lesson lesson;
  final ProgressService progressService;
  final List<Lesson> allLessons;

  @override
  State<LessonDetailScreen> createState() => _LessonDetailScreenState();
}

class _LessonDetailScreenState extends State<LessonDetailScreen> {
  late bool _isCompleted;
  QuizResult? _quizResult;

  @override
  void initState() {
    super.initState();
    _syncProgress();
  }

  void _syncProgress() {
    _isCompleted = widget.progressService.isLessonCompleted(widget.lesson.id);
    _quizResult = widget.progressService.getQuizResult(widget.lesson.id);
  }

  Future<void> _toggleCompleted() async {
    final next = await widget.progressService.toggleLessonCompleted(
      widget.lesson.id,
    );
    if (!mounted) return;
    setState(() {
      _isCompleted = next;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            next
                ? 'تم تحديد الدرس كمكتمل بنجاح'
                : 'تمت إزالة علامة الإكمال عن الدرس',
          ),
        ),
      );
  }

  Future<void> _startQuiz() async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuizScreen(
          lesson: widget.lesson,
          allLessons: widget.allLessons,
          progressService: widget.progressService,
        ),
      ),
    );
    if (!mounted) return;
    setState(_syncProgress);
  }

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final textTheme = Theme.of(context).textTheme;
    final accentColor = lesson.is1Bac ? AppColors.goldDark : AppColors.crimsonDark;
    final accentMuted =
        lesson.is1Bac ? AppColors.goldMuted : AppColors.crimsonMuted;

    return Scaffold(
      appBar: AppBar(
        title: Text('درس ${lesson.order} • ${lesson.level}'),
        actions: [
          IconButton(
            tooltip: _isCompleted ? 'إلغاء الإكمال' : 'تحديد كمكتمل',
            onPressed: _toggleCompleted,
            icon: Icon(
              _isCompleted
                  ? Icons.check_circle_rounded
                  : Icons.check_circle_outline_rounded,
              color: _isCompleted ? AppColors.success : AppColors.goldDark,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (lesson.coverImage.isNotEmpty) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              width: 84,
                              height: 112,
                              child: Hero(
                                tag: 'book-${lesson.id}',
                                child: Image.asset(
                                  lesson.coverImage,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    color: AppColors.background,
                                    child: Icon(
                                      Icons.menu_book_rounded,
                                      size: 36,
                                      color: accentColor,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: accentMuted,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: accentColor.withValues(alpha: 0.7),
                                      ),
                                    ),
                                    child: Text(
                                      '${lesson.level} • ${lesson.examType}',
                                      style: textTheme.labelMedium?.copyWith(
                                        color: accentColor,
                                      ),
                                    ),
                                  ),
                                  if (_isCompleted)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.successMuted,
                                        borderRadius: BorderRadius.circular(8),
                                        border:
                                            Border.all(color: AppColors.success),
                                      ),
                                      child: Text(
                                        'مكتمل',
                                        style: textTheme.labelSmall?.copyWith(
                                          color: AppColors.success,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                lesson.title,
                                style: textTheme.titleLarge?.copyWith(
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'الدورة ${lesson.semester} • ${lesson.durationMinutes} دقيقة',
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${lesson.unit}${lesson.period.isNotEmpty ? ' • ${lesson.period}' : ''}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.goldDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (lesson.overview.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        lesson.overview,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textPrimary.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (_quizResult != null && _quizResult!.attempts > 0) ...[
              const SizedBox(height: 14),
              Card(
                color: _quizResult!.isPassed
                    ? AppColors.goldMuted
                    : AppColors.crimsonMuted,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: _quizResult!.isPassed
                        ? AppColors.gold.withValues(alpha: 0.7)
                        : AppColors.crimson.withValues(alpha: 0.7),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(
                        Icons.emoji_events_rounded,
                        color: _quizResult!.isPassed
                            ? AppColors.goldDark
                            : AppColors.crimsonDark,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'أفضل نتيجة في الاختبار: ${_quizResult!.bestScore}/${_quizResult!.totalQuestions} (${_quizResult!.bestPercent}%)',
                              style: textTheme.titleSmall?.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'عدد المحاولات: ${_quizResult!.attempts} • آخر نتيجة: ${_quizResult!.lastScore}/${_quizResult!.totalQuestions}',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            const _SectionHeader(
              icon: Icons.auto_stories_rounded,
              title: 'ملخص الدرس',
              color: AppColors.goldDark,
            ),
            const SizedBox(height: 10),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: AppColors.gold.withValues(alpha: 0.5)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Text(
                  lesson.summary,
                  style: textTheme.bodyLarge,
                ),
              ),
            ),
            if (lesson.sections.isNotEmpty) ...[
              const SizedBox(height: 20),
              const _SectionHeader(
                icon: Icons.subject_rounded,
                title: 'محاور الدرس',
                color: AppColors.goldDark,
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < lesson.sections.length; i++) ...[
                _LessonSectionCard(
                  index: i + 1,
                  section: lesson.sections[i],
                ),
                if (i < lesson.sections.length - 1) const SizedBox(height: 10),
              ],
            ],
            if (lesson.timeline.isNotEmpty) ...[
              const SizedBox(height: 20),
              const _SectionHeader(
                icon: Icons.timeline_rounded,
                title: 'أهم المحطات التاريخية',
                color: AppColors.crimsonDark,
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      for (var i = 0; i < lesson.timeline.length; i++) ...[
                        _TimelineRow(event: lesson.timeline[i]),
                        if (i < lesson.timeline.length - 1)
                          const Divider(height: 20),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            _SectionHeader(
              icon: Icons.menu_book_rounded,
              title: 'المصطلحات والمفاهيم الأساسية (${lesson.keyTerms.length})',
              color: AppColors.goldDark,
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < lesson.keyTerms.length; i++) ...[
              _KeyTermCard(term: lesson.keyTerms[i]),
              if (i < lesson.keyTerms.length - 1) const SizedBox(height: 10),
            ],
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _toggleCompleted,
                  style: OutlinedButton.styleFrom(
                    foregroundColor:
                        _isCompleted ? AppColors.success : AppColors.goldDark,
                    side: BorderSide(
                      color: _isCompleted ? AppColors.success : AppColors.gold,
                      width: 1.3,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                  ),
                  icon: Icon(
                    _isCompleted
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 19,
                  ),
                  label: Text(
                    _isCompleted ? 'مكتمل' : 'تحديد كمكتمل',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: lesson.quiz.isEmpty ? null : _startQuiz,
                  icon: const Icon(Icons.quiz_rounded, size: 20),
                  label: Text(
                    lesson.quiz.isEmpty
                        ? 'لا يوجد اختبار'
                        : 'ابدأ الاختبار (${lesson.quiz.length})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.color,
  });

  final IconData icon;
  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
      ],
    );
  }
}

class _LessonSectionCard extends StatelessWidget {
  const _LessonSectionCard({
    required this.index,
    required this.section,
  });

  final int index;
  final LessonSection section;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$index. ${section.title}',
              style: textTheme.titleMedium?.copyWith(
                color: AppColors.goldDark,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            for (final point in section.points) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Icon(
                      Icons.circle,
                      size: 6,
                      color: AppColors.goldDark,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      point,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textPrimary.withValues(alpha: 0.92),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.event});

  final TimelineEvent event;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          constraints: const BoxConstraints(minWidth: 82),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.crimsonMuted,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AppColors.crimson.withValues(alpha: 0.65),
            ),
          ),
          child: Text(
            event.date,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.crimsonDark,
                ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              event.event,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                  ),
            ),
          ),
        ),
      ],
    );
  }
}

class _KeyTermCard extends StatelessWidget {
  const _KeyTermCard({required this.term});

  final KeyTerm term;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              term.term,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.goldDark,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              term.definition,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary.withValues(alpha: 0.9),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
