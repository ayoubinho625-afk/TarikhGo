import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/models.dart';

/// Loads and caches the offline Moroccan History curriculum from assets.
class LessonsRepository {
  LessonsRepository({
    AssetBundle? assetBundle,
    this.assetPath = defaultAssetPath,
  }) : _assetBundle = assetBundle ?? rootBundle;

  static const String defaultAssetPath = 'assets/lessons.json';

  final AssetBundle _assetBundle;
  final String assetPath;

  LessonsCatalog? _cachedCatalog;
  Map<String, Lesson>? _lessonsById;

  bool get isLoaded => _cachedCatalog != null;

  Future<LessonsCatalog> loadCatalog({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedCatalog != null) {
      return _cachedCatalog!;
    }

    final rawJson = await _assetBundle.loadString(assetPath);
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final catalog = LessonsCatalog.fromJson(decoded);

    _cachedCatalog = catalog;
    _lessonsById = {
      for (final lesson in catalog.lessons) lesson.id: lesson,
    };

    return catalog;
  }

  Future<List<TrackInfo>> loadTracks({bool forceRefresh = false}) async {
    final catalog = await loadCatalog(forceRefresh: forceRefresh);
    return catalog.tracks;
  }

  Future<List<Lesson>> loadAllLessons({bool forceRefresh = false}) async {
    final catalog = await loadCatalog(forceRefresh: forceRefresh);
    return catalog.lessons;
  }

  Future<List<Lesson>> getLessonsByLevel(
    String level, {
    bool forceRefresh = false,
  }) async {
    final catalog = await loadCatalog(forceRefresh: forceRefresh);
    return catalog.lessonsForLevel(level);
  }

  Future<Lesson?> getLessonById(
    String id, {
    bool forceRefresh = false,
  }) async {
    await loadCatalog(forceRefresh: forceRefresh);
    return _lessonsById?[id];
  }

  void clearCache() {
    _cachedCatalog = null;
    _lessonsById = null;
  }
}
