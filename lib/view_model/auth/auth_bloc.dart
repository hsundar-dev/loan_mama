import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../model/auth/auth_repository.dart';

// Events
abstract class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

class AppStarted extends AuthEvent {}

class SendOtpToPhone extends AuthEvent {
  final String phoneNumber;
  const SendOtpToPhone(this.phoneNumber);
  @override
  List<Object?> get props => [phoneNumber];
}

class VerifyOtp extends AuthEvent {
  final String otp;
  final String verificationId;
  const VerifyOtp({required this.otp, required this.verificationId});
  @override
  List<Object?> get props => [otp, verificationId];
}

class CompleteOnboarding extends AuthEvent {}

class AuthLogoutRequested extends AuthEvent {}

// Internal events to handle Stream/Callback implementations
class _AuthCodeSent extends AuthEvent {
  final String verificationId;
  final int? resendToken;
  const _AuthCodeSent({required this.verificationId, this.resendToken});
  @override
  List<Object?> get props => [verificationId, resendToken];
}

class _AuthVerificationFailed extends AuthEvent {
  final String message;
  const _AuthVerificationFailed(this.message);
  @override
  List<Object?> get props => [message];
}

class _AuthCredentialCompleted extends AuthEvent {
  final PhoneAuthCredential credential;
  const _AuthCredentialCompleted(this.credential);
  @override
  List<Object?> get props => [credential];
}

// States
abstract class AuthState extends Equatable {
  const AuthState();
  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class AuthAuthenticated extends AuthState {
  final User user;
  const AuthAuthenticated(this.user);
  @override
  List<Object?> get props => [user];
}

class AuthOnboardingRequired extends AuthState {
  final User user;
  const AuthOnboardingRequired(this.user);
  @override
  List<Object?> get props => [user];
}

class AuthUnauthenticated extends AuthState {}

class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);
  @override
  List<Object?> get props => [message];
}

class OtpSentState extends AuthState {
  final String verificationId;
  final int? resendToken;
  const OtpSentState({required this.verificationId, this.resendToken});
  @override
  List<Object?> get props => [verificationId, resendToken];
}

// Bloc
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _authRepository;
  String? _currentPhoneNumber;

  AuthBloc({required AuthRepository authRepository})
    : _authRepository = authRepository,
      super(AuthInitial()) {
    on<AppStarted>(_onAppStarted);
    on<SendOtpToPhone>(_onSendOtpToPhone);
    on<VerifyOtp>(_onVerifyOtp);
    on<CompleteOnboarding>(_onCompleteOnboarding);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<_AuthCodeSent>(_onCodeSent);
    on<_AuthVerificationFailed>(_onVerificationFailed);
    on<_AuthCredentialCompleted>(_onCredentialCompleted);
  }

  Future<void> _onAppStarted(AppStarted event, Emitter<AuthState> emit) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      emit(AuthAuthenticated(user));
    } else {
      emit(AuthUnauthenticated());
    }
  }

  Future<void> _onSendOtpToPhone(
    SendOtpToPhone event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    _currentPhoneNumber = event.phoneNumber;

    // MOCK LOGIC
    if (event.phoneNumber == '+911234567891' ||
        event.phoneNumber == '+919876543219') {
      await Future.delayed(const Duration(seconds: 1));
      add(const _AuthCodeSent(verificationId: 'mock_verification_id'));
      return;
    }

    try {
      await _authRepository.verifyPhoneNumber(
        phoneNumber: event.phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) {
          add(_AuthCredentialCompleted(credential));
        },
        verificationFailed: (FirebaseAuthException e) {
          add(_AuthVerificationFailed(e.message ?? 'Verification Failed'));
        },
        codeSent: (String verificationId, int? resendToken) {
          add(
            _AuthCodeSent(
              verificationId: verificationId,
              resendToken: resendToken,
            ),
          );
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          // Auto-retrieval timeout logic if needed
        },
      );
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onCodeSent(_AuthCodeSent event, Emitter<AuthState> emit) async {
    emit(
      OtpSentState(
        verificationId: event.verificationId,
        resendToken: event.resendToken,
      ),
    );
  }

  Future<void> _onVerificationFailed(
    _AuthVerificationFailed event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthError(event.message));
  }

  Future<void> _onCredentialCompleted(
    _AuthCredentialCompleted event,
    Emitter<AuthState> emit,
  ) async {
    // If verification is auto-completed, sign in
    try {
      final userCredential = await _authRepository.signInWithCredential(
        event.credential,
      );
      final user = userCredential.user;
      if (user != null) {
        if (userCredential.additionalUserInfo?.isNewUser == true) {
          emit(AuthOnboardingRequired(user));
        } else {
          emit(AuthAuthenticated(user));
        }
      } else {
        emit(const AuthError("Authentication failed"));
      }
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onVerifyOtp(VerifyOtp event, Emitter<AuthState> emit) async {
    emit(AuthLoading());

    // MOCK LOGIC
    if (event.verificationId == 'mock_verification_id') {
      try {
        final userCredential = await _authRepository.signInAnonymously();
        final user = userCredential.user;
        if (user != null) {
          if (_currentPhoneNumber == '+911234567891') {
            emit(AuthOnboardingRequired(user));
          } else {
            emit(AuthAuthenticated(user));
          }
        } else {
          emit(const AuthError("Mock Authentication failed"));
        }
      } catch (e) {
        emit(AuthError("Mock Error: ${e.toString()}"));
      }
      return;
    }

    try {
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: event.verificationId,
        smsCode: event.otp,
      );
      final userCredential = await _authRepository.signInWithCredential(
        credential,
      );
      final user = userCredential.user;
      if (user != null) {
        if (userCredential.additionalUserInfo?.isNewUser == true) {
          emit(AuthOnboardingRequired(user));
        } else {
          emit(AuthAuthenticated(user));
        }
      } else {
        emit(const AuthError("Authentication failed"));
      }
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onCompleteOnboarding(
    CompleteOnboarding event,
    Emitter<AuthState> emit,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      emit(AuthAuthenticated(user));
    } else {
      emit(AuthUnauthenticated());
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _authRepository.signOut();
    emit(AuthUnauthenticated());
  }
}
