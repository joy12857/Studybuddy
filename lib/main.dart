import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

import 'providers/theme_provider.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/reset_password_screen.dart';
import 'services/notification_service.dart';
import 'services/profile_sync_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await NotificationService.instance.init();

  await Supabase.initialize(
    url: 'https://klfxswdtprujmapxfqjg.supabase.co',
    publishableKey: 'sb_publishable_6bwXXqJc0N-z-cS7l0_lKA_aT2wwwIf',
    authOptions: const FlutterAuthClientOptions(
      // PKCE flow + deep link detection handles email confirmation links
      authFlowType: AuthFlowType.pkce,
      detectSessionInUri: true,
    ),
  );

  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: const MyApp(),
    ),
  );
}

class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
      };
}

/// Constrains wide PC / 16:9 web viewports into a centered Android phone layout,
/// while letting actual mobile devices render natively edge-to-edge.
class AndroidPhoneViewportWrapper extends StatelessWidget {
  final Widget child;
  static const double mobileBreakpoint = 500.0;
  static const double androidWidth = 412.0;
  static const double maxAndroidHeight = 892.0;

  const AndroidPhoneViewportWrapper({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mq = MediaQuery.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= mobileBreakpoint) {
          return child;
        }

        final bezelPad = constraints.maxHeight > 700 ? 10.0 : 6.0;
        final outerMargin = constraints.maxHeight > 740 ? 28.0 : 12.0;
        final availWidth = (constraints.maxWidth - (bezelPad * 2) - 24)
            .clamp(320.0, androidWidth);
        final availHeight = (constraints.maxHeight - (bezelPad * 2) - outerMargin)
            .clamp(320.0, maxAndroidHeight);

        return Container(
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? const [Color(0xFF020617), Color(0xFF0F172A)]
                  : const [Color(0xFFE2E8F0), Color(0xFFCCFBF1)],
            ),
          ),
          alignment: Alignment.center,
          child: Container(
            padding: EdgeInsets.all(bezelPad),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(38),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFF1E293B),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.28),
                  blurRadius: 32,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: SizedBox(
                width: availWidth,
                height: availHeight,
                child: MediaQuery(
                  data: mq.copyWith(
                    size: Size(availWidth, availHeight),
                    padding: EdgeInsets.zero,
                    viewPadding: EdgeInsets.zero,
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'StudyBuddy',
      scrollBehavior: const AppScrollBehavior(),
      theme: ThemeProvider.lightTheme,
      darkTheme: ThemeProvider.darkTheme,
      themeMode: themeProvider.themeMode,
      builder: (context, child) {
        return AndroidPhoneViewportWrapper(
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const AuthGate(),
    );
  }
}


/// Checks for an active Supabase session and routes accordingly.
/// Handles password recovery link clicks directly.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  void initState() {
    super.initState();
    // Sync profile to local storage on app start if already logged in
    _syncOnStart();
  }

  Future<void> _syncOnStart() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      await ProfileSyncService.syncProfileToLocal(user);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = Supabase.instance.client.auth.currentSession;

    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final authState = snapshot.data;
        final event = authState?.event;

        // Check if the user clicked a password reset link in their email
        if (event == AuthChangeEvent.passwordRecovery) {
          return const ResetPasswordScreen();
        }

        // While the stream hasn't emitted yet, use the cached session
        if (snapshot.connectionState == ConnectionState.waiting) {
          if (session != null) {
            return const HomeScreen();
          }
          return const _SplashScreen();
        }

        // Sync profile when user signs in via auth state change
        if (event == AuthChangeEvent.signedIn && authState?.session?.user != null) {
          ProfileSyncService.syncProfileToLocal(authState!.session!.user);
        }

        final hasSession = authState?.session != null;

        if (hasSession) {
          return const HomeScreen();
        } else {
          return const LoginScreen();
        }
      },
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0FDFA),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.auto_stories_rounded,
              size: 72,
              color: const Color(0xFF0F766E).withValues(alpha: 0.8),
            ),
            const SizedBox(height: 16),
            Text(
              "StudyBuddy",
              style: GoogleFonts.outfit(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F766E),
              ),
            ),
            const SizedBox(height: 24),
            const CircularProgressIndicator(
              color: Color(0xFF0F766E),
              strokeWidth: 2.5,
            ),
          ],
        ),
      ),
    );
  }
}
