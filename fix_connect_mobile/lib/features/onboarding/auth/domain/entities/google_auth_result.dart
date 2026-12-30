import 'package:equatable/equatable.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/entities/user_entity.dart';

/// Result returned after exchanging a Google ID token with the backend.
class GoogleAuthResult extends Equatable {
  const GoogleAuthResult({required this.user, this.isNewUser = false});

  final UserEntity user;

  /// True when the backend created a brand-new account for this Google user
  /// (used on the Artisan app to route newly registered artisans into profile setup).
  final bool isNewUser;

  @override
  List<Object?> get props => [user, isNewUser];
}
