import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/auth_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const ProviderScope(child: ArzuAiStudioApp()));
}

class ArzuAiStudioApp extends ConsumerWidget {
  const ArzuAiStudioApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final themeColors = ref.watch(currentThemeProvider);
    final base = themeColors.toMaterial();

    final theme = base.copyWith(
      textTheme: GoogleFonts.interTextTheme(base.textTheme),
    );

    return MaterialApp(
      title: 'ARZU AI Studio',
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: authState.when(
        loading: () => _SplashScreen(bg: themeColors.bg),
        error: (_, __) => const AuthScreen(),
        data: (user) =>
            user != null ? const HomeScreen() : const AuthScreen(),
      ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  final Color bg;
  const _SplashScreen({required this.bg});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF4285F4),
          strokeWidth: 2.5,
        ),
      ),
    );
  }
}
