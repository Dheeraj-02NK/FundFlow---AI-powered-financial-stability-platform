import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/colors.dart';
import 'core/theme/theme.dart';
import 'features/auth/presentation/auth_controller.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/dashboard/presentation/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: FlowFundApp(),
    ),
  );
}

class FlowFundApp extends ConsumerWidget {
  const FlowFundApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);

    return MaterialApp(
      title: 'FlowFund',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: _getAppHome(authState),
    );
  }

  Widget _getAppHome(AuthState state) {
    if (!state.isInitialized) {
      // Sleek dark splash screen
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.insights_rounded, color: AppColors.primaryAccent, size: 48),
              SizedBox(height: 16),
              CircularProgressIndicator(color: AppColors.primaryAccent),
            ],
          ),
        ),
      );
    }

    if (state.isAuthenticated) {
      return const HomeScreen();
    } else {
      return const LoginScreen();
    }
  }
}
