import 'package:dio/dio.dart';
import 'package:fix_connect_mobile/core/constants/api_constants.dart';
import 'package:fix_connect_mobile/core/errors/exceptions.dart';
import 'package:fix_connect_mobile/core/network/api_client.dart';
import 'package:fix_connect_mobile/features/earnings/data/models/earnings_models.dart';
import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';

abstract interface class ArtisansRemoteDataSource {
  /// Returns the list of featured artisans from [ApiConstants.featuredArtisans].
  Future<List<ArtisanModel>> getFeatured();

  /// Returns the full artisan profile for [id] from GET /artisans/:id.
  Future<ArtisanModel> getById(String id);

  /// Returns the authenticated artisan's own profile from GET /artisans/me.
  Future<ArtisanModel> getMyProfile();

  /// Updates the authenticated artisan's profile via PATCH /artisans.
  Future<ArtisanModel> updateMyProfile(Map<String, dynamic> data);

  /// Replaces the authenticated artisan's categories via PUT /artisans/categories.
  Future<void> updateMyCategories(List<String> categoryIds);

  /// Returns artisans that belong to the given [categoryId] via GET /artisans?categoryId=.
  Future<List<ArtisanModel>> getByCategory(String categoryId);

  /// Returns all artisans via GET /artisans.
  Future<List<ArtisanModel>> getAll();

  /// Returns server-computed earnings via GET /artisans/earnings.
  Future<ArtisanEarnings> getEarnings();

  /// Returns saved payout bank account via GET /artisans/payout-account.
  Future<PayoutBankAccount> getPayoutAccount();

  /// Saves/updates payout bank account via PUT /artisans/payout-account.
  Future<PayoutBankAccount> upsertPayoutAccount({
    required String bankName,
    required String accountNumber,
    required String accountName,
    String? bankCode,
  });

  /// Resolves a bank account holder name via GET /payments/resolve-account.
  Future<String> resolveBankAccount({
    required String bankCode,
    required String accountNumber,
  });

  /// Lists withdrawal history via GET /artisans/withdrawals.
  Future<List<WithdrawalRecord>> getWithdrawals();

  /// Requests a withdrawal via POST /artisans/withdrawals.
  Future<WithdrawalRecord> requestWithdrawal(double amount);

  /// Submits KYC documents via POST /artisans/kyc (multipart/form-data).
  Future<Map<String, dynamic>> submitKyc({
    required String idType,
    required String idPhotoPath,
    required String selfiePhotoPath,
  });

  /// Uploads a portfolio work sample via POST /artisans/work-samples.
  Future<WorkSampleItem> addWorkSample({
    required String imagePath,
    String? caption,
  });

  /// Deletes a portfolio work sample via DELETE /artisans/work-samples/:sampleId.
  Future<void> removeWorkSample(String sampleId);
}

class ArtisansRemoteDataSourceImpl implements ArtisansRemoteDataSource {
  const ArtisansRemoteDataSourceImpl(this._api);

  final ApiClient _api;

  @override
  Future<List<ArtisanModel>> getFeatured() async {
    final response = await _api.get<dynamic>(ApiConstants.featuredArtisans);

    final body = response.data;
    if (body == null) return [];

    List<dynamic> items;
    if (body is List) {
      items = body;
    } else if (body is Map<String, dynamic>) {
      // Handle paginated envelope: { data: [...] } or { artisans: [...] }
      final inner = body['data'] ?? body['artisans'];
      if (inner is List) {
        items = inner;
      } else {
        throw const ServerException(
          message: 'Unexpected featured artisans response shape',
        );
      }
    } else {
      throw const ServerException(
        message: 'Unexpected featured artisans response type',
      );
    }

    return items
        .whereType<Map<String, dynamic>>()
        .map(ArtisanModel.fromJson)
        .toList();
  }

  @override
  Future<ArtisanModel> getById(String id) async {
    final response = await _api.get<Map<String, dynamic>>(
      '${ApiConstants.artisans}/$id',
    );
    final data = response.data;
    if (data == null) {
      throw const ServerException(message: 'Artisan not found');
    }
    return ArtisanModel.fromJson(data);
  }

  @override
  Future<ArtisanModel> getMyProfile() async {
    final response = await _api.get<Map<String, dynamic>>(
      '${ApiConstants.artisans}/me',
    );
    final data = response.data;
    if (data == null) throw const ServerException(message: 'Profile not found');
    return ArtisanModel.fromJson(data);
  }

  @override
  Future<ArtisanModel> updateMyProfile(Map<String, dynamic> data) async {
    final response = await _api.patch<Map<String, dynamic>>(
      ApiConstants.artisans,
      data: data,
    );
    final body = response.data;
    if (body == null) throw const ServerException(message: 'Empty response');
    return ArtisanModel.fromJson(body);
  }

  @override
  Future<void> updateMyCategories(List<String> categoryIds) async {
    await _api.put<dynamic>(
      ApiConstants.artisanCategories,
      data: {'categoryIds': categoryIds},
    );
  }

  @override
  Future<List<ArtisanModel>> getByCategory(String categoryId) async {
    final response = await _api.get<dynamic>(
      ApiConstants.artisans,
      queryParameters: {'categoryId': categoryId},
    );
    return _parseArtisansList(response.data);
  }

  @override
  Future<List<ArtisanModel>> getAll() async {
    final response = await _api.get<dynamic>(ApiConstants.artisans);
    return _parseArtisansList(response.data);
  }

  @override
  Future<ArtisanEarnings> getEarnings() async {
    final response = await _api.get<Map<String, dynamic>>(
      ApiConstants.artisanEarnings,
    );
    final data = response.data;
    if (data == null) throw const ServerException(message: 'Empty response');
    return ArtisanEarnings.fromJson(data);
  }

  @override
  Future<PayoutBankAccount> getPayoutAccount() async {
    final response = await _api.get<Map<String, dynamic>>(
      ApiConstants.artisanPayoutAccount,
    );
    final data = response.data;
    if (data == null) {
      return const PayoutBankAccount(
        bankName: '',
        bankCode: null,
        accountNumber: '',
        accountName: '',
      );
    }
    return PayoutBankAccount.fromJson(data);
  }

  @override
  Future<PayoutBankAccount> upsertPayoutAccount({
    required String bankName,
    required String accountNumber,
    required String accountName,
    String? bankCode,
  }) async {
    final response = await _api.put<Map<String, dynamic>>(
      ApiConstants.artisanPayoutAccount,
      data: {
        'bankName': bankName,
        'accountNumber': accountNumber,
        'accountName': accountName,
        if (bankCode != null && bankCode.isNotEmpty) 'bankCode': bankCode,
      },
    );
    final data = response.data;
    if (data == null) throw const ServerException(message: 'Empty response');
    return PayoutBankAccount.fromJson(data);
  }

  @override
  Future<String> resolveBankAccount({
    required String bankCode,
    required String accountNumber,
  }) async {
    final response = await _api.get<Map<String, dynamic>>(
      ApiConstants.resolveAccount,
      queryParameters: {
        'bankCode': bankCode,
        'accountNumber': accountNumber,
      },
    );
    final body = response.data;
    final nested = body?['data'] is Map
        ? Map<String, dynamic>.from(body!['data'] as Map)
        : null;
    final name =
        (body?['accountName'] ??
                body?['account_name'] ??
                nested?['accountName'] ??
                nested?['account_name'] ??
                '')
            .toString()
            .trim();
    if (name.isEmpty) {
      final serverMsg = (body?['message'] ?? nested?['message'])?.toString();
      throw ServerException(
        message: (serverMsg != null && serverMsg.isNotEmpty)
            ? serverMsg
            : 'Could not resolve account name. Please check the bank and account number.',
      );
    }
    return name;
  }

  @override
  Future<List<WithdrawalRecord>> getWithdrawals() async {
    final response = await _api.get<dynamic>(ApiConstants.artisanWithdrawals);
    final body = response.data;
    if (body is! List) return const [];
    return body
        .whereType<Map<String, dynamic>>()
        .map(WithdrawalRecord.fromJson)
        .toList();
  }

  @override
  Future<WithdrawalRecord> requestWithdrawal(double amount) async {
    final response = await _api.post<Map<String, dynamic>>(
      ApiConstants.artisanWithdrawals,
      data: {'amount': amount},
    );
    final data = response.data;
    if (data == null) throw const ServerException(message: 'Empty response');
    return WithdrawalRecord.fromJson(data);
  }

  @override
  Future<Map<String, dynamic>> submitKyc({
    required String idType,
    required String idPhotoPath,
    required String selfiePhotoPath,
  }) async {
    final formData = FormData.fromMap({
      'idType': idType,
      'idPhoto': await MultipartFile.fromFile(idPhotoPath),
      'selfiePhoto': await MultipartFile.fromFile(selfiePhotoPath),
    });
    final response = await _api.post<Map<String, dynamic>>(
      ApiConstants.artisanKyc,
      data: formData,
    );
    return response.data ?? const {};
  }

  @override
  Future<WorkSampleItem> addWorkSample({
    required String imagePath,
    String? caption,
  }) async {
    final formData = FormData.fromMap({
      'image': await MultipartFile.fromFile(imagePath),
      if (caption != null && caption.trim().isNotEmpty)
        'caption': caption.trim(),
    });
    final response = await _api.post<Map<String, dynamic>>(
      ApiConstants.artisanWorkSamples,
      data: formData,
    );
    final data = response.data;
    if (data == null) throw const ServerException(message: 'Empty response');
    return WorkSampleItem.fromJson(data);
  }

  @override
  Future<void> removeWorkSample(String sampleId) async {
    await _api.delete<dynamic>('${ApiConstants.artisanWorkSamples}/$sampleId');
  }

  List<ArtisanModel> _parseArtisansList(dynamic body) {
    if (body == null) return [];
    List<dynamic> items;
    if (body is List) {
      items = body;
    } else if (body is Map<String, dynamic>) {
      final inner = body['data'] ?? body['artisans'];
      items = inner is List ? inner : [];
    } else {
      return [];
    }
    return items
        .whereType<Map<String, dynamic>>()
        .map(ArtisanModel.fromJson)
        .toList();
  }
}
