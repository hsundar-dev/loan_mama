import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'view_model/auth/auth_bloc.dart';
import 'model/auth/auth_repository.dart';
import 'view/auth/login_page.dart';
import 'view/dashboard/dashboard_page.dart';
import 'view/splash/splash_page.dart';
import 'view/onboarding/onboarding_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider(
      create: (context) => AuthRepository(),
      child: BlocProvider(
        create: (context) =>
            AuthBloc(authRepository: context.read<AuthRepository>())
              ..add(AppStarted()),
        child: MaterialApp(
          title: 'LoanMama',
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
            useMaterial3: true,
          ),
          home: const AppLanding(),
        ),
      ),
    );
  }
}

class AppLanding extends StatefulWidget {
  const AppLanding({super.key});

  @override
  State<AppLanding> createState() => _AppLandingState();
}

class _AppLandingState extends State<AppLanding> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    if (_showSplash) {
      return SplashPage(
        onSplashComplete: () {
          setState(() {
            _showSplash = false;
          });
        },
      );
    }
    return const AppView();
  }
}

class AppView extends StatelessWidget {
  const AppView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state is AuthAuthenticated) {
          return const DashboardPage();
        } else if (state is AuthOnboardingRequired) {
          return const OnboardingPage();
        }
        return const LoginPage();
      },
    );
  }
}
