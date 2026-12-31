import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Persisted quiz summary for a single lesson.
class QuizResult {
  const QuizResult({
    required this.lessonId,
    required this.bestScore,
    required this.lastScore,
    required this.totalQuestions,
    required this.attempts,
    required this.lastAttemptedAt,
  });

  final String lessonId;
  final int bestScore;
  final int lastScore;
  final int totalQuestions;
  final int attempts;
  final DateTime lastAttemptedAt;

  double get bestRatio =>
      totalQuestions <= 0 ? 0 : (bestScore / totalQuestions).clamp(0.0, 1.0);

  double get lastRatio =>
      totalQuestions <= 0 ? 0 : (lastScore / totalQuestions).clamp(0.0, 1.0);

  int get bestPercent => (bestRatio * 100).round();
  int get lastPercent => (lastRatio * 100).round();

  bool get isPassed => bestPercent >= 60;

  factory QuizResult.fromJson(Map<String, dynamic> json) {
    return QuizResult(
      lessonId: json['lessonId'] as String? ?? '',
      bestScore: (json['bestScore'] as num?)?.toInt() ?? 0,
      lastScore: (json['lastScore'] as num?)?.toInt() ?? 0,
      totalQuestions: (json['totalQuestions'] as num?)?.toInt() ?? 0,
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      lastAttemptedAt:
          DateTime.tryParse(json['lastAttemptedAt'] as String? ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'lessonId': lessonId,
      'bestScore': bestScore,
      'lastScore': lastScore,
      'totalQuestions': totalQuestions,
      'attempts': attempts,
      'lastAttemptedAt': lastAttemptedAt.toIso8601String(),
    };
  }
}

/// Offline persistence for completed lessons and quiz attempts using SharedPreferences.
class ProgressService {
  ProgressService(this._prefs);

  static const String completedLessonsKey = 'tarikhgo_completed_lessons';
  static const String quizResultsKey = 'tarikhgo_quiz_results';
  static const String selectedLevelKey = 'tarikhgo_selected_level';
  static const String darkModeKey = 'tarikhgo_dark_mode';

  final SharedPreferences _prefs;

  static Future<ProgressService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return ProgressService(prefs);
  }

  bool isDarkMode() {
    return _prefs.getBool(darkModeKey) ?? false;
  }

  Future<void> setDarkMode(bool enabled) async {
    await _prefs.setBool(darkModeKey, enabled);
  }

  String getSelectedLevel() {
    final stored = _prefs.getString(selectedLevelKey);
    if (stored == '1BAC' || stored == '2BAC') {
      return stored!;
    }
    return '1BAC';
  }

  Future<void> setSelectedLevel(String level) async {
    await _prefs.setString(selectedLevelKey, level);
  }

  Set<String> getCompletedLessonIds() {
    final stored = _prefs.getStringList(completedLessonsKey) ?? const [];
    return stored.toSet();
  }

  bool isLessonCompleted(String lessonId) {
    return getCompletedLessonIds().contains(lessonId);
  }

  Future<void> setLessonCompleted(String lessonId, bool completed) async {
    final ids = getCompletedLessonIds();
    if (completed) {
      ids.add(lessonId);
    } else {
      ids.remove(lessonId);
    }
    await _prefs.setStringList(completedLessonsKey, ids.toList()..sort());
  }

  Future<bool> toggleLessonCompleted(String lessonId) async {
    final next = !isLessonCompleted(lessonId);
    await setLessonCompleted(lessonId, next);
    return next;
  }

  Map<String, QuizResult> getAllQuizResults() {
    final raw = _prefs.getString(quizResultsKey);
    if (raw == null || raw.isEmpty) {
      return {};
    }

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final results = <String, QuizResult>{};
      for (final entry in decoded.entries) {
        if (entry.value is Map<String, dynamic>) {
          results[entry.key] = QuizResult.fromJson(
            entry.value as Map<String, dynamic>,
          );
        }
      }
      return results;
    } catch (_) {
      return {};
    }
  }

  QuizResult? getQuizResult(String lessonId) {
    return getAllQuizResults()[lessonId];
  }

  Future<QuizResult> recordQuizAttempt({
    required String lessonId,
    required int score,
    required int totalQuestions,
    DateTime? attemptedAt,
  }) async {
    final results = getAllQuizResults();
    final previous = results[lessonId];

    final normalizedScore =
        totalQuestions <= 0 ? 0 : score.clamp(0, totalQuestions);
    final previousBestRatio = previous?.bestRatio ?? -1;
    final currentRatio =
        totalQuestions <= 0 ? 0.0 : normalizedScore / totalQuestions;

    final updated = QuizResult(
      lessonId: lessonId,
      bestScore: previous == null || currentRatio >= previousBestRatio
          ? normalizedScore
          : previous.bestScore,
      lastScore: normalizedScore,
      totalQuestions: totalQuestions,
      attempts: (previous?.attempts ?? 0) + 1,
      lastAttemptedAt: attemptedAt ?? DateTime.now(),
    );

    results[lessonId] = updated;
    await _prefs.setString(
      quizResultsKey,
      jsonEncode({
        for (final entry in results.entries) entry.key: entry.value.toJson(),
      }),
    );

    return updated;
  }

  int countCompletedForLessons(Iterable<String> lessonIds) {
    final completed = getCompletedLessonIds();
    var count = 0;
    for (final id in lessonIds) {
      if (completed.contains(id)) count++;
    }
    return count;
  }

  int? averageBestPercentForLessons(Iterable<String> lessonIds) {
    final results = getAllQuizResults();
    var sum = 0;
    var count = 0;
    for (final id in lessonIds) {
      final result = results[id];
      if (result != null && result.attempts > 0) {
        sum += result.bestPercent;
        count++;
      }
    }
    if (count == 0) return null;
    return (sum / count).round();
  }

  Future<void> clearAllProgress() async {
    await _prefs.remove(completedLessonsKey);
    await _prefs.remove(quizResultsKey);
  }
}
