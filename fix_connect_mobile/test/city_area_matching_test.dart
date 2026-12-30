import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/core/constants/nigerian_areas_catalog.dart';
import 'package:fix_connect_mobile/core/utils/screen_util.dart';
import 'package:fix_connect_mobile/core/widgets/city_area_picker_sheet.dart';
import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';
import 'package:fix_connect_mobile/features/home/data/models/home_filter.dart';
import 'package:fix_connect_mobile/features/home/presentation/widgets/filter_sheet.dart';
import 'package:fix_connect_mobile/features/home/utils/artisan_location_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ArtisanModel makeArtisan(String id, String name, String location) =>
      ArtisanModel(
        id: id,
        name: name,
        specialty: 'Plumber',
        rating: 4.8,
        startingPrice: '₦5,000',
        isVerified: true,
        isOnline: true,
        location: location,
      );

  group('ArtisanLocationHelper area-first matching', () {
    test('ranks Lugbe artisans above Kubwa and Mararaba when customer is in Lugbe, Abuja', () {
      final artisans = [
        makeArtisan('1', 'Kubwa Pro', 'Kubwa, Abuja'),
        makeArtisan('2', 'Lagos Pro', 'Ikeja, Lagos'),
        makeArtisan('3', 'Lugbe Pro', 'Lugbe, Abuja'),
        makeArtisan('4', 'Mararaba Pro', 'Mararaba, Abuja'),
        makeArtisan('5', 'Lugbe Estate Pro', 'Lugbe Phase 1, Abuja'),
      ];

      final filtered = ArtisanLocationHelper.filterByLocation(
        artisans,
        'Lugbe, Abuja',
      );

      expect(filtered.map((a) => a.name).toList(), [
        'Lugbe Pro',
        'Lugbe Estate Pro',
        'Kubwa Pro',
        'Mararaba Pro',
      ]);
      expect(
        ArtisanLocationHelper.isExactAreaMatch(filtered[0], 'Lugbe, Abuja'),
        isTrue,
      );
      expect(
        ArtisanLocationHelper.isExactAreaMatch(filtered[2], 'Lugbe, Abuja'),
        isFalse,
      );
    });

    test('matches all Abuja areas when customer selects city-only "Abuja"', () {
      final artisans = [
        makeArtisan('1', 'Kubwa Pro', 'Kubwa, Abuja'),
        makeArtisan('2', 'Lagos Pro', 'Lekki, Lagos'),
        makeArtisan('3', 'Lugbe Pro', 'Lugbe, Abuja'),
      ];

      final filtered = ArtisanLocationHelper.filterByLocation(
        artisans,
        'Abuja',
      );

      expect(filtered.map((a) => a.name).toList(), ['Kubwa Pro', 'Lugbe Pro']);
    });

    test('normalizes FCT / State suffixes in parseAreaAndCity', () {
      expect(
        ArtisanLocationHelper.parseAreaAndCity(
          'Lugbe, Federal Capital Territory, Nigeria',
        ),
        (area: 'lugbe', city: 'abuja'),
      );
      expect(
        ArtisanLocationHelper.parseAreaAndCity('Ikeja, Lagos State, Nigeria'),
        (area: 'ikeja', city: 'lagos'),
      );
    });
  });

  group('NigerianAreasCatalog (zero-cost local directory)', () {
    test('covers every supported city and finds Lugbe, Abuja instantaneously', () {
      for (final city in ArtisanLocationHelper.supportedCities) {
        expect(NigerianAreasCatalog.areasForCity(city), isNotEmpty);
      }

      final lugbe = NigerianAreasCatalog.search('lugbe', cityFilter: 'Abuja');
      expect(lugbe, hasLength(1));
      expect(lugbe.first.displayLabel, 'Lugbe, Abuja');
    });

    test('filters out unrelated cities when cityFilter is active', () {
      final ikejaInAbuja = NigerianAreasCatalog.search(
        'Ikeja',
        cityFilter: 'Abuja',
      );
      expect(ikejaInAbuja, isEmpty);

      final ikejaInLagos = NigerianAreasCatalog.search(
        'Ikeja',
        cityFilter: 'Lagos',
      );
      expect(ikejaInLagos.map((o) => o.displayLabel), contains('Ikeja, Lagos'));
    });
  });

  group('CityAreaPickerSheet widget', () {
    testWidgets(
      'returns standardized CityAreaOption from local catalog and prevents free-text trash',
      (tester) async {
        CityAreaOption? picked;

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () async {
                        picked = await showCityAreaPickerSheet(context);
                      },
                      child: const Text('Pick Area'),
                    ),
                  ),
                );
              },
            ),
          ),
        );

        await tester.tap(find.text('Pick Area'));
        await tester.pumpAndSettle();

        // Typing junk produces no selectable option
        await tester.enterText(find.byType(TextField), 'xyztrash123');
        await tester.pumpAndSettle();
        expect(find.text('No matching areas found'), findsOneWidget);

        // Typing Lugbe immediately returns Lugbe (Abuja) with zero API calls
        await tester.enterText(find.byType(TextField), 'Lugbe');
        await tester.pumpAndSettle();
        final lugbeTile = find.descendant(
          of: find.byType(ListTile),
          matching: find.text('Lugbe'),
        );
        expect(lugbeTile, findsOneWidget);

        await tester.tap(lugbeTile);
        await tester.pumpAndSettle();

        expect(picked?.displayLabel, 'Lugbe, Abuja');
        expect(picked?.area, 'Lugbe');
        expect(picked?.city, 'Abuja');
      },
    );

    testWidgets(
      'lockedCity hides other states, shows only Abuja areas, and supports Other custom area',
      (tester) async {
        CityAreaOption? picked;

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () async {
                        picked = await showCityAreaPickerSheet(
                          context,
                          lockedCity: 'Abuja',
                          allowOther: true,
                        );
                      },
                      child: const Text('Pick Abuja Area'),
                    ),
                  ),
                );
              },
            ),
          ),
        );

        await tester.tap(find.text('Pick Abuja Area'));
        await tester.pumpAndSettle();

        // Other states/cities are NOT shown when locked to Abuja
        expect(find.text('Lagos'), findsNothing);
        expect(find.text('Kano'), findsNothing);
        expect(find.text('Ikeja'), findsNothing);
        // Abuja areas are shown
        expect(find.text('Lugbe'), findsOneWidget);

        // Search for an unlisted Abuja area -> "Other (Area not listed)" is shown
        await tester.enterText(find.byType(TextField), 'Kpeyegi');
        await tester.pumpAndSettle();
        expect(find.text('Other (Area not listed)'), findsOneWidget);

        await tester.tap(find.text('Other (Area not listed)'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Use Area'));
        await tester.pumpAndSettle();

        expect(picked?.area, 'Kpeyegi');
        expect(picked?.city, 'Abuja');
        expect(picked?.displayLabel, 'Kpeyegi, Abuja');
      },
    );
  });

  group('FilterSheet city-scoped Area filter', () {
    testWidgets(
      'shows only Abuja areas when customer is in Abuja and applies chosen area to HomeFilter',
      (tester) async {
        HomeFilter? applied;

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return Scaffold(
                  body: FilterSheet(
                    filter: HomeFilter.empty,
                    primary: AppColors.cyprus,
                    categories: const ['Plumbing', 'Electrical'],
                    currentCity: 'Abuja',
                    onApply: (f) => applied = f,
                    onReset: () {},
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Area in Abuja'), findsOneWidget);
        expect(find.text('Lugbe'), findsOneWidget);
        expect(find.text('Wuse'), findsOneWidget);
        // Lagos areas are NOT shown for Abuja customers
        expect(find.text('Ikeja'), findsNothing);
        expect(find.text('Lekki Phase 1'), findsNothing);

        await tester.tap(find.text('Lugbe'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Apply Filters'));
        await tester.pumpAndSettle();

        expect(applied?.area, 'Lugbe');
        expect(applied?.isActive, isTrue);

        // Verify matchesAreaFilter matches Lugbe and excludes Kubwa
        final lugbePro = makeArtisan('1', 'Lugbe Pro', 'Lugbe, Abuja');
        final kubwaPro = makeArtisan('2', 'Kubwa Pro', 'Kubwa, Abuja');
        expect(
          ArtisanLocationHelper.matchesAreaFilter(lugbePro, applied?.area),
          isTrue,
        );
        expect(
          ArtisanLocationHelper.matchesAreaFilter(kubwaPro, applied?.area),
          isFalse,
        );
      },
    );

    testWidgets('shows Lagos areas when customer is in Lagos', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              ScreenUtil.init(context);
              return Scaffold(
                body: FilterSheet(
                  filter: HomeFilter.empty,
                  primary: AppColors.cyprus,
                  categories: const ['Plumbing'],
                  currentCity: 'Lagos',
                  onApply: (_) {},
                  onReset: () {},
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Area in Lagos'), findsOneWidget);
      expect(find.text('Ikeja'), findsOneWidget);
      expect(find.text('Lekki Phase 1'), findsOneWidget);
      expect(find.text('Lugbe'), findsNothing);
    });

    testWidgets(
      'caps Services chips at 6 with See all searchable picker to avoid overload',
      (tester) async {
        HomeFilter? applied;
        final services = [
          'Plumbing',
          'Electrical',
          'Carpentry',
          'Painting',
          'Cleaning',
          'AC Repair',
          'Hair Stylist',
          'Nail Tech',
          'Tailoring',
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return Scaffold(
                  body: FilterSheet(
                    filter: HomeFilter.empty,
                    primary: AppColors.cyprus,
                    categories: services,
                    currentCity: 'Abuja',
                    onApply: (f) => applied = f,
                    onReset: () {},
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Services'), findsOneWidget);
        expect(find.text('Category'), findsNothing);
        expect(find.text('See all (9)'), findsOneWidget);
        // First 6 visible; 7th+ hidden behind See all
        expect(find.text('Plumbing'), findsOneWidget);
        expect(find.text('Nail Tech'), findsNothing);

        // Open See all -> search & pick Nail Tech
        await tester.tap(find.text('See all (9)'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'Nail');
        await tester.pumpAndSettle();

        final nailTile = find.descendant(
          of: find.byType(ListTile),
          matching: find.text('Nail Tech'),
        );
        expect(nailTile, findsOneWidget);
        await tester.tap(nailTile);
        await tester.pumpAndSettle();

        // Selected service now surfaces as an active chip in FilterSheet
        expect(find.text('Nail Tech'), findsOneWidget);

        await tester.tap(find.text('Apply Filters'));
        await tester.pumpAndSettle();
        expect(applied?.category, 'Nail Tech');
      },
    );
  });
}
