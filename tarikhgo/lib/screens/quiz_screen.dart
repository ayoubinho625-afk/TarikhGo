import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/progress_service.dart';
import '../services/quiz_generator_service.dart';
import '../theme/app_theme.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.lesson,
    required this.progressService,
    this.allLessons = const [],
    this.quizGenerator,
  });

  final Lesson lesson;
  final ProgressService progressService;
  final List<Lesson> allLessons;
  final QuizGeneratorService? quizGenerator;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late final QuizGeneratorService _quizGenerator;
  late List<QuizQuestion> _questions;
  final Set<String> _seenQuestionTexts = <String>{};

  QuizSource _quizSource = QuizSource.lessonBank;
  bool _hasApiKey = false;
  bool _isGenerating = false;

  int _currentIndex = 0;
  int? _selectedOption;
  int _score = 0;
  bool _isFinished = false;
  bool _isSaving = false;
  QuizResult? _savedResult;
  bool _isLessonCompleted = false;

  @override
  void initState() {
    super.initState();
    _quizGenerator = widget.quizGenerator ?? QuizGeneratorService();
    _questions = List<QuizQuestion>.of(widget.lesson.quiz);
    _isLessonCompleted =
        widget.progressService.isLessonCompleted(widget.lesson.id);
    _loadApiKeyStatus();
  }

  Future<void> _loadApiKeyStatus() async {
    final hasKey = await _quizGenerator.hasApiKey();
    if (!mounted) return;
    setState(() {
      _hasApiKey = hasKey;
    });
  }

  QuizQuestion get _currentQuestion => _questions[_currentIndex];
  bool get _hasAnswered => _selectedOption != null;
  bool get _isLastQuestion => _currentIndex >= _questions.length - 1;

  void _selectOption(int index) {
    if (_hasAnswered || _isFinished || _isGenerating) return;

    final isCorrect = _currentQuestion.isCorrect(index);
    setState(() {
      _selectedOption = index;
      if (isCorrect) {
        _score++;
      }
    });
  }

  Future<void> _goNext() async {
    if (!_hasAnswered || _isGenerating) return;

    if (!_isLastQuestion) {
      setState(() {
        _currentIndex++;
        _selectedOption = null;
      });
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final result = await widget.progressService.recordQuizAttempt(
      lessonId: widget.lesson.id,
      score: _score,
      totalQuestions: _questions.length,
    );

    if (!mounted) return;
    setState(() {
      _savedResult = result;
      _isFinished = true;
      _isSaving = false;
    });
  }

  Future<void> _generateNewQuiz() async {
    if (_isGenerating) return;

    for (final q in _questions) {
      _seenQuestionTexts.add(q.question);
    }

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() {
      _isGenerating = true;
    });

    final generated = await _quizGenerator.generateQuiz(
      lesson: widget.lesson,
      allLessons: widget.allLessons,
      count: 5,
      previousQuestionTexts: _seenQuestionTexts,
      preferAi: true,
    );

    if (!mounted) return;

    if (generated.questions.isEmpty) {
      setState(() {
        _isGenerating = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر توليد أسئلة جديدة لهذا الدرس حاليا.'),
        ),
      );
      return;
    }

    setState(() {
      _questions = generated.questions;
      _quizSource = generated.source;
      _currentIndex = 0;
      _selectedOption = null;
      _score = 0;
      _isFinished = false;
      _savedResult = null;
      _isGenerating = false;
    });

    final message = generated.notice ??
        (generated.source == QuizSource.geminiAi
            ? 'تم توليد أسئلة جديدة بالذكاء الاصطناعي (Gemini AI)!'
            : 'تم توليد أسئلة جديدة من محتوى الدرس.');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _openAiSettingsSheet() async {
    final existingKey = await _quizGenerator.getApiKey();
    if (!mounted) return;

    final controller = TextEditingController(text: existingKey);
    var obscure = true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppPalette.of(context).surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            final sheetPalette = AppPalette.of(sheetContext);
            final themeController = ThemeScope.maybeOf(sheetContext);
            final isDark = themeController?.isDark ?? sheetPalette.isDark;
            final bottomInset = MediaQuery.of(sheetContext).viewInsets.bottom;

            return Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + bottomInset),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        color: sheetPalette.goldAccent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'إعدادات الاختبار والمظهر',
                          style: Theme.of(sheetContext).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        tooltip: 'إغلاق',
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Appearance switcher inside settings sheet
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: sheetPalette.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: sheetPalette.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _ModeChoiceButton(
                            label: 'الوضع الفاتح',
                            icon: Icons.light_mode_rounded,
                            selected: !isDark,
                            onTap: () {
                              themeController?.setMode(ThemeMode.light);
                              setSheetState(() {});
                            },
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _ModeChoiceButton(
                            label: 'الوضع الداكن',
                            icon: Icons.dark_mode_rounded,
                            selected: isDark,
                            onTap: () {
                              themeController?.setMode(ThemeMode.dark);
                              setSheetState(() {});
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'بدون مفتاح API، يولد التطبيق أسئلة متجددة ذكيا من الدرس دون إنترنت (المصطلحات، التواريخ، والاختبارات). وعند إضافة مفتاح Gemini API، يتم توليد أسئلة جديدة كليا عبر الإنترنت.',
                    style: Theme.of(sheetContext).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: controller,
                    obscureText: obscure,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      labelText: 'Gemini API Key (اختياري)',
                      hintText: 'AIza...',
                      prefixIcon: Icon(
                        Icons.key_rounded,
                        color: sheetPalette.goldAccent,
                      ),
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setSheetState(() => obscure = !obscure),
                        icon: Icon(
                          obscure
                              ? Icons.visibility_rounded
                              : Icons.visibility_off_rounded,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () async {
                      await _quizGenerator.saveApiKey(controller.text);
                      final hasKey = await _quizGenerator.hasApiKey();
                      if (!mounted || !sheetContext.mounted) return;
                      setState(() {
                        _hasApiKey = hasKey;
                      });
                      Navigator.of(sheetContext).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            hasKey
                                ? 'تم حفظ مفتاح Gemini AI محليا على جهازك.'
                                : 'تم حذف المفتاح — سيعمل التوليد الذكي محليا دون إنترنت.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.save_rounded),
                    label: const Text('حفظ الإعدادات'),
                  ),
                  if (existingKey.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () async {
                        await _quizGenerator.clearApiKey();
                        if (!mounted || !sheetContext.mounted) return;
                        setState(() {
                          _hasApiKey = false;
                        });
                        Navigator.of(sheetContext).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('تم مسح مفتاح Gemini API.'),
                          ),
                        );
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: sheetPalette.crimsonAccent,
                      ),
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('حذف المفتاح'),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );

    controller.dispose();
  }

  Future<void> _markLessonCompleted() async {
    await widget.progressService.setLessonCompleted(widget.lesson.id, true);
    if (!mounted) return;
    setState(() {
      _isLessonCompleted = true;
    });
  }

  void _restartQuiz() {
    setState(() {
      _currentIndex = 0;
      _selectedOption = null;
      _score = 0;
      _isFinished = false;
      _savedResult = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('اختبار • ${widget.lesson.level}'),
        actions: [
          IconButton(
            key: const Key('quiz_ai_settings_button'),
            tooltip: 'إعدادات Gemini AI والمظهر',
            onPressed: _isGenerating ? null : _openAiSettingsSheet,
            icon: Icon(
              _hasApiKey ? Icons.vpn_key_rounded : Icons.tune_rounded,
              color: _hasApiKey ? palette.goldAccent : palette.textSecondary,
            ),
          ),
          IconButton(
            key: const Key('quiz_generate_ai_button'),
            tooltip: 'توليد أسئلة جديدة',
            onPressed: _isGenerating ? null : _generateNewQuiz,
            icon: Icon(
              Icons.auto_awesome_rounded,
              color: palette.goldAccent,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: _isGenerating
            ? _buildGeneratingView(context)
            : _questions.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'لا توجد أسئلة متاحة لهذا الدرس حاليا.',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            onPressed: _generateNewQuiz,
                            icon: const Icon(Icons.auto_awesome_rounded),
                            label: const Text('توليد أسئلة من الدرس'),
                          ),
                        ],
                      ),
                    ),
                  )
                : _isFinished
                    ? _buildResultsView(context)
                    : _buildQuestionView(context),
      ),
    );
  }

  Widget _buildGeneratingView(BuildContext context) {
    final palette = AppPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 44,
                  height: 44,
                  child: CircularProgressIndicator(
                    strokeWidth: 3.2,
                    color: palette.goldAccent,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  _hasApiKey
                      ? 'جاري توليد أسئلة جديدة بـ Gemini AI...'
                      : 'جاري توليد أسئلة متجددة من الدرس...',
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  widget.lesson.title,
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSourceBadge(BuildContext context) {
    final palette = AppPalette.of(context);
    final (label, icon, color, bg) = switch (_quizSource) {
      QuizSource.geminiAi => (
          'أسئلة Gemini AI',
          Icons.auto_awesome_rounded,
          palette.crimsonAccent,
          palette.crimsonMuted,
        ),
      QuizSource.smartLocal => (
          'أسئلة ذكية متجددة (محلي)',
          Icons.autorenew_rounded,
          palette.goldAccent,
          palette.goldMuted,
        ),
      QuizSource.lessonBank => (
          'أسئلة الدرس الأساسية',
          Icons.menu_book_rounded,
          palette.textSecondary,
          palette.surface,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: _quizSource == QuizSource.lessonBank
              ? palette.border
              : color.withValues(alpha: 0.65),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionView(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = AppPalette.of(context);
    final question = _currentQuestion;
    final progressValue = (_currentIndex + 1) / _questions.length;
    final isCorrectSelection =
        _hasAnswered && question.isCorrect(_selectedOption!);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  _buildSourceBadge(context),
                  InkWell(
                    onTap: _generateNewQuiz,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            size: 14,
                            color: palette.goldAccent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'تغيير الأسئلة',
                            style: textTheme.labelSmall?.copyWith(
                              color: palette.goldAccent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    'السؤال ${_currentIndex + 1} من ${_questions.length}',
                    style: textTheme.titleSmall?.copyWith(
                      color: palette.goldAccent,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: palette.border),
                    ),
                    child: Text(
                      'النقاط: $_score',
                      style: textTheme.labelMedium?.copyWith(
                        color: palette.goldAccent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progressValue,
                  minHeight: 7,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            children: [
              Text(
                widget.lesson.title,
                style: textTheme.bodySmall?.copyWith(
                  color: palette.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    question.question,
                    style: textTheme.headlineMedium?.copyWith(
                      fontSize: 19,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < question.options.length; i++) ...[
                _OptionTile(
                  index: i,
                  text: question.options[i],
                  hasAnswered: _hasAnswered,
                  isSelected: _selectedOption == i,
                  isCorrectOption: question.correctIndex == i,
                  onTap: () => _selectOption(i),
                ),
                if (i < question.options.length - 1) const SizedBox(height: 10),
              ],
              if (_hasAnswered) ...[
                const SizedBox(height: 16),
                Card(
                  color: isCorrectSelection
                      ? palette.successMuted
                      : palette.crimsonMuted,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isCorrectSelection
                          ? palette.success
                          : AppColors.crimson,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              isCorrectSelection
                                  ? Icons.check_circle_rounded
                                  : Icons.cancel_rounded,
                              color: isCorrectSelection
                                  ? palette.success
                                  : palette.crimsonAccent,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              isCorrectSelection
                                  ? 'إجابة صحيحة!'
                                  : 'إجابة غير صحيحة',
                              style: textTheme.titleSmall?.copyWith(
                                color: isCorrectSelection
                                    ? palette.success
                                    : palette.crimsonAccent,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        if (question.explanation.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            question.explanation,
                            style: textTheme.bodyMedium?.copyWith(
                              color: palette.textPrimary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: BoxDecoration(
            color: palette.surface,
            border: Border(top: BorderSide(color: palette.border)),
          ),
          child: SafeArea(
            top: false,
            child: ElevatedButton(
              onPressed: _hasAnswered && !_isSaving ? _goNext : null,
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppColors.obsidian,
                      ),
                    )
                  : Text(
                      _isLastQuestion ? 'عرض النتيجة وحفظها' : 'السؤال التالي',
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultsView(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = AppPalette.of(context);
    final total = _questions.length;
    final percent = total <= 0 ? 0 : ((_score / total) * 100).round();
    final isPassed = percent >= 60;
    final accentColor = isPassed ? palette.goldAccent : palette.crimsonAccent;
    final accentMuted = isPassed ? palette.goldMuted : palette.crimsonMuted;

    final feedbackTitle = percent == 100
        ? 'أداء ممتاز!'
        : isPassed
            ? 'نتيجة جيدة، واصل!'
            : 'تحتاج إلى مراجعة إضافية';
    final feedbackBody = percent == 100
        ? 'لقد أجبت على جميع الأسئلة بشكل صحيح.'
        : isPassed
            ? 'استيعابك للدرس جيد، ويمكنك توليد أسئلة جديدة لاختبار نفسك أكثر.'
            : 'راجع ملخص الدرس والمصطلحات الأساسية ثم جرب أسئلة جديدة.';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
      children: [
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: accentColor.withValues(alpha: 0.7)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                _buildSourceBadge(context),
                const SizedBox(height: 16),
                Container(
                  width: 96,
                  height: 96,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accentMuted,
                    border: Border.all(color: accentColor, width: 3),
                  ),
                  child: Text(
                    '$percent%',
                    style: textTheme.headlineLarge?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  feedbackTitle,
                  style: textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  feedbackBody,
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: palette.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _ResultStat(
                        label: 'النتيجة',
                        value: '$_score / $total',
                        color: accentColor,
                      ),
                      Container(
                        width: 1,
                        height: 34,
                        color: palette.border,
                      ),
                      _ResultStat(
                        label: 'أفضل نتيجة',
                        value: _savedResult == null
                            ? '$_score / $total'
                            : '${_savedResult!.bestScore} / ${_savedResult!.totalQuestions}',
                        color: palette.goldAccent,
                      ),
                      Container(
                        width: 1,
                        height: 34,
                        color: palette.border,
                      ),
                      _ResultStat(
                        label: 'المحاولات',
                        value: '${_savedResult?.attempts ?? 1}',
                        color: palette.textPrimary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.save_rounded,
                      size: 16,
                      color: palette.success,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'تم حفظ النتيجة محليا على جهازك',
                        style: textTheme.bodySmall?.copyWith(
                          color: palette.success,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (!_isLessonCompleted && isPassed) ...[
          OutlinedButton.icon(
            onPressed: _markLessonCompleted,
            style: OutlinedButton.styleFrom(
              foregroundColor: palette.success,
              side: BorderSide(color: palette.success),
              minimumSize: const Size(double.infinity, 48),
            ),
            icon: const Icon(Icons.check_circle_outline_rounded),
            label: const Text('تحديد الدرس كمكتمل'),
          ),
          const SizedBox(height: 10),
        ],
        ElevatedButton.icon(
          key: const Key('quiz_generate_new_result_button'),
          onPressed: _generateNewQuiz,
          icon: const Icon(Icons.auto_awesome_rounded),
          label: const Text('توليد أسئلة جديدة بالذكاء الاصطناعي'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _restartQuiz,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 48),
          ),
          icon: const Icon(Icons.replay_rounded),
          label: const Text('إعادة نفس الاختبار'),
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
          label: const Text('العودة إلى الدرس'),
        ),
      ],
    );
  }
}

class _ModeChoiceButton extends StatelessWidget {
  const _ModeChoiceButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Material(
      color: selected ? AppColors.gold : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? AppColors.obsidian : palette.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.obsidian : palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.index,
    required this.text,
    required this.hasAnswered,
    required this.isSelected,
    required this.isCorrectOption,
    required this.onTap,
  });

  final int index;
  final String text;
  final bool hasAnswered;
  final bool isSelected;
  final bool isCorrectOption;
  final VoidCallback onTap;

  static const _letters = ['أ', 'ب', 'ج', 'د', 'هـ'];

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    Color borderColor = palette.border;
    Color backgroundColor = palette.surface;
    Color badgeColor = palette.surfaceElevated;
    Color badgeTextColor = palette.goldAccent;
    IconData? trailingIcon;
    Color? trailingColor;

    if (hasAnswered) {
      if (isCorrectOption) {
        borderColor = palette.success;
        backgroundColor = palette.successMuted;
        badgeColor = palette.success;
        badgeTextColor = Colors.white;
        trailingIcon = Icons.check_circle_rounded;
        trailingColor = palette.success;
      } else if (isSelected) {
        borderColor = AppColors.crimson;
        backgroundColor = palette.crimsonMuted;
        badgeColor = AppColors.crimson;
        badgeTextColor = Colors.white;
        trailingIcon = Icons.cancel_rounded;
        trailingColor = palette.crimsonAccent;
      }
    } else if (isSelected) {
      borderColor = AppColors.gold;
      backgroundColor = palette.goldMuted;
    }

    final letter = index < _letters.length ? _letters[index] : '${index + 1}';

    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: hasAnswered ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: borderColor,
              width: isCorrectOption && hasAnswered || isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  letter,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: badgeTextColor,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontSize: 15,
                        height: 1.45,
                      ),
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 8),
                Icon(trailingIcon, color: trailingColor, size: 22),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultStat extends StatelessWidget {
  const _ResultStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
