import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'config/stripe_config.dart';
import 'firebase_options.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // Browse, chats and saved items keep working from the local cache when
  // the device is offline (e.g. lab/university Wi-Fi is down). Payments and
  // new writes still need a connection, and the UI says so.
  try {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  } catch (_) {}
  if (stripeConfigured) {
    // A bad publishable key should not stop the whole app from starting.
    try {
      Stripe.publishableKey = kStripePublishableKey;
      await Stripe.instance.applySettings();
    } catch (_) {}
  }
  // Debug builds can talk to the local Functions emulator instead of a
  // deployed backend, so card checkout can be demoed without the Blaze plan.
  if (const bool.fromEnvironment('USE_FUNCTIONS_EMULATOR')) {
    FirebaseFunctions.instance.useFunctionsEmulator(
      const String.fromEnvironment(
        'FUNCTIONS_EMULATOR_HOST',
        defaultValue: 'localhost',
      ),
      5001,
    );
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ThriftMate',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      // Responsive shell: phones use the full screen, while tablets and
      // desktop/web show the app as a centred phone-width frame instead of
      // stretching every layout across the whole window.
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 700) return child;
            return ColoredBox(
              color: const Color(0xFFE9DFCF),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Container(
                    width: 480,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.20),
                          blurRadius: 46,
                          offset: const Offset(0, 18),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: child,
                  ),
                ),
              ),
            );
          },
        );
      },
      home: const SplashScreen(),
    );
  }
}
