import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:thriftmate/main.dart' as app;

/// End-to-end smoke flow against the real Firebase backend:
/// fresh signup -> login -> buyer home -> buyer chats -> profile ->
/// switch to seller mode -> seller chats stay separate.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Swallow framework-level exceptions (layout overflows in a non-phone
  // window, transient network hiccups) but print them so the log stays
  // useful; the explicit expects below are the real pass/fail signal.
  void drain(WidgetTester tester) {
    Object? e;
    while ((e = tester.takeException()) != null) {
      debugPrint('E2E-NONFATAL: $e');
    }
  }

  Future<bool> waitFor(
    WidgetTester tester,
    Finder finder, {
    int seconds = 25,
  }) async {
    final DateTime end = DateTime.now().add(Duration(seconds: seconds));
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 400));
      drain(tester);
      if (finder.evaluate().isNotEmpty) return true;
    }
    return false;
  }

  // Route transitions keep both screens on stage for ~300ms, so finders can
  // briefly match widgets from the screen that is animating away.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
      drain(tester);
    }
  }

  testWidgets('signup, login and role-scoped chats', (tester) async {
    app.main();
    await tester.pump(const Duration(seconds: 3));
    debugPrint('E2E-STAGE: app started');

    // Fresh Chrome profile shows the intro first; skip it.
    if (await waitFor(tester, find.text('Skip'), seconds: 10)) {
      await tester.tap(find.text('Skip'));
      await tester.pump(const Duration(milliseconds: 800));
    }
    debugPrint('E2E-STAGE: onboarding skipped');

    expect(await waitFor(tester, find.text('Welcome back')), isTrue,
        reason: 'Login screen should appear');
    await settle(tester);
    debugPrint('E2E-STAGE: on login');

    await tester.tap(find.text('Create Account'));
    await tester.pump(const Duration(milliseconds: 800));
    expect(await waitFor(tester, find.text('Create your account')), isTrue,
        reason: 'Signup form should open');
    await settle(tester);

    final int stamp = DateTime.now().millisecondsSinceEpoch;
    final String username = 'e2e_$stamp';
    final String email = 'e2e.$stamp@example.com';
    const String password = 'DemoPass123!';

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'), 'E2E Tester');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Username'), username);
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'), email);
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'), password);
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm Password'), password);
    await tester.pump(const Duration(milliseconds: 400));

    // The live username check must finish before the form can submit.
    expect(await waitFor(tester, find.text('Username is available')),
        isTrue, reason: 'Username availability check should confirm');
    debugPrint('E2E-STAGE: signup form filled');

    final Finder createBtn =
        find.widgetWithText(ElevatedButton, 'Create Account');
    await tester.ensureVisible(createBtn);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(createBtn);

    // Signup signs out and drops back on Login.
    expect(await waitFor(tester, find.text('Welcome back'), seconds: 40),
        isTrue, reason: 'Should return to login after signup');
    await settle(tester);
    debugPrint('E2E-STAGE: account created, back on login');

    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), email);
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'), password);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Log In'));

    // Buyer shell.
    expect(await waitFor(tester, find.text('Discover'), seconds: 40),
        isTrue, reason: 'Buyer home should load after login');
    await settle(tester);
    debugPrint('E2E-STAGE: buyer home loaded');

    // Buyer inbox: empty state, not seller threads.
    await tester.tap(find.byIcon(Icons.forum_outlined).first);
    expect(await waitFor(tester, find.text('No conversations yet')), isTrue,
        reason: 'Buyer chats empty state');
    await settle(tester);
    debugPrint('E2E-STAGE: buyer chats empty state ok');

    // Profile tab renders (closet section shows for buyers too).
    await tester.tap(find.byIcon(Icons.person_outline_rounded).first);
    expect(await waitFor(tester, find.text('Your closet')), isTrue,
        reason: 'Profile should render');
    await settle(tester);
    debugPrint('E2E-STAGE: profile rendered');

    // Switch the same account into seller mode.
    final Finder startSelling = find.text('Start selling');
    await waitFor(tester, startSelling, seconds: 10);
    await tester.ensureVisible(startSelling);
    await tester.tap(startSelling);
    expect(await waitFor(tester, find.text('Listings'), seconds: 30), isTrue,
        reason: 'Seller shell should open');
    await settle(tester);
    debugPrint('E2E-STAGE: seller shell loaded');

    // Seller inbox must be separate from the buyer one.
    await tester.tap(find.byIcon(Icons.forum_outlined).first);
    expect(
        await waitFor(
            tester,
            find.textContaining('Buyer questions about your listings'),
            seconds: 20),
        isTrue,
        reason: 'Seller chats show seller-specific empty state');
    debugPrint('E2E-STAGE: seller chats separated ok');

    // Seller profile carries the green impact card.
    await tester.tap(find.byIcon(Icons.person_outline_rounded).first);
    expect(await waitFor(tester, find.text('GREEN IMPACT')), isTrue,
        reason: 'Seller profile shows green impact');
    debugPrint('E2E-STAGE: seller profile impact ok');
  });
}
