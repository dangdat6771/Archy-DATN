import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/topic_provider.dart';
import 'providers/progress_provider.dart';
import 'providers/pathway_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/change_password_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'widgets/global_ai_vocab_overlay.dart';
import 'services/smooth_audio_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SmoothAudioService.ensureGlobalAudioContext();
  runApp(const ArchyApp());
}

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class ArchyApp extends StatelessWidget {
  const ArchyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider()..checkAuthStatus(),
        ),
        ChangeNotifierProvider(
          create: (_) => TopicProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => ProgressProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => PathwayProvider(),
        ),
      ],
      child: MaterialApp(
        navigatorKey: appNavigatorKey,
        title: 'Archy',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        builder: (context, child) {
          if (child == null) return const SizedBox.shrink();
          return GlobalAiVocabOverlay(
            navigatorKey: appNavigatorKey,
            child: child,
          );
        },
        home: const AuthGate(),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.status == AuthStatus.unauthenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        appNavigatorKey.currentState?.popUntil((route) => route.isFirst);
      });
    }

    switch (auth.status) {
      case AuthStatus.loading:
      case AuthStatus.initial:
        return const Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppTheme.primary,
                ),
                SizedBox(height: 16),
                Text(
                  'Đang khởi động Archy...',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        );
      case AuthStatus.mustChangePassword:
        return const ChangePasswordScreen();
      case AuthStatus.authenticated:
        return const MainNavigationScreen();
      case AuthStatus.unauthenticated:
        return const LoginScreen();
    }
  }
}
