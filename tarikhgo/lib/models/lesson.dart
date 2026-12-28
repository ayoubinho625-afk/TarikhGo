import 'key_term.dart';
import 'quiz_question.dart';

class TrackInfo {
  const TrackInfo({
    required this.id,
    required this.title,
    required this.examType,
    required this.description,
  });

  final String id;
  final String title;
  final String examType;
  final String description;

  factory TrackInfo.fromJson(Map<String, dynamic> json) {
    return TrackInfo(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      examType: json['examType'] as String? ?? '',
      description: json['description'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'examType': examType,
      'description': description,
    };
  }
}

class LessonSection {
  const LessonSection({
    required this.title,
    required this.points,
  });

  final String title;
  final List<String> points;

  factory LessonSection.fromJson(Map<String, dynamic> json) {
    final rawPoints = json['points'] as List<dynamic>? ?? const [];
    return LessonSection(
      title: json['title'] as String? ?? '',
      points: rawPoints.map((item) => item.toString()).toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'points': points,
    };
  }
}

class TimelineEvent {
  const TimelineEvent({
    required this.date,
    required this.event,
  });

  final String date;
  final String event;

  factory TimelineEvent.fromJson(Map<String, dynamic> json) {
    return TimelineEvent(
      date: json['date'] as String? ?? '',
      event: json['event'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date,
      'event': event,
    };
  }
}

class Lesson {
  const Lesson({
    required this.id,
    required this.level,
    required this.examType,
    required this.unit,
    required this.unitNumber,
    required this.semester,
    required this.order,
    required this.title,
    required this.period,
    required this.durationMinutes,
    required this.coverImage,
    required this.overview,
    required this.sections,
    required this.summary,
    required this.keyTerms,
    required this.timeline,
    required this.quiz,
  });

  final String id;
  final String level;
  final String examType;
  final String unit;
  final int unitNumber;
  final int semester;
  final int order;
  final String title;
  final String period;
  final int durationMinutes;
  final String coverImage;
  final String overview;
  final List<LessonSection> sections;
  final String summary;
  final List<KeyTerm> keyTerms;
  final List<TimelineEvent> timeline;
  final List<QuizQuestion> quiz;

  bool get is1Bac => level == '1BAC';
  bool get is2Bac => level == '2BAC';

  factory Lesson.fromJson(Map<String, dynamic> json) {
    final rawSections = json['sections'] as List<dynamic>? ?? const [];
    final rawKeyTerms = json['keyTerms'] as List<dynamic>? ?? const [];
    final rawTimeline = json['timeline'] as List<dynamic>? ?? const [];
    final rawQuiz = json['quiz'] as List<dynamic>? ?? const [];

    return Lesson(
      id: json['id'] as String? ?? '',
      level: json['level'] as String? ?? '',
      examType: json['examType'] as String? ?? '',
      unit: json['unit'] as String? ?? '',
      unitNumber: (json['unitNumber'] as num?)?.toInt() ?? 1,
      semester: (json['semester'] as num?)?.toInt() ?? 1,
      order: (json['order'] as num?)?.toInt() ?? 1,
      title: json['title'] as String? ?? '',
      period: json['period'] as String? ?? '',
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 0,
      coverImage: json['coverImage'] as String? ?? '',
      overview: json['overview'] as String? ?? '',
      sections: rawSections
          .map((item) => LessonSection.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      summary: json['summary'] as String? ?? '',
      keyTerms: rawKeyTerms
          .map((item) => KeyTerm.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      timeline: rawTimeline
          .map((item) => TimelineEvent.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      quiz: rawQuiz
          .map((item) => QuizQuestion.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'level': level,
      'examType': examType,
      'unit': unit,
      'unitNumber': unitNumber,
      'semester': semester,
      'order': order,
      'title': title,
      'period': period,
      'durationMinutes': durationMinutes,
      'coverImage': coverImage,
      'overview': overview,
      'sections': sections.map((section) => section.toJson()).toList(),
      'summary': summary,
      'keyTerms': keyTerms.map((term) => term.toJson()).toList(),
      'timeline': timeline.map((event) => event.toJson()).toList(),
      'quiz': quiz.map((question) => question.toJson()).toList(),
    };
  }
}

class LessonsCatalog {
  const LessonsCatalog({
    required this.version,
    required this.updatedAt,
    required this.tracks,
    required this.lessons,
  });

  final int version;
  final String updatedAt;
  final List<TrackInfo> tracks;
  final List<Lesson> lessons;

  List<Lesson> lessonsForLevel(String level) {
    final filtered = lessons
        .where((lesson) => lesson.level == level)
        .toList(growable: false);
    filtered.sort((a, b) {
      final semesterCompare = a.semester.compareTo(b.semester);
      if (semesterCompare != 0) return semesterCompare;
      return a.order.compareTo(b.order);
    });
    return filtered;
  }

  factory LessonsCatalog.fromJson(Map<String, dynamic> json) {
    final rawTracks = json['tracks'] as List<dynamic>? ?? const [];
    final rawLessons = json['lessons'] as List<dynamic>? ?? const [];

    return LessonsCatalog(
      version: (json['version'] as num?)?.toInt() ?? 1,
      updatedAt: json['updatedAt'] as String? ?? '',
      tracks: rawTracks
          .map((item) => TrackInfo.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      lessons: rawLessons
          .map((item) => Lesson.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'version': version,
      'updatedAt': updatedAt,
      'tracks': tracks.map((track) => track.toJson()).toList(),
      'lessons': lessons.map((lesson) => lesson.toJson()).toList(),
    };
  }
}
