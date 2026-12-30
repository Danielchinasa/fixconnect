import 'dart:async';

import 'package:fix_connect_mobile/core/errors/failures.dart';
import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/core/utils/screen_util.dart';
import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';
import 'package:fix_connect_mobile/features/home/data/models/service_category_model.dart';
import 'package:fix_connect_mobile/features/home/domain/repositories/artisans_repository.dart';
import 'package:fix_connect_mobile/features/home/domain/repositories/services_repository.dart';
import 'package:fix_connect_mobile/features/home/presentation/cubit/my_artisan_profile_cubit.dart';
import 'package:fix_connect_mobile/features/home/presentation/cubit/services_cubit.dart';
import 'package:fix_connect_mobile/features/home/presentation/pages/manage_artisan_categories_sheet.dart';
import 'package:fix_connect_mobile/features/home/presentation/pages/services_all_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordedCall {
  final int page;
  final int limit;
  final String? search;
  const _RecordedCall(this.page, this.limit, this.search);
}

class _PaginatedFakeServicesRepository implements ServicesRepository {
  _PaginatedFakeServicesRepository(
    this.allItems, {
    this.failOnPage,
    this.delayCompleter,
  });

  final List<ServiceCategoryModel> allItems;
  final int? failOnPage;
  final Completer<void>? delayCompleter;
  final List<_RecordedCall> calls = [];

  @override
  Future<Result<PaginatedServices>> getCategories({
    int page = 1,
    int limit = 20,
    String? search,
  }) async {
    calls.add(_RecordedCall(page, limit, search));
    if (delayCompleter != null && page > 1) {
      await delayCompleter!.future;
    }
    if (failOnPage != null && page == failOnPage) {
      return const Err(NetworkFailure('No internet'));
    }

    final q = search?.trim().toLowerCase() ?? '';
    final filtered = q.isEmpty
        ? allItems
        : allItems
              .where(
                (c) =>
                    c.name.toLowerCase().contains(q) ||
                    (c.description?.toLowerCase().contains(q) ?? false),
              )
              .toList();

    final start = (page - 1) * limit;
    final slice = start >= filtered.length
        ? <ServiceCategoryModel>[]
        : filtered.skip(start).take(limit).toList();
    final totalPages = filtered.isEmpty
        ? 1
        : ((filtered.length + limit - 1) ~/ limit);

    return Ok(
      PaginatedServices(
        items: slice,
        total: filtered.length,
        page: page,
        limit: limit,
        totalPages: totalPages,
        hasNextPage: page < totalPages,
        hasPreviousPage: page > 1,
      ),
    );
  }
}

class _FakeArtisansRepository implements ArtisansRepository {
  _FakeArtisansRepository(this.profile);
  final ArtisanModel profile;
  List<String>? updatedIds;

  @override
  Future<Result<ArtisanModel>> getMyProfile() async => Ok(profile);

  @override
  Future<Result<void>> updateMyCategories(List<String> categoryIds) async {
    updatedIds = List<String>.from(categoryIds);
    return const Ok(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

List<ServiceCategoryModel> _buildCategories(int count) {
  return List.generate(
    count,
    (i) => ServiceCategoryModel(
      id: 'cat-${i + 1}',
      name: i == count - 1
          ? 'Special Solar Installation'
          : 'Service ${i + 1}',
      description: 'Description for service ${i + 1}',
      artisanCount: i + 1,
    ),
  );
}

void main() {
  group('PaginatedServices.fromJson', () {
    test('parses backend { data, meta } paginated envelope', () {
      final parsed = PaginatedServices.fromJson({
        'data': [
          {
            'id': 'c1',
            'name': 'Hair',
            'iconSvg': '<svg/>',
            'description': 'Hair styling',
            'artisanCount': 3,
          },
          {
            'id': 'c2',
            'name': 'Plumbing',
            'description': 'Pipe repairs',
            'artisanCount': 7,
          },
        ],
        'meta': {
          'total': 34,
          'page': 1,
          'limit': 20,
          'totalPages': 2,
          'hasNextPage': true,
          'hasPreviousPage': false,
        },
      });

      expect(parsed.items.length, 2);
      expect(parsed.items.first.name, 'Hair');
      expect(parsed.items.first.artisanCount, 3);
      expect(parsed.total, 34);
      expect(parsed.page, 1);
      expect(parsed.limit, 20);
      expect(parsed.totalPages, 2);
      expect(parsed.hasNextPage, isTrue);
      expect(parsed.hasPreviousPage, isFalse);
    });

    test('falls back cleanly for legacy flat List response', () {
      final parsed = PaginatedServices.fromJson([
        {'id': 'c1', 'name': 'Electrical'},
        {'id': 'c2', 'name': 'Cleaning'},
      ]);

      expect(parsed.items.length, 2);
      expect(parsed.total, 2);
      expect(parsed.page, 1);
      expect(parsed.hasNextPage, isFalse);
      expect(parsed.hasPreviousPage, isFalse);
    });
  });

  group('ServicesCubit pagination', () {
    test('loads page 1 then appends page 2 via loadMore()', () async {
      final repo = _PaginatedFakeServicesRepository(_buildCategories(34));
      final cubit = ServicesCubit(repo);

      await cubit.load();
      expect(cubit.state, isA<ServicesLoaded>());
      final page1 = cubit.state as ServicesLoaded;
      expect(page1.categories.length, 20);
      expect(page1.total, 34);
      expect(page1.page, 1);
      expect(page1.hasNextPage, isTrue);
      expect(repo.calls.last.page, 1);
      expect(repo.calls.last.limit, 20);

      await cubit.loadMore();
      final page2 = cubit.state as ServicesLoaded;
      expect(page2.categories.length, 34);
      expect(page2.page, 2);
      expect(page2.hasNextPage, isFalse);
      expect(page2.categories.last.name, 'Special Solar Installation');

      // Further loadMore calls are ignored when hasNextPage is false
      final callCountBefore = repo.calls.length;
      await cubit.loadMore();
      expect(repo.calls.length, callCountBefore);

      await cubit.close();
    });

    test('guards concurrent loadMore calls while in flight', () async {
      final gate = Completer<void>();
      final repo = _PaginatedFakeServicesRepository(
        _buildCategories(30),
        delayCompleter: gate,
      );
      final cubit = ServicesCubit(repo);
      await cubit.load();

      final f1 = cubit.loadMore();
      final f2 = cubit.loadMore();
      expect((cubit.state as ServicesLoaded).isLoadingMore, isTrue);

      gate.complete();
      await Future.wait([f1, f2]);

      expect(repo.calls.where((c) => c.page == 2).length, 1);
      expect((cubit.state as ServicesLoaded).categories.length, 30);
      expect((cubit.state as ServicesLoaded).isLoadingMore, isFalse);

      await cubit.close();
    });

    test('preserves page 1 items and exposes loadMoreError on failure', () async {
      final repo = _PaginatedFakeServicesRepository(
        _buildCategories(30),
        failOnPage: 2,
      );
      final cubit = ServicesCubit(repo);
      await cubit.load();
      await cubit.loadMore();

      final s = cubit.state as ServicesLoaded;
      expect(s.categories.length, 20);
      expect(s.page, 1);
      expect(s.hasNextPage, isTrue);
      expect(s.isLoadingMore, isFalse);
      expect(s.loadMoreError, 'No internet');

      await cubit.close();
    });

    test('fetchPage searches server without mutating shared main state', () async {
      final repo = _PaginatedFakeServicesRepository(_buildCategories(34));
      final cubit = ServicesCubit(repo);
      await cubit.load();

      final searchRes = await cubit.fetchPage(page: 1, search: 'Solar');
      expect(searchRes, isA<Ok<PaginatedServices>>());
      final found = (searchRes as Ok<PaginatedServices>).value;
      expect(found.items.length, 1);
      expect(found.items.first.name, 'Special Solar Installation');

      // Shared cubit state still has page 1 (20 items) untouched
      final state = cubit.state as ServicesLoaded;
      expect(state.categories.length, 20);
      expect(state.total, 34);

      await cubit.close();
    });
  });

  group('ServicesAllPage pagination & server search', () {
    testWidgets(
      'displays total count, loads page 2 on Load more, and searches server-side',
      (tester) async {
        final repo = _PaginatedFakeServicesRepository(_buildCategories(25));
        final cubit = ServicesCubit(repo);
        await cubit.load();

        await tester.pumpWidget(
          MaterialApp(
            home: BlocProvider.value(
              value: cubit,
              child: Builder(
                builder: (context) {
                  ScreenUtil.init(context);
                  return const ServicesAllPage();
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('25 services found'), findsOneWidget);
        expect((cubit.state as ServicesLoaded).categories.length, 20);

        // Scroll down — infinite scroll automatically loads page 2 (items 21..25)
        final scrollable = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          find.text('Special Solar Installation'),
          400,
          scrollable: scrollable,
        );
        await tester.pumpAndSettle();

        expect((cubit.state as ServicesLoaded).categories.length, 25);
        expect(find.text('Special Solar Installation'), findsOneWidget);

        // Now test server-side search via ?search=
        await tester.enterText(find.byType(TextField), 'Solar');
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        expect(
          repo.calls.any((c) => c.search == 'Solar' && c.page == 1),
          isTrue,
        );
        expect(find.text('1 service found'), findsOneWidget);
        expect(find.text('Special Solar Installation'), findsOneWidget);

        await cubit.close();
      },
    );
  });

  group('ManageArtisanCategoriesSheet pagination', () {
    testWidgets('loads next page and lets artisan select a page-2 service', (
      tester,
    ) async {
      final items = _buildCategories(24);
      final repo = _PaginatedFakeServicesRepository(items);
      final servicesCubit = ServicesCubit(repo);
      await servicesCubit.load();

      final artisan = ArtisanModel(
        id: 'art-1',
        name: 'Ada Obi',
        specialty: 'Handyman',
        bio: 'Skilled artisan',
        rating: 4.8,
        reviews: 10,
        completedJobs: 15,
        location: 'Wuse, Abuja',
        startingPrice: '₦5,000',
        responseTime: 'Within 1 hour',
        isVerified: true,
        isOnline: true,
        categories: [items.first],
      );
      final profileRepo = _FakeArtisansRepository(artisan);
      final profileCubit = MyArtisanProfileCubit(profileRepo);

      await tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider.value(value: servicesCubit),
              BlocProvider.value(value: profileCubit),
            ],
            child: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return Scaffold(
                  body: ManageArtisanCategoriesSheet(artisan: artisan),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Scroll down to load page 2 and select the last item
      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Special Solar Installation'),
        300,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();

      expect(find.text('Special Solar Installation'), findsOneWidget);
      await tester.tap(find.text('Special Solar Installation'));
      await tester.pumpAndSettle();

      // Pinned Save button reflects both selected services
      expect(find.text('Save 2 Services'), findsOneWidget);

      // Tapping Save shows confirmation with the page-2 service's real name
      await tester.tap(find.text('Save 2 Services'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm Services'), findsOneWidget);
      expect(find.text('Special Solar Installation'), findsAtLeastNWidgets(1));

      await servicesCubit.close();
      await profileCubit.close();
    });
  });
}
