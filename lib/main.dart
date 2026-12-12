import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'models/user.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'services/auth_service.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase with platform-specific options
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization notice: $e');
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const CampusCareApp());
}

class CampusCareApp extends StatefulWidget {
  const CampusCareApp({super.key});

  @override
  State<CampusCareApp> createState() => _CampusCareAppState();
}

class _CampusCareAppState extends State<CampusCareApp> {
  // Session starts as loading and unauthenticated
  bool _isLoadingSession = true;
  AppUser? _currentUser;

  @override
  void initState() {
    super.initState();
    _validateSessionOnStartup();
  }

  /// Validates session persistence upon application startup or refresh.
  /// If no valid session exists, the user will always see the Login Page first.
  Future<void> _validateSessionOnStartup() async {
    try {
      final sessionUser = await AuthService().getStoredSession();
      if (mounted) {
        setState(() {
          _currentUser = sessionUser;
          _isLoadingSession = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _currentUser = null;
          _isLoadingSession = false;
        });
      }
    }
  }

  void _signIn(AppUser user) {
    setState(() {
      _currentUser = user;
    });
  }

  Future<void> _signOut() async {
    await AuthService().signOut();
    if (mounted) {
      setState(() {
        _currentUser = null;
      });
    }
  }

  /// Route guard that prevents unauthorized users from accessing protected pages
  /// by manually manipulating URLs or navigating directly.
  Route<dynamic> _generateRoute(RouteSettings settings) {
    if (_isLoadingSession) {
      return MaterialPageRoute(
        builder: (_) => const _SplashScreen(),
      );
    }

    final isAuthenticated = _currentUser != null;

    // Route Guard: If not authenticated, ALWAYS redirect to /signup or /login
    if (!isAuthenticated) {
      return MaterialPageRoute(
        settings: const RouteSettings(name: '/signup'),
        builder: (_) => LoginScreen(onLoginSuccess: _signIn),
      );
    }

    final isTechnician = _currentUser!.role == UserRole.technician;
    final requestedRoute = settings.name;
    final userOnlyRoute = requestedRoute == '/dashboard' || requestedRoute == '/report';
    final technicianOnlyRoute = requestedRoute == '/tasks' || requestedRoute == '/technician-tasks';
    if ((isTechnician && userOnlyRoute) || (!isTechnician && technicianOnlyRoute)) {
      return MaterialPageRoute(
        settings: const RouteSettings(name: '/'),
        builder: (_) => MainShell(user: _currentUser, onSignOut: _signOut),
      );
    }

    // If authenticated and user navigates to /login or /signup, redirect to /dashboard
    if (settings.name == '/login' || settings.name == '/signup') {
      return MaterialPageRoute(
        settings: const RouteSettings(name: '/dashboard'),
        builder: (_) => MainShell(user: _currentUser, onSignOut: _signOut),
      );
    }

    // Allow authenticated access to protected pages
    return MaterialPageRoute(
      settings: settings.name != null && settings.name!.isNotEmpty
          ? settings
          : const RouteSettings(name: '/dashboard'),
      builder: (_) => MainShell(user: _currentUser, onSignOut: _signOut),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CampusCare',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      onGenerateRoute: _generateRoute,
      home: _isLoadingSession
          ? const _SplashScreen()
          : (_currentUser != null
              ? MainShell(
                  key: ValueKey(_currentUser!.id),
                  user: _currentUser,
                  onSignOut: _signOut,
                )
              : LoginScreen(onLoginSuccess: _signIn)),
    );
  }
}

/// Branded splash view displayed during asynchronous session verification
class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset(
                'assets/app_icon.png',
                width: 84,
                height: 84,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'CampusCare',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Verifying authentication session...',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            SizedBox(height: 24),
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
