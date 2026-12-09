import 'package:fix_connect_mobile/core/errors/exceptions.dart';
import 'package:fix_connect_mobile/core/errors/failures.dart';
import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/features/earnings/data/models/earnings_models.dart';
import 'package:fix_connect_mobile/features/home/data/datasources/artisans_remote_datasource.dart';
import 'package:fix_connect_mobile/features/home/data/datasources/home_local_cache.dart';
import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';
import 'package:fix_connect_mobile/features/home/domain/repositories/artisans_repository.dart';

class ArtisansRepositoryImpl implements ArtisansRepository {
  const ArtisansRepositoryImpl(this._remoteDataSource);

  final ArtisansRemoteDataSource _remoteDataSource;

  Future<Result<T>> _safeCall<T>(Future<T> Function() call) async {
    try {
      return Ok(await call());
    } on UnauthorizedException {
      return const Err(UnauthorizedFailure());
    } on ServerException catch (e) {
      return Err(ServerFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Err(NetworkFailure(e.message));
    } catch (e) {
      return Err(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Result<List<ArtisanModel>>> getFeatured() async {
    final result = await _safeCall(() => _remoteDataSource.getFeatured());
    switch (result) {
      case Ok(:final value):
        await HomeLocalCache.saveFeaturedArtisans(value);
        return result;
      case Err():
        final cached = await HomeLocalCache.getFeaturedArtisans();
        if (cached.isNotEmpty) return Ok(cached);
        return result;
    }
  }

  @override
  Future<Result<ArtisanModel>> getById(String id) =>
      _safeCall(() => _remoteDataSource.getById(id));

  @override
  Future<Result<ArtisanModel>> getMyProfile() =>
      _safeCall(() => _remoteDataSource.getMyProfile());

  @override
  Future<Result<ArtisanModel>> updateMyProfile(Map<String, dynamic> data) =>
      _safeCall(() => _remoteDataSource.updateMyProfile(data));

  @override
  Future<Result<void>> updateMyCategories(List<String> categoryIds) =>
      _safeCall(() => _remoteDataSource.updateMyCategories(categoryIds));

  @override
  Future<Result<List<ArtisanModel>>> getByCategory(String categoryId) =>
      _safeCall(() => _remoteDataSource.getByCategory(categoryId));

  @override
  Future<Result<List<ArtisanModel>>> getAll() =>
      _safeCall(() => _remoteDataSource.getAll());

  @override
  Future<Result<ArtisanEarnings>> getEarnings() =>
      _safeCall(() => _remoteDataSource.getEarnings());

  @override
  Future<Result<PayoutBankAccount>> getPayoutAccount() =>
      _safeCall(() => _remoteDataSource.getPayoutAccount());

  @override
  Future<Result<PayoutBankAccount>> upsertPayoutAccount({
    required String bankName,
    required String accountNumber,
    required String accountName,
    String? bankCode,
  }) => _safeCall(
    () => _remoteDataSource.upsertPayoutAccount(
      bankName: bankName,
      accountNumber: accountNumber,
      accountName: accountName,
      bankCode: bankCode,
    ),
  );

  @override
  Future<Result<String>> resolveBankAccount({
    required String bankCode,
    required String accountNumber,
  }) => _safeCall(
    () => _remoteDataSource.resolveBankAccount(
      bankCode: bankCode,
      accountNumber: accountNumber,
    ),
  );

  @override
  Future<Result<List<WithdrawalRecord>>> getWithdrawals() =>
      _safeCall(() => _remoteDataSource.getWithdrawals());

  @override
  Future<Result<WithdrawalRecord>> requestWithdrawal(double amount) =>
      _safeCall(() => _remoteDataSource.requestWithdrawal(amount));

  @override
  Future<Result<Map<String, dynamic>>> submitKyc({
    required String idType,
    required String idPhotoPath,
    required String selfiePhotoPath,
  }) => _safeCall(
    () => _remoteDataSource.submitKyc(
      idType: idType,
      idPhotoPath: idPhotoPath,
      selfiePhotoPath: selfiePhotoPath,
    ),
  );

  @override
  Future<Result<WorkSampleItem>> addWorkSample({
    required String imagePath,
    String? caption,
  }) => _safeCall(
    () => _remoteDataSource.addWorkSample(
      imagePath: imagePath,
      caption: caption,
    ),
  );

  @override
  Future<Result<void>> removeWorkSample(String sampleId) =>
      _safeCall(() => _remoteDataSource.removeWorkSample(sampleId));
}
