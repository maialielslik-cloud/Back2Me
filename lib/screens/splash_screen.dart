import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'on boarding.dart';
import 'profile_setup_screen.dart';

// ── Change these two if your file names / folder are different ──
const String _whiteLogo = 'assets/logo1.png'; // white shield
const String _redLogo = 'assets/logo2.png'; // red magnifier + inner shape

const Color _splashBg = Color(0xFF00989F);
const Color _splashText = Color(0xFF0B1B1F);
const String _appVersion = '1.0.0';

// How long the splash stays visible AFTER its first frame is drawn (ms)
const int _splashDurationMs = 3000;

// SharedPreferences key: set to true by the onboarding screen when finished
const String kSeenOnboardingKey = 'seen_onboarding';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  final Stopwatch _sw = Stopwatch()..start();

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1500));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.85, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack));

    // Start everything only after the first frame is really on screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      debugPrint('SPLASH first frame drawn after ${_sw.elapsedMilliseconds}ms');
      _ctrl.forward();
      _boot();
    });
  }

  Future<void> _boot() async {
    // The minimum-display timer starts now (after the first frame).
    final minDelay =
    Future.delayed(const Duration(milliseconds: _splashDurationMs));

    UserModel? user;
    bool seenOnboarding = false;

    try {
      user = await FirebaseService.getCurrentUser();
    } catch (e) {
      debugPrint('SPLASH user error: $e');
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      seenOnboarding = prefs.getBool(kSeenOnboardingKey) ?? false;
    } catch (e) {
      debugPrint('SPLASH prefs error: $e');
    }

    await minDelay;
    if (!mounted) return;

    final Widget next;
    if (user == null) {
      // Not logged in: onboarding only the first time, then Login
      next = seenOnboarding ? const LoginScreen() : const OnboardingScreen();
    } else if (!user.profileComplete) {
      next = const ProfileSetupScreen();
    } else {
      next = const HomeScreen();
    }
    debugPrint('SPLASH -> user=${user?.id} seenOnboarding=$seenOnboarding '
        'next=${next.runtimeType}');

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, __, ___) => next,
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _splashBg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: FadeTransition(
                  opacity: _fade,
                  child: ScaleTransition(
                    scale: _scale,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // White shield + red magnifier stacked on each other
                        SizedBox(
                          width: 130,
                          height: 130,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(_whiteLogo, fit: BoxFit.contain),
                              Transform.scale(
                                scale: 0.8, // red logo size (0.7 = smaller)
                                child:
                                Image.asset(_redLogo, fit: BoxFit.contain),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Back2Me',
                          style: GoogleFonts.sora(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: _splashText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // ── Bottom: loader + version ──
            Padding(
              padding: const EdgeInsets.only(bottom: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Version: $_appVersion',
                    style: const TextStyle(
                        fontSize: 12, color: Colors.white70, letterSpacing: 0.3),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}