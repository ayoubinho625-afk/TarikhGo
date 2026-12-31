import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tarikhgo/main.dart';
import 'package:tarikhgo/models/models.dart';
import 'package:tarikhgo/services/lessons_repository.dart';
import 'package:tarikhgo/services/progress_service.dart';
import 'package:tarikhgo/services/quiz_generator_service.dart';
import 'package:tarikhgo/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Models & LessonsRepository', () {
    test('parses assets/lessons.json into typed models and caches it', () async {
      final repository = LessonsRepository();
      final catalog = await repository.loadCatalog();

      expect(repository.isLoaded, isTrue);
      expect(catalog.tracks.length, 2);
      expect(catalog.lessons.length, 8);

      final bac1 = catalog.lessonsForLevel('1BAC');
      final bac2 = catalog.lessonsForLevel('2BAC');
      expect(bac1.length, 4);
      expect(bac2.length, 4);

      final firstLesson = bac1.first;
      expect(firstLesson.id, '1bac-h1');
      expect(firstLesson.examType, 'الجهوي');
      expect(firstLesson.coverImage, 'assets/books/1bac-h1.jpg');
      expect(firstLesson.keyTerms, isNotEmpty);
      expect(firstLesson.quiz, isNotEmpty);
      expect(firstLesson.quiz.first.options.length, 4);

      final cachedById = await repository.getLessonById('2bac-h4');
      expect(cachedById, isNotNull);
      expect(cachedById!.examType, 'الوطني');

      final secondCall = await repository.loadCatalog();
      expect(identical(catalog, secondCall), isTrue);
    });

    test('Lesson, KeyTerm, and QuizQuestion round-trip toJson/fromJson', () {
      const term = KeyTerm(term: 'الظهير البربري', definition: 'مرسوم 1930.');
      final decodedTerm = KeyTerm.fromJson(term.toJson());
      expect(decodedTerm.term, term.term);
      expect(decodedTerm.definition, term.definition);

      const question = QuizQuestion(
        id: 'q1',
        question: 'سؤال تجريبي؟',
        options: ['أ', 'ب', 'ج', 'د'],
        correctIndex: 2,
        explanation: 'شرح تجريبي.',
      );
      final decodedQuestion = QuizQuestion.fromJson(question.toJson());
      expect(decodedQuestion.id, 'q1');
      expect(decodedQuestion.isCorrect(2), isTrue);
      expect(decodedQuestion.isCorrect(1), isFalse);
    });
  });

  group('ProgressService', () {
    test('persists completed lessons, quiz scores, and selected level', () async {
      SharedPreferences.setMockInitialValues({});
      final service = await ProgressService.create();

      expect(service.getSelectedLevel(), '1BAC');
      await service.setSelectedLevel('2BAC');
      expect(service.getSelectedLevel(), '2BAC');

      expect(service.isLessonCompleted('1bac-h1'), isFalse);
      final toggled = await service.toggleLessonCompleted('1bac-h1');
      expect(toggled, isTrue);
      expect(service.isLessonCompleted('1bac-h1'), isTrue);

      final firstAttempt = await service.recordQuizAttempt(
        lessonId: '1bac-h1',
        score: 2,
        totalQuestions: 3,
      );
      expect(firstAttempt.attempts, 1);
      expect(firstAttempt.bestScore, 2);
      expect(firstAttempt.bestPercent, 67);
      expect(firstAttempt.isPassed, isTrue);

      // A lower subsequent attempt keeps the bestScore while updating lastScore & attempts.
      final secondAttempt = await service.recordQuizAttempt(
        lessonId: '1bac-h1',
        score: 1,
        totalQuestions: 3,
      );
      expect(secondAttempt.attempts, 2);
      expect(secondAttempt.bestScore, 2);
      expect(secondAttempt.lastScore, 1);

      // Re-reading from a new ProgressService instance verifies persistence.
      final reloaded = await ProgressService.create();
      expect(reloaded.isLessonCompleted('1bac-h1'), isTrue);
      expect(reloaded.getSelectedLevel(), '2BAC');
      final persistedResult = reloaded.getQuizResult('1bac-h1');
      expect(persistedResult, isNotNull);
      expect(persistedResult!.bestScore, 2);
      expect(persistedResult.lastScore, 1);
      expect(persistedResult.attempts, 2);
    });
  });

  group('QuizGeneratorService', () {
    test('generates varied local dynamic questions avoiding previous ones',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = LessonsRepository();
      final catalog = await repository.loadCatalog();
      final lesson = catalog.lessonsForLevel('1BAC').first;

      final generator = QuizGeneratorService(prefs: prefs);
      final baseQuestionTexts = lesson.quiz.map((q) => q.question).toSet();

      final result = await generator.generateQuiz(
        lesson: lesson,
        allLessons: catalog.lessons,
        count: 5,
        previousQuestionTexts: baseQuestionTexts,
        random: math.Random(42),
      );

      expect(result.source, QuizSource.smartLocal);
      expect(result.questions.length, 5);

      for (final q in result.questions) {
        expect(q.options.length, 4);
        expect(q.options.toSet().length, 4);
        expect(q.correctIndex, inInclusiveRange(0, 3));
      }

      final freshCount = result.questions
          .where((q) => !baseQuestionTexts.contains(q.question))
          .length;
      expect(freshCount, greaterThan(0));
    });

    test('uses mocked Gemini AI response when API key is configured', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = LessonsRepository();
      final lesson = (await repository.loadCatalog()).lessons.first;

      final generator = QuizGeneratorService(
        prefs: prefs,
        postHandler: (uri, headers, body) async {
          expect(uri.host, 'generativelanguage.googleapis.com');
          expect(body, contains(lesson.title));
          return jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text': jsonEncode({
                        'questions': [
                          {
                            'id': 'ai-1',
                            'question': 'سؤال مولد بالذكاء الاصطناعي؟',
                            'options': ['خيار أ', 'خيار ب', 'خيار ج', 'خيار د'],
                            'correctIndex': 1,
                            'explanation': 'شرح مولد بالذكاء الاصطناعي.',
                          },
                        ],
                      }),
                    },
                  ],
                },
              },
            ],
          });
        },
      );

      await generator.saveApiKey('test-gemini-key');
      final result = await generator.generateQuiz(
        lesson: lesson,
        count: 1,
      );

      expect(result.source, QuizSource.geminiAi);
      expect(result.questions.length, 1);
      expect(result.questions.first.question, 'سؤال مولد بالذكاء الاصطناعي؟');
      expect(result.questions.first.correctIndex, 1);
    });

    test('falls back to smart local quiz when Gemini AI request fails',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = LessonsRepository();
      final catalog = await repository.loadCatalog();
      final lesson = catalog.lessons.first;

      final generator = QuizGeneratorService(
        prefs: prefs,
        postHandler: (_, _, _) async => throw Exception('offline'),
      );

      await generator.saveApiKey('test-gemini-key');
      final result = await generator.generateQuiz(
        lesson: lesson,
        allLessons: catalog.lessons,
        count: 4,
        random: math.Random(7),
      );

      expect(result.source, QuizSource.smartLocal);
      expect(result.notice, isNotNull);
      expect(result.questions.length, 4);
    });
  });

  group('TarikhGo UI flow', () {
    late String rawLessonsJson;

    setUpAll(() async {
      rawLessonsJson = await rootBundle.loadString('assets/lessons.json');
    });

    Future<(LessonsRepository, ProgressService)> createDeps() async {
      SharedPreferences.setMockInitialValues({});
      final progress = await ProgressService.create();
      final repository = LessonsRepository(
        assetBundle: _InMemoryAssetBundle(rawLessonsJson),
      );
      return (repository, progress);
    }

    void usePhoneViewport(WidgetTester tester) {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.reset);
    }

    Future<void> enterAppFromWelcome(WidgetTester tester) async {
      expect(find.text('تاريخ غو'), findsOneWidget);
      expect(find.byKey(const Key('welcome_arrow_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('welcome_arrow_button')));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'WelcomeScreen shows TarikhGo branding and arrow opens HomeScreen',
      (WidgetTester tester) async {
        usePhoneViewport(tester);
        final (repository, progress) = await createDeps();

        await tester.pumpWidget(
          TarikhGoApp(
            repository: repository,
            progressService: progress,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(Image), findsOneWidget);
        expect(find.text('تاريخ غو'), findsOneWidget);
        expect(find.text('ابدأ الآن'), findsOneWidget);
        expect(find.byKey(const Key('welcome_arrow_button')), findsOneWidget);

        await tester.tap(find.byKey(const Key('welcome_arrow_button')));
        await tester.pumpAndSettle();

        expect(find.text('قائمة الدروس'), findsOneWidget);
        expect(find.byKey(const Key('home_back_button')), findsOneWidget);

        // Tap back icon on HomeScreen to return to WelcomeScreen.
        await tester.tap(find.byKey(const Key('home_back_button')));
        await tester.pumpAndSettle();

        expect(find.text('ابدأ الآن'), findsOneWidget);
        expect(find.byKey(const Key('welcome_arrow_button')), findsOneWidget);
      },
    );

    testWidgets('HomeScreen renders RTL theme, switches levels, and filters', (
      WidgetTester tester,
    ) async {
      usePhoneViewport(tester);
      final (repository, progress) = await createDeps();

      await tester.pumpWidget(
        TarikhGoApp(
          repository: repository,
          progressService: progress,
        ),
      );
      await tester.pumpAndSettle();
      await enterAppFromWelcome(tester);

      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.theme?.brightness, Brightness.light);
      expect(materialApp.darkTheme?.brightness, Brightness.dark);
      expect(materialApp.themeMode, ThemeMode.light);
      expect(materialApp.theme?.textTheme.bodyLarge?.fontFamily, AppTheme.fontFamily);
      expect(materialApp.theme?.scaffoldBackgroundColor, AppColors.background);
      expect(materialApp.theme?.colorScheme.primary, AppColors.gold);
      expect(materialApp.theme?.colorScheme.secondary, AppColors.crimson);
      expect(materialApp.theme?.colorScheme.surface, AppColors.surface);

      // Toggle Dark Mode and verify persistence + instant UI theme update.
      expect(find.byKey(const Key('theme_toggle_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('theme_toggle_button')));
      await tester.pumpAndSettle();
      final darkApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(darkApp.themeMode, ThemeMode.dark);
      expect(progress.isDarkMode(), isTrue);
      expect(find.text('فاتح'), findsOneWidget);

      // Toggle back to White Mode.
      await tester.tap(find.byKey(const Key('theme_toggle_button')));
      await tester.pumpAndSettle();
      final lightAgain = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(lightAgain.themeMode, ThemeMode.light);
      expect(progress.isDarkMode(), isFalse);
      expect(find.text('داكن'), findsOneWidget);

      expect(
        Directionality.of(tester.element(find.text('تاريخ غو'))),
        TextDirection.rtl,
      );

      // Default 1BAC lessons visible.
      expect(find.text('1BAC • الجهوي'), findsWidgets);
      expect(
        find.text(
          'التحولات الاقتصادية والمالية والاجتماعية والفكرية في العالم في القرن 19م',
        ),
        findsOneWidget,
      );

      // Switch to 2BAC.
      await tester.tap(find.text('2BAC • الوطني'));
      await tester.pumpAndSettle();
      expect(progress.getSelectedLevel(), '2BAC');
      expect(find.text('العالم غداة الحرب العالمية الأولى'), findsOneWidget);

      // Search filters results.
      await tester.enterText(find.byType(TextField), 'كوبا');
      await tester.pumpAndSettle();
      expect(find.text('نظام القطبية الثنائية والحرب الباردة'), findsOneWidget);
      expect(find.text('العالم غداة الحرب العالمية الأولى'), findsNothing);
    });

    testWidgets(
      'Opens LessonDetailScreen, marks completed, takes quiz, and saves score',
      (WidgetTester tester) async {
        usePhoneViewport(tester);
        final (repository, progress) = await createDeps();
        final catalog = await repository.loadCatalog();
        final lesson = catalog.lessonsForLevel('1BAC').first;

        await tester.pumpWidget(
          TarikhGoApp(
            repository: repository,
            progressService: progress,
          ),
        );
        await tester.pumpAndSettle();
        await enterAppFromWelcome(tester);

        // Open the first 1BAC lesson by tapping its book cover image.
        final bookCoverFinder = find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName == lesson.coverImage,
        );
        expect(bookCoverFinder, findsOneWidget);
        await tester.tap(bookCoverFinder);
        await tester.pumpAndSettle();

        expect(find.text('ملخص الدرس'), findsOneWidget);
        expect(find.text(lesson.summary), findsOneWidget);

        // Mark lesson completed from LessonDetailScreen.
        await tester.tap(find.text('تحديد كمكتمل'));
        await tester.pumpAndSettle();
        expect(progress.isLessonCompleted(lesson.id), isTrue);
        expect(find.text('مكتمل'), findsWidgets);

        // Start the quiz.
        await tester.tap(find.text('ابدأ الاختبار (${lesson.quiz.length})'));
        await tester.pumpAndSettle();

        // Answer every question correctly and verify immediate feedback.
        for (var i = 0; i < lesson.quiz.length; i++) {
          final question = lesson.quiz[i];
          final correctOption = question.options[question.correctIndex];
          await tester.tap(find.text(correctOption));
          await tester.pumpAndSettle();

          expect(find.text('إجابة صحيحة!'), findsOneWidget);
          if (question.explanation.isNotEmpty) {
            expect(find.text(question.explanation), findsOneWidget);
          }

          final isLast = i == lesson.quiz.length - 1;
          await tester.tap(
            find.text(isLast ? 'عرض النتيجة وحفظها' : 'السؤال التالي'),
          );
          await tester.pumpAndSettle();
        }

        // Results view shows 100% and persists the attempt.
        expect(find.text('100%'), findsOneWidget);
        expect(find.text('أداء ممتاز!'), findsOneWidget);
        expect(find.text('تم حفظ النتيجة محليا على جهازك'), findsOneWidget);

        final saved = progress.getQuizResult(lesson.id);
        expect(saved, isNotNull);
        expect(saved!.bestScore, lesson.quiz.length);
        expect(saved.attempts, 1);

        // Generating a new dynamic quiz switches away from the static bank.
        await tester.tap(find.byKey(const Key('quiz_generate_new_result_button')));
        await tester.pumpAndSettle();
        expect(find.text('أسئلة ذكية متجددة (محلي)'), findsOneWidget);

        // Confirm JSON asset matches expected count.
        final decoded = jsonDecode(rawLessonsJson) as Map<String, dynamic>;
        expect((decoded['lessons'] as List<dynamic>).length, 8);
      },
    );
  });
}

class _InMemoryAssetBundle extends CachingAssetBundle {
  _InMemoryAssetBundle(this.lessonsJson);

  final String lessonsJson;

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    if (key == LessonsRepository.defaultAssetPath) {
      return lessonsJson;
    }
    throw FlutterError('Unexpected asset key: $key');
  }

  @override
  Future<ByteData> load(String key) async {
    if (key == LessonsRepository.defaultAssetPath) {
      final bytes = utf8.encode(lessonsJson);
      return ByteData.sublistView(Uint8List.fromList(bytes));
    }
    return rootBundle.load(key);
  }
}
