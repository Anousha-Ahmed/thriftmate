const double kTrustedMinRating = 4.0;
const int kTrustedMinDeliveredOrders = 3;

bool isTrustedSeller(double averageRating, int deliveredOrders) =>
    averageRating >= kTrustedMinRating &&
    deliveredOrders >= kTrustedMinDeliveredOrders;
