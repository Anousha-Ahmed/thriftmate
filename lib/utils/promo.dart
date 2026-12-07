/// Checkout promo code: 10% off the first-order banner shown in Discover.
const String kPromoCode = 'THRIFTMATE10';
const double kPromoRate = 0.10;

bool isPromoCodeValid(String code) =>
    code.trim().toUpperCase() == kPromoCode;

int promoDiscountFor(int subtotal) => (subtotal * kPromoRate).round();
