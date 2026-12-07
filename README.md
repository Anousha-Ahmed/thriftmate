Setup ye hai — code me keys hardcode nahi hoti, build ke waqt pass hoti hain. Isliye kisi .dart file me edit nahi karna.

1) EmailJS (order emails)
Key kahan se lo:

 pe login → Account → General → Public Key copy karo (yehi EMAILJS_PUBLIC_KEY hai).
Email Services tab → apni Gmail service → Service ID (service_xxx).
Email Templates → template → Template ID (template_xxx).
Template me To = {{to_email}}, Subject = {{subject}}, body me order fields ({{order_number}}, {{items}}, {{total}} waghera).
Code me kahan use hoti hai: email_service.dart:9 — String.fromEnvironment(...) se padhti hai, so run command me do
code.sh
flutter run -d chrome \
  --dart-define=EMAILJS_SERVICE_ID=service_xxx \
  --dart-define=EMAILJS_TEMPLATE_ID=template_xxx \
  --dart-define=EMAILJS_PUBLIC_KEY=your_public_key
Ya ek keys.json bana lo (project root me, git me mat daalna)

code.json
{
  "EMAILJS_SERVICE_ID": "service_xxx",
  "EMAILJS_TEMPLATE_ID": "template_xxx",
  "EMAILJS_PUBLIC_KEY": "your_public_key",
  "STRIPE_PUBLISHABLE_KEY": "pk_test_xxx"
}
code.sh
flutter run -d chrome --dart-define-from-file=keys.json
2) Stripe
Keys kahan se lo: 
 → top-right Test mode on → Developers → API keys
Publishable key pk_test_...
Secret key sk_test_... (Reveal)
Publishable key (pk): app me hi jati hai — stripe_config.dart:4 padhti hai, run me pass karo
code.sh
flutter run -d chrome --dart-define=STRIPE_PUBLISHABLE_KEY=pk_test_xxx
Secret key (sk): app me kabhi nahi — sirf Cloud Function ke secret me, functions/index.js:9 use karti hai
code.sh
firebase functions:secrets:set STRIPE_SECRET_KEY    # paste sk_test_...
firebase deploy --only functions
Bina Blaze plan (local demo): functions/.env me STRIPE_SECRET_KEY=sk_test_... rakho, firebase emulators:start --only functions chalao, aur app --dart-define=USE_FUNCTIONS_EMULATOR=true ke saath run karo.

Khali chhodne se app crash nahi hota — card option aur emails bas off rehte hain. Test card: 4242 4242 4242 4242, koi bhi future expiry/CVC.