import 'package:equatable/equatable.dart';
import 'package:fix_connect_mobile/core/errors/failures.dart';
import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/entities/user_entity.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/usecases/google_sign_in_usecase.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/usecases/login_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// ── Events ────────────────────────────────────────────────────────────────────

sealed class LoginEvent extends Equatable {
  const LoginEvent();

  @override
  List<Object?> get props => [];
}

final class LoginSubmitted extends LoginEvent {
  const LoginSubmitted({required this.email, required this.password});

  final String email;
  final String password;

  @override
  List<Object?> get props => [email];
}

final class LoginWithGoogleRequested extends LoginEvent {
  const LoginWithGoogleRequested({required this.role});

  final String role;

  @override
  List<Object?> get props => [role];
}

// ── States ────────────────────────────────────────────────────────────────────

sealed class LoginState extends Equatable {
  const LoginState();

  @override
  List<Object?> get props => [];
}

final class LoginInitial extends LoginState {
  const LoginInitial();
}

final class LoginLoading extends LoginState {
  const LoginLoading();
}

final class LoginGoogleLoading extends LoginState {
  const LoginGoogleLoading();
}

final class LoginSuccess extends LoginState {
  const LoginSuccess(this.user, {this.isNewUser = false});

  final UserEntity user;
  final bool isNewUser;

  @override
  List<Object?> get props => [user, isNewUser];
}

final class LoginFailure extends LoginState {
  const LoginFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

final class LoginEmailNotVerified extends LoginState {
  const LoginEmailNotVerified({required this.email, required this.message});

  final String email;
  final String message;

  @override
  List<Object?> get props => [email, message];
}

// ── BLoC ──────────────────────────────────────────────────────────────────────

/// Handles the login form submission.
///
/// On [LoginSuccess] the widget should call
/// `context.read<AuthCubit>().logIn(state.user)` to update the global
/// session state and trigger navigation.
class LoginBloc extends Bloc<LoginEvent, LoginState> {
  LoginBloc({
    required LoginUseCase loginUseCase,
    GoogleSignInUseCase? googleSignInUseCase,
  }) : _loginUseCase = loginUseCase,
       _googleSignInUseCase = googleSignInUseCase,
       super(const LoginInitial()) {
    on<LoginSubmitted>(_onSubmitted);
    on<LoginWithGoogleRequested>(_onGoogleRequested);
  }

  final LoginUseCase _loginUseCase;
  final GoogleSignInUseCase? _googleSignInUseCase;

  Future<void> _onSubmitted(
    LoginSubmitted event,
    Emitter<LoginState> emit,
  ) async {
    emit(const LoginLoading());
    final result = await _loginUseCase(
      LoginParams(email: event.email, password: event.password),
    );
    switch (result) {
      case Ok(:final value):
        emit(LoginSuccess(value));
      case Err(:final failure):
        if (failure is ServerFailure &&
            failure.statusCode == 401 &&
            failure.message.toLowerCase().contains('not verified')) {
          emit(
            LoginEmailNotVerified(email: event.email, message: failure.message),
          );
        } else {
          emit(LoginFailure(failure.message));
        }
    }
  }

  Future<void> _onGoogleRequested(
    LoginWithGoogleRequested event,
    Emitter<LoginState> emit,
  ) async {
    final useCase = _googleSignInUseCase;
    if (useCase == null) {
      emit(const LoginFailure('Google Sign-In is unavailable.'));
      return;
    }
    emit(const LoginGoogleLoading());
    final result = await useCase(GoogleSignInParams(role: event.role));
    switch (result) {
      case Ok(:final value):
        if (value == null) {
          emit(const LoginInitial());
        } else {
          emit(LoginSuccess(value.user, isNewUser: value.isNewUser));
        }
      case Err(:final failure):
        emit(LoginFailure(failure.message));
    }
  }
}
