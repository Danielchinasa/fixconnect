import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/features/earnings/data/models/earnings_models.dart';
import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';

abstract interface class ArtisansRepository {
  Future<Result<List<ArtisanModel>>> getFeatured();
  Future<Result<ArtisanModel>> getById(String id);
  Future<Result<ArtisanModel>> getMyProfile();
  Future<Result<ArtisanModel>> updateMyProfile(Map<String, dynamic> data);
  Future<Result<void>> updateMyCategories(List<String> categoryIds);
  Future<Result<List<ArtisanModel>>> getByCategory(String categoryId);
  Future<Result<List<ArtisanModel>>> getAll();
  Future<Result<ArtisanEarnings>> getEarnings();
  Future<Result<PayoutBankAccount>> getPayoutAccount();
  Future<Result<PayoutBankAccount>> upsertPayoutAccount({
    required String bankName,
    required String accountNumber,
    required String accountName,
    String? bankCode,
  });
  Future<Result<String>> resolveBankAccount({
    required String bankCode,
    required String accountNumber,
  });
  Future<Result<List<WithdrawalRecord>>> getWithdrawals();
  Future<Result<WithdrawalRecord>> requestWithdrawal(double amount);
  Future<Result<Map<String, dynamic>>> submitKyc({
    required String idType,
    required String idPhotoPath,
    required String selfiePhotoPath,
  });
  Future<Result<WorkSampleItem>> addWorkSample({
    required String imagePath,
    String? caption,
  });
  Future<Result<void>> removeWorkSample(String sampleId);
}
