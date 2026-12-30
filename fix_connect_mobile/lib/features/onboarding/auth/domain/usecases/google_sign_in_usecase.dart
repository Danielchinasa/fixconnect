import 'package:equatable/equatable.dart';
import 'package:fix_connect_mobile/core/errors/exceptions.dart';
import 'package:fix_connect_mobile/core/errors/failures.dart';
import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/core/usecases/usecase.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/data/services/google_auth_service.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/entities/google_auth_result.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/repositories/auth_repository.dart';

/// Orchestrates native Google Sign-In and exchanges the resulting ID token
/// with `POST /api/v1/auth/google`.
///
/// Returns `Ok(null)` when the user dismisses the Google sign-in sheet.
class GoogleSignInUseCase
    implements UseCase<GoogleAuthResult?, GoogleSignInParams> {
  const GoogleSignInUseCase(this._googleAuthService, this._repository);

  final GoogleAuthService _googleAuthService;
  final AuthRepository _repository;

  @override
  Future<Result<GoogleAuthResult?>> call(GoogleSignInParams params) async {
    final GoogleAuthCredentials? credentials;
    try {
      credentials = await _googleAuthService.signIn();
    } on ServerException catch (e) {
      return Err(ServerFailure(e.message, statusCode: e.statusCode));
    } catch (_) {
      return const Err(
        ServerFailure('Google Sign-In failed. Please try again.'),
      );
    }

    if (credentials == null) {
      return const Ok(null);
    }

    return _repository.signInWithGoogle(
      idToken: credentials.idToken,
      role: params.role,
    );
  }
}

class GoogleSignInParams extends Equatable {
  const GoogleSignInParams({required this.role});

  final String role;

  @override
  List<Object?> get props => [role];
}
