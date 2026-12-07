# ThriftMate

A pre-loved clothing marketplace built with Flutter and Firebase. ThriftMate lets
students buy and sell second-hand clothing from one account, switching between
Buyer Mode and Seller Mode at any time.

## Overview

- **Buyer Mode** — swipe-to-discover, search and filter, chat with sellers, cart,
  checkout, order tracking, returns and reviews.
- **Seller Mode** — listing management, incoming orders, 7-day sales chart,
  earnings and payouts.
- One-of-a-kind inventory is handled with Firestore transactions, so the same
  item can never be sold twice.

## Features

| Area | Description |
| --- | --- |
| Authentication | Email/password, Google sign-in, password reset, unique usernames, profile completion. |
| Discover | Swipe deck (save / pass / undo), promo ticker, "New arrivals" strip, filters. |
| Browse | Search, category, size, condition, brand and price filters, sorting. |
| Listings | Up to 4 photos, category, brand, size, condition, price and optional sale price. |
| Product page | Gallery, seller rating, reviews, save, share (WhatsApp / Instagram / system), chat, add to cart. |
| Chat | Real-time messaging between buyer and seller, role-scoped inboxes. |
| Cart & checkout | Per-seller delivery fee, shipping address, cash on delivery or card, promo code `THRIFTMATE10` (10% off). |
| Orders | Transactional checkout, buyer tracking timeline, seller ship/deliver actions. |
| Returns | Buyer cancels pending orders or requests a return within 3 days of delivery; seller confirms receipt. |
| Reviews | 1–5 star seller review, one per delivered order. |
| Trusted Seller | Badge for sellers with 4.0+ average rating and 3+ delivered orders. |
| Seller tools | Dashboard stats, 7-day sales chart, listings (active/sold, relist), orders, payouts after 10% platform fee. |
| Notifications | In-app notifications for orders, messages and reviews. |
| Emails | Order confirmation and delivery emails via EmailJS (optional). |
| Offline | Firestore persistence — browsing, chats and saved items work from cache; payments and new orders need a connection. |
| Responsive | Phone layout on mobile; centred phone-width frame on web and desktop. |

## Tech stack

- **Flutter** (Android + web from one codebase)
- **Firebase** — Authentication, Cloud Firestore, Cloud Functions
- **Stripe** — card payments (PaymentIntent created and verified server-side)
- **EmailJS** — transactional order emails
- `share_plus`, `url_launcher`, `google_fonts`, `shared_preferences`

## Project structure

```
lib/
  config/       app_config.dart, stripe_config.dart
  models/       item, user_profile, shop_order, chat, review, app_notification
  services/     auth, item, order, chat, cart, saved, review, notification,
                email, payment, card_payment
  screens/      auth, shell, discover, browse, product detail, cart, checkout,
                orders, seller tools, chats, profile
  theme/        app_theme.dart
  utils/        format, promo, impact, analytics, trust, role_router,
                share_content, validators
  widgets/      shared UI components
functions/      createPaymentIntent, verifyCardPayment (Node.js)
test/           unit and widget tests
integration_test/ end-to-end flow
```

## Getting started

### Prerequisites

- Flutter 3.50 or newer
- A Firebase project with Authentication and Cloud Firestore enabled
- Node.js 20 (for Cloud Functions)

### Install and run

```bash
flutter pub get
flutter run -d chrome        # or an Android device
```

### Configuration

Firebase settings live in `lib/firebase_options.dart`. Google Sign-In uses the
web client ID in `lib/config/app_config.dart`.

**Stripe (card payments, optional)**

Publishable key is passed at build time; the secret key stays on the server:

```bash
flutter run -d chrome --dart-define=STRIPE_PUBLISHABLE_KEY=pk_test_xxx
```

```bash
firebase functions:secrets:set STRIPE_SECRET_KEY   # paste sk_test_...
firebase deploy --only functions
```

**EmailJS (order emails, optional)**

```bash
flutter run -d chrome \
  --dart-define=EMAILJS_SERVICE_ID=service_xxx \
  --dart-define=EMAILJS_TEMPLATE_ID=template_xxx \
  --dart-define=EMAILJS_PUBLIC_KEY=your_public_key
```

Without these keys the app runs normally; card checkout is hidden and emails are
skipped.

### Build for web

```bash
flutter build web --release
```

## Testing

```bash
flutter analyze   # static analysis
flutter test      # 63 unit and widget tests
```

End-to-end flow (requires Chrome and chromedriver):

```bash
flutter drive \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/app_flow_test.dart \
  -d chrome --browser-name=chrome
```

## Firestore collections

| Collection | Purpose |
| --- | --- |
| `users` | Profile, role, saved items |
| `usernames` | Unique username registry |
| `items` | Listings (active / sold) |
| `orders` | One order per seller per checkout |
| `chats` + `messages` | Buyer–seller conversations |
| `reviews` | Seller reviews (one per order) |
| `notifications` | In-app notifications |
| `paymentClaims` | Prevents reusing a card payment |

## Notes and limitations

- Item photos are stored as compressed base64 strings; no Cloud Storage bucket
  is required.
- The cart is kept in memory because thrift items have a quantity of one.
- Stripe does not support PKR, so card amounts are charged in USD at a fixed
  demo rate (`kPkrPerUsd = 280`). For a production launch in Pakistan, use a
  local gateway such as Safepay, PayFast or JazzCash.
- Cloud Functions require the Firebase Blaze plan. For local demos the Functions
  emulator can be used instead.
- Delivery is a flat Rs. 200 per seller; the platform fee is 10% of the
  subtotal.