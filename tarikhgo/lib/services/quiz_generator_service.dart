import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

enum QuizSource {
  /// Original curated questions shipped with the lesson.
  lessonBank,

  /// Dynamically generated questions built offline from lesson data.
  smartLocal,

  /// Fresh questions generated online via Gemini AI.
  geminiAi,
}

class GeneratedQuiz {
  const GeneratedQuiz({
    required this.questions,
    required this.source,
    this.notice,
  });

  final List<QuizQuestion> questions;
  final QuizSource source;
  final String? notice;
}

typedef GeminiPostHandler = Future<String> Function(
  Uri uri,
  Map<String, String> headers,
  String body,
);

/// Generates changing, lesson-specific quiz questions using Gemini AI when an
/// API key and internet connection are available, with a rich offline dynamic
/// generator as an instant fallback.
class QuizGeneratorService {
  QuizGeneratorService({
    this._prefs,
    this._postHandler,
    this.model = defaultModel,
  });

  static const String geminiApiKeyPref = 'tarikhgo_gemini_api_key';
  static const String defaultModel = 'gemini-2.0-flash';
  static const int defaultQuestionCount = 5;

  final SharedPreferences? _prefs;
  final GeminiPostHandler? _postHandler;
  final String model;

  Future<SharedPreferences> _requirePrefs() async {
    return _prefs ?? await SharedPreferences.getInstance();
  }

  Future<String> getApiKey() async {
    final prefs = await _requirePrefs();
    return (prefs.getString(geminiApiKeyPref) ?? '').trim();
  }

  Future<bool> hasApiKey() async {
    return (await getApiKey()).isNotEmpty;
  }

  Future<void> saveApiKey(String apiKey) async {
    final prefs = await _requirePrefs();
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      await prefs.remove(geminiApiKeyPref);
    } else {
      await prefs.setString(geminiApiKeyPref, trimmed);
    }
  }

  Future<void> clearApiKey() async {
    final prefs = await _requirePrefs();
    await prefs.remove(geminiApiKeyPref);
  }

  /// Generates a fresh quiz tailored to [lesson].
  /// Uses Gemini AI if an API key is configured and [preferAi] is true;
  /// otherwise falls back cleanly to [generateLocalDynamicQuiz].
  Future<GeneratedQuiz> generateQuiz({
    required Lesson lesson,
    List<Lesson> allLessons = const [],
    int count = defaultQuestionCount,
    Set<String> previousQuestionTexts = const {},
    bool preferAi = true,
    math.Random? random,
  }) async {
    final apiKey = preferAi ? await getApiKey() : '';

    if (preferAi && apiKey.isNotEmpty) {
      try {
        final aiQuestions = await _generateWithGemini(
          apiKey: apiKey,
          lesson: lesson,
          count: count,
          previousQuestionTexts: previousQuestionTexts,
        );
        if (aiQuestions.isNotEmpty) {
          return GeneratedQuiz(
            questions: aiQuestions,
            source: QuizSource.geminiAi,
          );
        }
      } catch (_) {
        final fallback = generateLocalDynamicQuiz(
          lesson: lesson,
          allLessons: allLessons,
          count: count,
          previousQuestionTexts: previousQuestionTexts,
          random: random,
        );
        return GeneratedQuiz(
          questions: fallback,
          source: QuizSource.smartLocal,
          notice:
              'تعذر الاتصال بـ Gemini AI حاليا؛ تم توليد أسئلة جديدة محليا من الدرس.',
        );
      }
    }

    final localQuestions = generateLocalDynamicQuiz(
      lesson: lesson,
      allLessons: allLessons,
      count: count,
      previousQuestionTexts: previousQuestionTexts,
      random: random,
    );
    return GeneratedQuiz(
      questions: localQuestions,
      source: QuizSource.smartLocal,
      notice: preferAi && apiKey.isEmpty
          ? 'تم توليد أسئلة جديدة محليا. أضف مفتاح Gemini API لتوليد أسئلة بالذكاء الاصطناعي عبر الإنترنت.'
          : null,
    );
  }

  /// Builds varied multiple-choice questions offline directly from [lesson]'s
  /// curated questions, key terms, and timeline events.
  List<QuizQuestion> generateLocalDynamicQuiz({
    required Lesson lesson,
    List<Lesson> allLessons = const [],
    int count = defaultQuestionCount,
    Set<String> previousQuestionTexts = const {},
    math.Random? random,
  }) {
    final rng = random ?? math.Random();
    final pool = <QuizQuestion>[];

    // 1. Curated lesson questions (with shuffled answer order).
    for (final q in lesson.quiz) {
      pool.add(_shuffleOptions(q, rng));
    }

    // Collect distractors from the lesson first, then from other lessons.
    final sameLessonTerms = lesson.keyTerms;
    final otherTerms = <KeyTerm>[
      for (final other in allLessons)
        if (other.id != lesson.id) ...other.keyTerms,
    ];
    final sameLessonTimeline = lesson.timeline;
    final otherTimeline = <TimelineEvent>[
      for (final other in allLessons)
        if (other.id != lesson.id) ...other.timeline,
    ];

    // 2. Term -> definition questions.
    for (var i = 0; i < sameLessonTerms.length; i++) {
      final target = sameLessonTerms[i];
      if (target.term.trim().isEmpty || target.definition.trim().isEmpty) {
        continue;
      }
      final distractorDefs = _pickDistinctStrings(
        primary: sameLessonTerms
            .where((t) => t.term != target.term)
            .map((t) => t.definition),
        secondary: otherTerms.map((t) => t.definition),
        exclude: target.definition,
        needed: 3,
        rng: rng,
      );
      if (distractorDefs.length == 3) {
        final options = [target.definition, ...distractorDefs];
        pool.add(
          _shuffleOptions(
            QuizQuestion(
              id: '${lesson.id}-dyn-term-$i',
              question: 'ما التعريف الصحيح لمصطلح "${target.term}"؟',
              options: options,
              correctIndex: 0,
              explanation: '${target.term}: ${target.definition}',
            ),
            rng,
          ),
        );
      }
    }

    // 3. Definition -> term questions.
    for (var i = 0; i < sameLessonTerms.length; i++) {
      final target = sameLessonTerms[i];
      if (target.term.trim().isEmpty || target.definition.trim().isEmpty) {
        continue;
      }
      final distractorTerms = _pickDistinctStrings(
        primary: sameLessonTerms
            .where((t) => t.term != target.term)
            .map((t) => t.term),
        secondary: otherTerms.map((t) => t.term),
        exclude: target.term,
        needed: 3,
        rng: rng,
      );
      if (distractorTerms.length == 3) {
        final options = [target.term, ...distractorTerms];
        pool.add(
          _shuffleOptions(
            QuizQuestion(
              id: '${lesson.id}-dyn-def-$i',
              question:
                  'أي مصطلح تاريخي يوافق التعريف التالي:\n"${target.definition}"',
              options: options,
              correctIndex: 0,
              explanation: 'المصطلح المقصود هو: ${target.term}.',
            ),
            rng,
          ),
        );
      }
    }

    // 4. Timeline date -> event & event -> date questions.
    for (var i = 0; i < sameLessonTimeline.length; i++) {
      final target = sameLessonTimeline[i];
      if (target.date.trim().isEmpty || target.event.trim().isEmpty) {
        continue;
      }

      final distractorEvents = _pickDistinctStrings(
        primary: sameLessonTimeline
            .where((e) => e.date != target.date)
            .map((e) => e.event),
        secondary: otherTimeline.map((e) => e.event),
        exclude: target.event,
        needed: 3,
        rng: rng,
      );
      if (distractorEvents.length == 3) {
        pool.add(
          _shuffleOptions(
            QuizQuestion(
              id: '${lesson.id}-dyn-date-$i',
              question: 'ما الحدث التاريخي المرتبط بتاريخ (${target.date})؟',
              options: [target.event, ...distractorEvents],
              correctIndex: 0,
              explanation: 'في (${target.date}): ${target.event}',
            ),
            rng,
          ),
        );
      }

      final distractorDates = _pickDistinctStrings(
        primary: sameLessonTimeline
            .where((e) => e.event != target.event)
            .map((e) => e.date),
        secondary: otherTimeline.map((e) => e.date),
        exclude: target.date,
        needed: 3,
        rng: rng,
      );
      if (distractorDates.length == 3) {
        pool.add(
          _shuffleOptions(
            QuizQuestion(
              id: '${lesson.id}-dyn-event-$i',
              question: 'متى وقع الحدث التاريخي التالي:\n"${target.event}"',
              options: [target.date, ...distractorDates],
              correctIndex: 0,
              explanation: 'وقع هذا الحدث بتاريخ (${target.date}).',
            ),
            rng,
          ),
        );
      }
    }

    if (pool.isEmpty) {
      return const [];
    }

    // Prioritize unseen questions so each refresh feels genuinely new.
    final fresh = pool
        .where((q) => !previousQuestionTexts.contains(q.question))
        .toList()
      ..shuffle(rng);
    final seen = pool
        .where((q) => previousQuestionTexts.contains(q.question))
        .toList()
      ..shuffle(rng);

    final ordered = [...fresh, ...seen];
    final targetCount = math.min(math.max(1, count), ordered.length);
    return ordered.take(targetCount).toList(growable: false);
  }

  Future<List<QuizQuestion>> _generateWithGemini({
    required String apiKey,
    required Lesson lesson,
    required int count,
    required Set<String> previousQuestionTexts,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=${Uri.encodeQueryComponent(apiKey)}',
    );

    final prompt = _buildGeminiPrompt(
      lesson: lesson,
      count: count,
      previousQuestionTexts: previousQuestionTexts,
    );

    final requestBody = jsonEncode({
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': prompt},
          ],
        },
      ],
      'generationConfig': {
        'temperature': 0.85,
        'responseMimeType': 'application/json',
      },
    });

    final headers = const {'Content-Type': 'application/json'};
    final rawResponse = _postHandler != null
        ? await _postHandler(uri, headers, requestBody)
        : await _defaultHttpPost(uri, headers, requestBody);

    return _parseGeminiResponse(rawResponse, lesson.id);
  }

  String _buildGeminiPrompt({
    required Lesson lesson,
    required int count,
    required Set<String> previousQuestionTexts,
  }) {
    final sectionsText = lesson.sections
        .map((s) => '- ${s.title}: ${s.points.join(' / ')}')
        .join('\n');
    final termsText = lesson.keyTerms
        .map((t) => '- ${t.term}: ${t.definition}')
        .join('\n');
    final timelineText =
        lesson.timeline.map((e) => '- ${e.date}: ${e.event}').join('\n');
    final avoidText = previousQuestionTexts.isEmpty
        ? 'لا توجد أسئلة سابقة.'
        : previousQuestionTexts.map((q) => '- $q').join('\n');

    return '''
أنت أستاذ متخصص في مادة التاريخ للمستوى المغربي (${lesson.level} - الامتحان ${lesson.examType}).
أنشئ $count أسئلة اختيار من متعدد جديدة ومختلفة باللغة العربية اعتمادا فقط على الدرس التالي:

عنوان الدرس: ${lesson.title}
الفترة الزمنية: ${lesson.period}
تقديم: ${lesson.overview}
محاور الدرس:
$sectionsText
الملخص: ${lesson.summary}
المصطلحات:
$termsText
المحطات التاريخية:
$timelineText

تجنب تكرار هذه الأسئلة السابقة:
$avoidText

أعد النتيجة بصيغة JSON فقط على الشكل التالي دون أي نص إضافي:
{
  "questions": [
    {
      "id": "ai-1",
      "question": "نص السؤال بالعربية",
      "options": ["خيار 1", "خيار 2", "خيار 3", "خيار 4"],
      "correctIndex": 0,
      "explanation": "شرح مختصر وواضح للإجابة الصحيحة"
    }
  ]
}

الشروط:
- 4 خيارات بالضبط لكل سؤال.
- correctIndex عدد صحيح بين 0 و 3.
- أسئلة دقيقة ومنوعة تختبر الفهم والتواريخ والمصطلحات والأسباب والنتائج.
''';
  }

  Future<String> _defaultHttpPost(
    Uri uri,
    Map<String, String> headers,
    String body,
  ) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12);
    try {
      final request = await client.postUrl(uri);
      headers.forEach(request.headers.set);
      request.add(utf8.encode(body));
      final response = await request.close().timeout(
            const Duration(seconds: 20),
          );
      final responseBody = await response.transform(utf8.decoder).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          'Gemini request failed with status ${response.statusCode}',
          uri: uri,
        );
      }
      return responseBody;
    } finally {
      client.close(force: true);
    }
  }

  List<QuizQuestion> _parseGeminiResponse(String rawResponse, String lessonId) {
    final outer = jsonDecode(rawResponse) as Map<String, dynamic>;
    final candidates = outer['candidates'] as List<dynamic>? ?? const [];
    if (candidates.isEmpty) {
      throw const FormatException('No candidates returned by Gemini.');
    }

    final content =
        (candidates.first as Map<String, dynamic>)['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>? ?? const [];
    if (parts.isEmpty) {
      throw const FormatException('No content parts returned by Gemini.');
    }

    var text = ((parts.first as Map<String, dynamic>)['text'] as String? ?? '')
        .trim();

    // Strip optional markdown code fences if the model includes them.
    if (text.startsWith('```')) {
      text = text
          .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }

    final parsedJson = jsonDecode(text) as Map<String, dynamic>;
    final rawQuestions = parsedJson['questions'] as List<dynamic>? ?? const [];
    final results = <QuizQuestion>[];

    for (var i = 0; i < rawQuestions.length; i++) {
      final item = rawQuestions[i];
      if (item is! Map<String, dynamic>) continue;
      final q = QuizQuestion.fromJson(item);
      if (q.question.trim().isEmpty || q.options.length < 2) continue;
      if (q.correctIndex < 0 || q.correctIndex >= q.options.length) continue;

      results.add(
        QuizQuestion(
          id: q.id.isEmpty ? '$lessonId-ai-$i' : q.id,
          question: q.question.trim(),
          options: q.options.map((o) => o.trim()).toList(growable: false),
          correctIndex: q.correctIndex,
          explanation: q.explanation.trim(),
        ),
      );
    }

    return results;
  }

  List<String> _pickDistinctStrings({
    required Iterable<String> primary,
    required Iterable<String> secondary,
    required String exclude,
    required int needed,
    required math.Random rng,
  }) {
    final normalizedExclude = exclude.trim();
    final uniquePrimary = primary
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty && s != normalizedExclude)
        .toSet()
        .toList()
      ..shuffle(rng);

    final picked = <String>[];
    for (final value in uniquePrimary) {
      if (picked.length >= needed) break;
      picked.add(value);
    }

    if (picked.length < needed) {
      final uniqueSecondary = secondary
          .map((s) => s.trim())
          .where(
            (s) =>
                s.isNotEmpty &&
                s != normalizedExclude &&
                !picked.contains(s),
          )
          .toSet()
          .toList()
        ..shuffle(rng);

      for (final value in uniqueSecondary) {
        if (picked.length >= needed) break;
        picked.add(value);
      }
    }

    return picked;
  }

  QuizQuestion _shuffleOptions(QuizQuestion question, math.Random rng) {
    final indices = List<int>.generate(question.options.length, (i) => i)
      ..shuffle(rng);
    final newOptions =
        indices.map((oldIdx) => question.options[oldIdx]).toList(growable: false);
    final newCorrectIndex = indices.indexOf(question.correctIndex);

    return QuizQuestion(
      id: question.id,
      question: question.question,
      options: newOptions,
      correctIndex: newCorrectIndex >= 0 ? newCorrectIndex : 0,
      explanation: question.explanation,
    );
  }
}
