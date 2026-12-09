import 'dart:convert';

import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';
import 'package:fix_connect_mobile/features/home/data/models/service_category_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists the most recent dashboard service categories and featured artisans
/// locally so the home screen remains populated when the device is offline.
class HomeLocalCache {
  HomeLocalCache._();

  static const _categoriesKey = 'cache_service_categories_v1';
  static const _featuredArtisansKey = 'cache_featured_artisans_v1';

  /// Default categories shown if the user has never loaded from the API yet.
  static const List<ServiceCategoryModel> defaultCategories = [
    ServiceCategoryModel(
      id: 'default-plumbing',
      name: 'Plumbing',
      description: 'Leaks, pipes, taps & drainage',
    ),
    ServiceCategoryModel(
      id: 'default-electrical',
      name: 'Electrical',
      description: 'Wiring, sockets & lighting',
    ),
    ServiceCategoryModel(
      id: 'default-carpentry',
      name: 'Carpentry',
      description: 'Furniture, doors & woodwork',
    ),
    ServiceCategoryModel(
      id: 'default-painting',
      name: 'Painting',
      description: 'Interior & exterior finishes',
    ),
    ServiceCategoryModel(
      id: 'default-ac-repair',
      name: 'AC Repair',
      description: 'Servicing, gas & installation',
    ),
    ServiceCategoryModel(
      id: 'default-cleaning',
      name: 'Cleaning',
      description: 'Home, office & deep clean',
    ),
    ServiceCategoryModel(
      id: 'default-appliance',
      name: 'Appliance Repair',
      description: 'Fridges, washers & ovens',
    ),
    ServiceCategoryModel(
      id: 'default-handyman',
      name: 'General Handyman',
      description: 'Mounting, fixes & odd jobs',
    ),
  ];

  static Future<void> saveCategories(
    List<ServiceCategoryModel> categories,
  ) async {
    if (categories.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(categories.map((c) => c.toJson()).toList());
      await prefs.setString(_categoriesKey, encoded);
    } catch (_) {
      // Cache writes are best-effort.
    }
  }

  static Future<List<ServiceCategoryModel>> getCategories() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_categoriesKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        final list = decoded
            .whereType<Map<String, dynamic>>()
            .map(ServiceCategoryModel.fromJson)
            .toList();
        if (list.isNotEmpty) return list;
      }
    } catch (_) {
      // Ignore corrupt cache and fall back to defaults.
    }
    return defaultCategories;
  }

  static Future<void> saveFeaturedArtisans(List<ArtisanModel> artisans) async {
    if (artisans.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(artisans.map((a) => a.toJson()).toList());
      await prefs.setString(_featuredArtisansKey, encoded);
    } catch (_) {
      // Cache writes are best-effort.
    }
  }

  static Future<List<ArtisanModel>> getFeaturedArtisans() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_featuredArtisansKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(ArtisanModel.fromJson)
            .toList();
      }
    } catch (_) {
      // Ignore corrupt cache.
    }
    return const [];
  }
}
