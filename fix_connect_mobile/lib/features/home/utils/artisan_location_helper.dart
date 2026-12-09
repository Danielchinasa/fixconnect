import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/cubit/auth_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Resolves the customer's active location and prioritizes artisans within it.
class ArtisanLocationHelper {
  ArtisanLocationHelper._();

  static const allLocationsLabel = 'All Locations';

  /// Active location chosen in the home picker or synced from the user's address.
  static String? selectedLocation;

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

  /// Builds a deduplicated location list from [artisans] and [extra] locations,
  /// always starting with [allLocationsLabel].
  static List<String> buildLocationOptions(
    List<ArtisanModel> artisans, {
    Iterable<String> extra = const [],
  }) {
    final seen = <String>{};
    final values = <String>[];

    void addIfValid(String raw) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty ||
          trimmed.toLowerCase() == allLocationsLabel.toLowerCase()) {
        return;
      }
      final key = trimmed.toLowerCase();
      if (seen.add(key)) values.add(trimmed);
    }

    for (final loc in extra) {
      addIfValid(loc);
    }
    for (final a in artisans) {
      addIfValid(a.location);
    }

    values.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return [allLocationsLabel, ...values];
  }

  /// Returns a new list with artisans matching [customerLocation] placed first,
  /// preserving relative order within each match tier.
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

  /// Returns `2` for exact/city match, `1` for state/region match, `0` otherwise.
  static int matchScore(ArtisanModel artisan, String? customerLocation) {
    final target = (customerLocation ?? '').trim().toLowerCase();
    final source = artisan.location.trim().toLowerCase();
    if (target.isEmpty ||
        target == allLocationsLabel.toLowerCase() ||
        source.isEmpty) {
      return 0;
    }

    if (source == target || source.contains(target) || target.contains(source)) {
      return 2;
    }

    final targetTokens = _tokens(target);
    final sourceTokens = _tokens(source);
    if (targetTokens.isEmpty || sourceTokens.isEmpty) return 0;

    // Primary city/area token is the first segment before any comma.
    final targetPrimary = targetTokens.first;
    if (sourceTokens.contains(targetPrimary)) return 2;

    for (final token in targetTokens) {
      if (sourceTokens.contains(token)) return 1;
    }
    return 0;
  }

  static List<String> _tokens(String raw) {
    const ignored = {'nigeria', 'state', 'fct'};
    return raw
        .split(RegExp(r'[,\s]+'))
        .map((t) => t.trim())
        .where((t) => t.length >= 2 && !ignored.contains(t))
        .toList();
  }
}
