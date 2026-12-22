import 'ride_type.dart';

class PromoCode {
  final String code;
  final String title;
  final String description;
  final double discountPercent;
  final double maxDiscount;
  final double minFare;
  final RideType? onlyForRideType;

  const PromoCode({
    required this.code,
    required this.title,
    required this.description,
    required this.discountPercent,
    required this.maxDiscount,
    this.minFare = 0,
    this.onlyForRideType,
  });

  bool isEligible(double fare, RideType rideType) {
    if (fare < minFare) return false;
    if (onlyForRideType != null && onlyForRideType != rideType) return false;
    return true;
  }

  double calculateDiscount(double fare, RideType rideType) {
    if (!isEligible(fare, rideType)) return 0;
    final raw = fare * (discountPercent / 100);
    return (raw > maxDiscount ? maxDiscount : raw).roundToDouble();
  }
}
