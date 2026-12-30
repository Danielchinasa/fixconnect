import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/cubit/auth_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Resolves the customer's active city/area and prioritizes artisans within
/// that exact area first, then the rest of the same city.
class ArtisanLocationHelper {
  ArtisanLocationHelper._();

  static const allLocationsLabel = 'All Locations';

  /// Supported Nigerian cities/states on the platform.
  static const List<String> supportedCities = [
    'Abuja',
    'Lagos',
    'Plateau',
    'Kaduna',
    'Ilorin',
    'Abia',
    'Port Harcourt',
    'Ibadan',
    'Enugu',
    'Kano',
  ];

  /// Active location chosen in the home picker or synced from the user's address
  /// (e.g. `"Lugbe, Abuja"` or `"Abuja"`).
  static String? selectedLocation;

  /// Parses a `"Area, City"` or `"City"` string into normalized lowercase
  /// `(area, city)` components.
  ///
  /// Examples:
  /// - `"Lugbe, Abuja"` -> `(area: 'lugbe', city: 'abuja')`
  /// - `"Wuse II, Abuja, Nigeria"` -> `(area: 'wuse ii', city: 'abuja')`
  /// - `"Abuja"` -> `(area: '', city: 'abuja')`
  static ({String area, String city}) parseAreaAndCity(String? raw) {
    final cleaned = (raw ?? '').trim();
    if (cleaned.isEmpty ||
        cleaned.toLowerCase() == allLocationsLabel.toLowerCase()) {
      return (area: '', city: '');
    }

    final segments = cleaned
        .split(',')
        .map((s) => s.trim())
        .where(
          (s) =>
              s.isNotEmpty &&
              s.toLowerCase() != 'nigeria' &&
              s.toLowerCase() != 'ng',
        )
        .map((s) {
          final lower = s.toLowerCase();
          if (lower == 'fct' || lower.contains('federal capital territory')) {
            return 'abuja';
          }
          if (lower.endsWith(' state')) {
            return lower.substring(0, lower.length - 6).trim();
          }
          return lower;
        })
        .where((s) => s.isNotEmpty)
        .toList();

    if (segments.isEmpty) return (area: '', city: '');
    if (segments.length == 1) {
      return (area: '', city: segments.first);
    }
    return (area: segments.first, city: segments[1]);
  }

  /// Resolves the best available location string for the current customer.
  static String? resolveCustomerLocation(BuildContext context) {
    final picked = selectedLocation?.trim();
    if (picked != null && picked.isNotEmpty && picked != allLocationsLabel) {
      return picked;
    }
    try {
      final authState = context.read<AuthCubit>().state;
      if (authState is AuthAuthenticated) {
        final city = authState.user?.city?.trim();
        if (city != null && city.isNotEmpty) return city;
      }
    } catch (_) {
      // AuthCubit not in widget tree.
    }
    return null;
  }

  /// Resolves the customer's active supported city name (e.g. `"Abuja"`,
  /// `"Lagos"`) from [overrideLocation] or [resolveCustomerLocation].
  static String? resolveCustomerCity(
    BuildContext context, {
    String? overrideLocation,
  }) {
    final raw = overrideLocation ?? resolveCustomerLocation(context);
    final parsed = parseAreaAndCity(raw);
    if (parsed.city.isEmpty) return null;
    for (final supported in supportedCities) {
      if (supported.toLowerCase() == parsed.city.toLowerCase()) {
        return supported;
      }
    }
    return parsed.city;
  }

  /// Returns true when [artisan]'s location matches the chosen [areaName]
  /// (e.g. `"Lugbe"` matches `"Lugbe, Abuja"` or `"Lugbe Phase 1, Abuja"`).
  static bool matchesAreaFilter(ArtisanModel artisan, String? areaName) {
    final target = (areaName ?? '').trim().toLowerCase();
    if (target.isEmpty) return true;
    final targetArea = parseAreaAndCity(target);
    final lookup = targetArea.area.isNotEmpty ? targetArea.area : target;
    final source = parseAreaAndCity(artisan.location);
    if (source.area.isNotEmpty && _segmentsMatch(source.area, lookup)) {
      return true;
    }
    return artisan.location.toLowerCase().contains(lookup);
  }

  /// Returns the location picker options: [allLocationsLabel] followed by
  /// the supported cities.
  static List<String> buildLocationOptions() {
    return [allLocationsLabel, ...supportedCities];
  }

  /// Filters [artisans] to those matching [customerLocation] (same area or same
  /// city) when a specific location is selected, sorted so exact area matches
  /// always appear first.
  /// When [customerLocation] is empty or [allLocationsLabel], returns all.
  static List<ArtisanModel> filterByLocation(
    List<ArtisanModel> artisans,
    String? customerLocation,
  ) {
    final loc = customerLocation?.trim() ?? '';
    if (loc.isEmpty || loc == allLocationsLabel) return artisans;

    final matches = artisans.where((a) => matchScore(a, loc) > 0).toList();
    return prioritize(matches, loc);
  }

  /// Returns a new list with artisans matching [customerLocation] placed first
  /// (exact area matches above city-only matches), preserving relative order
  /// within each tier.
  static List<ArtisanModel> prioritize(
    List<ArtisanModel> artisans,
    String? customerLocation,
  ) {
    final loc = customerLocation?.trim() ?? '';
    if (loc.isEmpty || loc == allLocationsLabel || artisans.length <= 1) {
      return artisans;
    }

    final indexed = artisans.asMap().entries.toList();
    indexed.sort((a, b) {
      final scoreDiff =
          matchScore(b.value, loc) - matchScore(a.value, loc);
      if (scoreDiff != 0) return scoreDiff;
      return a.key.compareTo(b.key);
    });
    return [for (final e in indexed) e.value];
  }

  /// True when the customer selected a specific area (e.g. `"Lugbe, Abuja"`)
  /// and [artisan] matches that exact area.
  static bool isExactAreaMatch(
    ArtisanModel artisan,
    String? customerLocation,
  ) {
    final target = parseAreaAndCity(customerLocation);
    return target.area.isNotEmpty && matchScore(artisan, customerLocation) >= 3;
  }

  /// Scores how closely [artisan]'s location matches [customerLocation]:
  /// - `3`: Exact/substring area match (e.g. `"Lugbe, Abuja"` ↔ `"Lugbe, Abuja"`)
  /// - `2`: City-level match when customer picked a city only (`"Abuja"`)
  /// - `1`: Same city, different area (e.g. `"Kubwa, Abuja"` when customer is in `"Lugbe, Abuja"`)
  /// - `0`: Different city or no match
  static int matchScore(ArtisanModel artisan, String? customerLocation) {
    final target = parseAreaAndCity(customerLocation);
    final source = parseAreaAndCity(artisan.location);

    if (target.city.isEmpty || source.city.isEmpty) return 0;

    final sameCity = _segmentsMatch(source.city, target.city);

    // If customer selected a specific area (e.g. "Lugbe, Abuja"):
    if (target.area.isNotEmpty) {
      if (source.area.isNotEmpty &&
          _segmentsMatch(source.area, target.area) &&
          sameCity) {
        return 3;
      }
      // Also match if artisan stored the area name as their single location token
      if (source.area.isEmpty && _segmentsMatch(source.city, target.area)) {
        return 3;
      }
      if (sameCity) return 1;
      return 0;
    }

    // Customer selected a city only (e.g. "Abuja"):
    if (sameCity) return 2;
    if (source.area.isNotEmpty && _segmentsMatch(source.area, target.city)) {
      return 2;
    }
    return 0;
  }

  static bool _segmentsMatch(String a, String b) {
    if (a == b) return true;
    if (a.contains(b) || b.contains(a)) return true;
    final tokensA = _tokens(a);
    final tokensB = _tokens(b);
    return tokensA.isNotEmpty &&
        tokensB.isNotEmpty &&
        tokensA.any(tokensB.contains);
  }

  static List<String> _tokens(String raw) {
    const ignored = {'nigeria', 'state', 'fct', 'phase', 'zone', 'area'};
    return raw
        .split(RegExp(r'[,\s]+'))
        .map((t) => t.trim())
        .where((t) => t.length >= 2 && !ignored.contains(t))
        .toList();
  }
}
