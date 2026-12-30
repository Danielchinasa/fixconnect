import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/constants/nigerian_areas_catalog.dart';
import 'package:fix_connect_mobile/core/utils/build_context_ext.dart';
import 'package:fix_connect_mobile/features/home/utils/artisan_location_helper.dart';
import 'package:flutter/material.dart';

/// Opens a modal bottom sheet letting the user pick a City & Area from the
/// built-in Nigerian areas catalog (instant, offline, zero API cost).
///
/// - When [lockedCity] is provided (e.g. `"Abuja"`), other states/cities are
///   hidden and only areas within [lockedCity] are displayed.
/// - When [allowOther] is true (default), an **"Other (Area not listed)"**
///   option lets the user enter a custom area name scoped to the active city.
///
/// Returns the selected [CityAreaOption] (whose [CityAreaOption.displayLabel]
/// is e.g. `"Lugbe, Abuja"`), or `null` if dismissed.
Future<CityAreaOption?> showCityAreaPickerSheet(
  BuildContext context, {
  String? currentLocation,
  String? lockedCity,
  String title = 'Select City Area',
  String? subtitle,
  bool allowAllLocations = false,
  bool allowOther = true,
}) {
  return showModalBottomSheet<CityAreaOption>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => CityAreaPickerSheet(
      currentLocation: currentLocation,
      lockedCity: lockedCity,
      title: title,
      subtitle:
          subtitle ??
          (lockedCity != null && lockedCity.trim().isNotEmpty
              ? 'Choose an area in ${lockedCity.trim()}'
              : 'Choose your city and neighborhood (e.g. Lugbe, Wuse, Ikeja)'),
      allowAllLocations: allowAllLocations,
      allowOther: allowOther,
    ),
  );
}

class CityAreaPickerSheet extends StatefulWidget {
  final String? currentLocation;
  final String? lockedCity;
  final String title;
  final String subtitle;
  final bool allowAllLocations;
  final bool allowOther;

  const CityAreaPickerSheet({
    super.key,
    this.currentLocation,
    this.lockedCity,
    required this.title,
    required this.subtitle,
    this.allowAllLocations = false,
    this.allowOther = true,
  });

  @override
  State<CityAreaPickerSheet> createState() => _CityAreaPickerSheetState();
}

class _CityAreaPickerSheetState extends State<CityAreaPickerSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _otherAreaCtrl = TextEditingController();
  String _query = '';
  String? _selectedCity;
  bool _enteringOther = false;
  String? _otherError;

  bool get _isCityLocked =>
      widget.lockedCity != null && widget.lockedCity!.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_isCityLocked) {
      _selectedCity = _matchSupportedCity(widget.lockedCity!.trim());
    } else {
      final parsed = ArtisanLocationHelper.parseAreaAndCity(
        widget.currentLocation,
      );
      if (parsed.city.isNotEmpty) {
        _selectedCity = _matchSupportedCity(parsed.city);
      }
    }
  }

  String _matchSupportedCity(String raw) {
    final lower = raw.trim().toLowerCase();
    for (final supported in ArtisanLocationHelper.supportedCities) {
      if (supported.toLowerCase() == lower) return supported;
    }
    return raw.trim();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _otherAreaCtrl.dispose();
    super.dispose();
  }

  void _selectCity(String? city) {
    setState(() {
      _selectedCity = _selectedCity == city ? null : city;
      _enteringOther = false;
      _otherError = null;
    });
  }

  void _startOtherEntry() {
    setState(() {
      _enteringOther = true;
      _otherError = null;
      if (_otherAreaCtrl.text.trim().isEmpty && _query.trim().isNotEmpty) {
        _otherAreaCtrl.text = _query.trim();
      }
    });
  }

  void _submitOtherArea() {
    final customArea = _otherAreaCtrl.text.trim();
    if (customArea.length < 2) {
      setState(() => _otherError = 'Please enter a valid area name');
      return;
    }
    final activeCity = _selectedCity ?? '';
    Navigator.of(context).pop(
      CityAreaOption(area: customArea, city: activeCity),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final textColor = context.textColor;
    final primary = context.primary;
    final bgColor = isDark
        ? AppColors.darkBackground
        : AppColors.lightBackground;
    final surfaceColor = context.surfaceColor;

    final matches = NigerianAreasCatalog.search(
      _query,
      cityFilter: _selectedCity,
    );
    final currentNormalized = (widget.currentLocation ?? '')
        .trim()
        .toLowerCase();
    final canShowOther = widget.allowOther && _selectedCity != null;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        initialChildSize: 0.78,
        minChildSize: 0.5,
        maxChildSize: 0.94,
        expand: false,
        builder: (_, scrollController) => Container(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Handle & Header ─────────────────────────────────────────
              const SizedBox(height: 12),
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.grey300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: AppTextStyles.header4Bold(color: textColor),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.subtitle,
                            style: AppTextStyles.bodySmallRegular(
                              color: textColor.withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: textColor.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // ── Search input (instant local filter) ─────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.1)
                          : Colors.black.withValues(alpha: 0.08),
                    ),
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    textInputAction: TextInputAction.search,
                    onChanged: (v) => setState(() {
                      _query = v;
                      if (_enteringOther) _enteringOther = false;
                    }),
                    style: AppTextStyles.bodyMediumRegular(color: textColor),
                    decoration: InputDecoration(
                      hintText: _selectedCity != null
                          ? 'Search area in $_selectedCity…'
                          : 'Search area (e.g. Lugbe, Wuse, Ikeja)…',
                      hintStyle: AppTextStyles.bodyMediumRegular(
                        color: textColor.withValues(alpha: 0.4),
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: primary,
                        size: 20,
                      ),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: textColor.withValues(alpha: 0.45),
                              ),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
              ),

              // ── City filter chips (hidden when locked to current city) ──
              if (!_isCityLocked) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: ArtisanLocationHelper.supportedCities.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final city = ArtisanLocationHelper.supportedCities[i];
                      final selected = _selectedCity == city;
                      return GestureDetector(
                        onTap: () => _selectCity(city),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: selected ? primary : surfaceColor,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: selected
                                  ? primary
                                  : textColor.withValues(alpha: 0.12),
                            ),
                          ),
                          child: Text(
                            city,
                            style: AppTextStyles.bodySmallSemibold(
                              color: selected ? Colors.white : textColor,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Divider(
                height: 1,
                color: textColor.withValues(alpha: 0.08),
              ),

              // ── Area options list ───────────────────────────────────────
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: EdgeInsets.fromLTRB(
                    20,
                    8,
                    20,
                    MediaQuery.of(context).padding.bottom + 20,
                  ),
                  children: [
                    if (widget.allowAllLocations &&
                        !_isCityLocked &&
                        _query.trim().isEmpty)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.public_rounded,
                            color: primary,
                            size: 18,
                          ),
                        ),
                        title: Text(
                          ArtisanLocationHelper.allLocationsLabel,
                          style: AppTextStyles.bodyMediumSemibold(
                            color: textColor,
                          ),
                        ),
                        subtitle: Text(
                          'Show artisans across all cities',
                          style: AppTextStyles.bodySmallRegular(
                            color: textColor.withValues(alpha: 0.55),
                          ),
                        ),
                        trailing:
                            currentNormalized ==
                                ArtisanLocationHelper.allLocationsLabel
                                    .toLowerCase()
                            ? Icon(Icons.check_rounded, color: primary)
                            : null,
                        onTap: () => Navigator.of(context).pop(
                          const CityAreaOption(
                            area: ArtisanLocationHelper.allLocationsLabel,
                            city: '',
                          ),
                        ),
                      ),

                    // Allow selecting whole city when browsing unlocked cities
                    if (!_isCityLocked &&
                        _selectedCity != null &&
                        _query.trim().isEmpty)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.location_city_rounded,
                            color: primary,
                            size: 18,
                          ),
                        ),
                        title: Text(
                          'All of $_selectedCity',
                          style: AppTextStyles.bodyMediumSemibold(
                            color: textColor,
                          ),
                        ),
                        subtitle: Text(
                          'Any neighborhood in $_selectedCity',
                          style: AppTextStyles.bodySmallRegular(
                            color: textColor.withValues(alpha: 0.55),
                          ),
                        ),
                        trailing:
                            currentNormalized == _selectedCity!.toLowerCase()
                            ? Icon(Icons.check_rounded, color: primary)
                            : null,
                        onTap: () => Navigator.of(context).pop(
                          CityAreaOption(
                            area: _selectedCity!,
                            city: _selectedCity!,
                          ),
                        ),
                      ),

                    if (matches.isEmpty && !canShowOther)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Column(
                          children: [
                            Icon(
                              Icons.location_off_outlined,
                              size: 40,
                              color: textColor.withValues(alpha: 0.3),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'No matching areas found',
                              style: AppTextStyles.bodyMediumSemibold(
                                color: textColor.withValues(alpha: 0.6),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Try another area name or select a city above.',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodySmallRegular(
                                color: textColor.withValues(alpha: 0.45),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...matches.map((item) {
                        final isCurrent =
                            currentNormalized ==
                            item.displayLabel.toLowerCase();
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.location_on_outlined,
                              color: primary,
                              size: 18,
                            ),
                          ),
                          title: Text(
                            item.area,
                            style: AppTextStyles.bodyMediumSemibold(
                              color: textColor,
                            ),
                          ),
                          subtitle: Text(
                            item.city,
                            style: AppTextStyles.bodySmallRegular(
                              color: textColor.withValues(alpha: 0.55),
                            ),
                          ),
                          trailing: isCurrent
                              ? Icon(Icons.check_rounded, color: primary)
                              : null,
                          onTap: () => Navigator.of(context).pop(item),
                        );
                      }),

                    // ── "Other (Area not listed)" option ────────────────────
                    if (canShowOther) ...[
                      if (matches.isNotEmpty)
                        Divider(
                          height: 16,
                          color: textColor.withValues(alpha: 0.08),
                        ),
                      if (!_enteringOther)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: surfaceColor,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: textColor.withValues(alpha: 0.12),
                              ),
                            ),
                            child: Icon(
                              Icons.add_location_alt_outlined,
                              color: primary,
                              size: 18,
                            ),
                          ),
                          title: Text(
                            'Other (Area not listed)',
                            style: AppTextStyles.bodyMediumSemibold(
                              color: primary,
                            ),
                          ),
                          subtitle: Text(
                            'Enter another area in $_selectedCity',
                            style: AppTextStyles.bodySmallRegular(
                              color: textColor.withValues(alpha: 0.55),
                            ),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: primary,
                            size: 20,
                          ),
                          onTap: _startOtherEntry,
                        )
                      else
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: surfaceColor,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: primary.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Enter area in $_selectedCity',
                                style: AppTextStyles.bodySmallSemibold(
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _otherAreaCtrl,
                                autofocus: true,
                                textCapitalization: TextCapitalization.words,
                                onChanged: (_) {
                                  if (_otherError != null) {
                                    setState(() => _otherError = null);
                                  }
                                },
                                onSubmitted: (_) => _submitOtherArea(),
                                style: AppTextStyles.bodyMediumRegular(
                                  color: textColor,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'e.g. Kpeyegi, Lugbe FHA…',
                                  hintStyle: AppTextStyles.bodySmallRegular(
                                    color: textColor.withValues(alpha: 0.4),
                                  ),
                                  errorText: _otherError,
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => setState(() {
                                        _enteringOther = false;
                                        _otherError = null;
                                      }),
                                      style: OutlinedButton.styleFrom(
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        'Cancel',
                                        style: AppTextStyles.bodySmallSemibold(
                                          color: textColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: _submitOtherArea,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: primary,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        'Use Area',
                                        style: AppTextStyles.bodySmallBold(
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
