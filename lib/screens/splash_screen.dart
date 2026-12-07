import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/item.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/item_service.dart';
import '../services/onboarding_service.dart';
import '../theme/app_theme.dart';
import '../utils/role_router.dart';
import 'complete_profile_screen.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';

/// Branded startup gate. It keeps the Firebase session across launches and
/// shows the intro only on the very first launch.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final DateTime started = DateTime.now();

    final bool seenOnboarding = await OnboardingService.hasSeen();
    final User? user = await _restoredUser();

    Widget next;
    if (user == null) {
      next = seenOnboarding
          ? const LoginScreen()
          : const OnboardingScreen();
    } else {
      if (!seenOnboarding) await OnboardingService.markSeen();

      UserProfile? profile;
      bool couldNotLoadProfile = false;
      try {
        profile = await AuthService.instance
            .getProfile(user.uid)
            .timeout(const Duration(seconds: 6));
      } catch (_) {
        couldNotLoadProfile = true;
      }

      if (profile != null) {
        next = homeForRole(profile.role);
        final Item? deepItem = await _openFromLink();
        if (deepItem != null) {
          next = HomeScreen(
            role: profile.role == 'seller' ? 'seller' : 'buyer',
            openItem: deepItem,
          );
        }
      } else if (couldNotLoadProfile) {
        // Offline or rules issue: the shell handles the profile itself.
        next = homeForRole('buyer');
      } else {
        next = const CompleteProfileScreen();
      }
    }

    const Duration minimumSplash = Duration(milliseconds: 900);
    final Duration elapsed = DateTime.now().difference(started);
    if (elapsed < minimumSplash) {
      await Future<void>.delayed(minimumSplash - elapsed);
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => next),
    );
  }

  /// A shared link looks like `.../?item=<id>`; on web it opens that listing.
  Future<Item?> _openFromLink() async {
    if (!kIsWeb) return null;
    final id = Uri.base.queryParameters['item'];
    if (id == null || id.isEmpty) return null;
    try {
      return await ItemService.instance
          .getItem(id)
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      return null;
    }
  }

  /// Firebase restores the saved session from disk/indexedDB. `currentUser`
  /// is usually filled already; the auth stream covers slower restores.
  Future<User?> _restoredUser() async {
    var user = AuthService.instance.currentUser;
    if (user != null) return user;
    try {
      user = await FirebaseAuth.instance.authStateChanges().first
          .timeout(const Duration(seconds: 3));
    } catch (_) {}
    return user ?? AuthService.instance.currentUser;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.35),
            radius: 1.35,
            colors: [
              Color(0xFFFDF8F0),
              AppColors.canvas,
              Color(0xFFF3E6D5),
            ],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: -80,
              right: -60,
              child: _glow(240, AppColors.forest.withValues(alpha: 0.06)),
            ),
            Positioned(
              bottom: -90,
              left: -70,
              child: _glow(260, AppColors.mustard.withValues(alpha: 0.12)),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 340,
                    height: 320,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        _tile('assets/onboarding/splash_jeans.png', -0.11,
                            const Alignment(-1.18, -1.0), 96),
                        _tile('assets/onboarding/splash_sneakers.png', 0.09,
                            const Alignment(1.16, -0.82), 88),
                        _tile('assets/onboarding/splash_bag.png', 0.08,
                            const Alignment(-1.1, 1.0), 90),
                        _tile('assets/onboarding/splash_dress.png', -0.08,
                            const Alignment(1.14, 1.02), 84),
                        Center(
                          child: Container(
                            width: 216,
                            height: 216,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.ink.withValues(alpha: 0.10),
                                  blurRadius: 30,
                                  offset: const Offset(0, 12),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(28),
                              child: Image.asset(
                                'assets/onboarding/splash_hero.png',
                                width: 216,
                                height: 216,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'ThriftMate',
                    style: GoogleFonts.fraunces(
                      fontSize: 36,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Buy & sell pre-loved clothing',
                    style: GoogleFonts.dmSans(
                      fontSize: 13.5,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _purpose('SWIPE'),
                      _dot(),
                      _purpose('OFFER'),
                      _dot(),
                      _purpose('REHOME'),
                    ],
                  ),
                  const SizedBox(height: 36),
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppColors.forest,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _glow(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }

  Widget _tile(String asset, double angle, Alignment align, double size) {
    return Align(
      alignment: align,
      child: Transform.rotate(
        angle: angle,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.12),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(17),
            child: Image.asset(asset, fit: BoxFit.cover),
          ),
        ),
      ),
    );
  }

  Widget _purpose(String label) {
    return Text(
      label,
      style: GoogleFonts.dmSans(
        fontSize: 9.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.8,
        color: AppColors.forest,
      ),
    );
  }

  Widget _dot() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9),
      child: Container(
        width: 3,
        height: 3,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.mustard,
        ),
      ),
    );
  }
}
