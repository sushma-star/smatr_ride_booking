import 'package:flutter/material.dart';
import '../core/colors.dart';
import 'ride_type.dart';

enum RideStatus {
  requested,
  driverAssigned,
  started,
  completed,
  cancelled,
}

extension RideStatusX on RideStatus {
  String get label => switch (this) {
        RideStatus.requested => 'Requested',
        RideStatus.driverAssigned => 'Driver Assigned',
        RideStatus.started => 'In Progress',
        RideStatus.completed => 'Completed',
        RideStatus.cancelled => 'Cancelled',
      };

  String get shortLabel => switch (this) {
        RideStatus.requested => 'Searching',
        RideStatus.driverAssigned => 'Assigned',
        RideStatus.started => 'Riding',
        RideStatus.completed => 'Completed',
        RideStatus.cancelled => 'Cancelled',
      };

  Color get color => switch (this) {
        RideStatus.requested => AppColors.warning,
        RideStatus.driverAssigned => AppColors.secondary,
        RideStatus.started => AppColors.primary,
        RideStatus.completed => AppColors.success,
        RideStatus.cancelled => AppColors.danger,
      };

  IconData get icon => switch (this) {
        RideStatus.requested => Icons.radar_rounded,
        RideStatus.driverAssigned => Icons.person_pin_circle_rounded,
        RideStatus.started => Icons.navigation_rounded,
        RideStatus.completed => Icons.check_circle_rounded,
        RideStatus.cancelled => Icons.cancel_rounded,
      };

  double get progress => switch (this) {
        RideStatus.requested => 0.2,
        RideStatus.driverAssigned => 0.5,
        RideStatus.started => 0.82,
        RideStatus.completed => 1.0,
        RideStatus.cancelled => 0.0,
      };

  bool get isActive =>
      this == RideStatus.requested ||
      this == RideStatus.driverAssigned ||
      this == RideStatus.started;

  static RideStatus fromName(String? value) {
    return RideStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => RideStatus.completed,
    );
  }
}

enum PaymentMethod { upi, card, wallet, cash }

extension PaymentMethodX on PaymentMethod {
  String get label => switch (this) {
        PaymentMethod.upi => 'UPI',
        PaymentMethod.card => 'Card',
        PaymentMethod.wallet => 'Wallet',
        PaymentMethod.cash => 'Cash',
      };

  IconData get icon => switch (this) {
        PaymentMethod.upi => Icons.qr_code_2_rounded,
        PaymentMethod.card => Icons.credit_card_rounded,
        PaymentMethod.wallet => Icons.account_balance_wallet_rounded,
        PaymentMethod.cash => Icons.payments_rounded,
      };

  static PaymentMethod fromName(String? value) {
    return PaymentMethod.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PaymentMethod.upi,
    );
  }
}

class DriverInfo {
  final String name;
  final double rating;
  final String vehicleModel;
  final String vehicleNumber;
  final String phone;
  final int etaMinutes;

  const DriverInfo({
    required this.name,
    required this.rating,
    required this.vehicleModel,
    required this.vehicleNumber,
    required this.phone,
    this.etaMinutes = 3,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'rating': rating,
        'vehicleModel': vehicleModel,
        'vehicleNumber': vehicleNumber,
        'phone': phone,
        'etaMinutes': etaMinutes,
      };

  factory DriverInfo.fromJson(Map<String, dynamic> json) => DriverInfo(
        name: json['name'] as String? ?? 'Arjun Kumar',
        rating: (json['rating'] as num?)?.toDouble() ?? 4.8,
        vehicleModel: json['vehicleModel'] as String? ?? 'Swift Dzire',
        vehicleNumber: json['vehicleNumber'] as String? ?? 'KA 01 AB 1234',
        phone: json['phone'] as String? ?? '+91 98765 43210',
        etaMinutes: (json['etaMinutes'] as num?)?.toInt() ?? 3,
      );
}

class Trip {
  final String id;
  final String pickup;
  final String drop;
  final RideType rideType;
  final double fare;
  final double? originalFare;
  final double discount;
  final String? promoCode;
  final double distanceKm;
  final PaymentMethod paymentMethod;
  final RideStatus status;
  final DateTime dateTime;
  final DriverInfo? driver;
  final int? rating;
  final String? reviewNote;
  final bool isScheduled;

  const Trip({
    required this.id,
    required this.pickup,
    required this.drop,
    required this.rideType,
    required this.fare,
    required this.status,
    required this.dateTime,
    this.originalFare,
    this.discount = 0,
    this.promoCode,
    this.distanceKm = 8.0,
    this.paymentMethod = PaymentMethod.upi,
    this.driver,
    this.rating,
    this.reviewNote,
    this.isScheduled = false,
  });

  Trip copyWith({
    String? id,
    String? pickup,
    String? drop,
    RideType? rideType,
    double? fare,
    double? originalFare,
    double? discount,
    String? promoCode,
    double? distanceKm,
    PaymentMethod? paymentMethod,
    RideStatus? status,
    DateTime? dateTime,
    DriverInfo? driver,
    int? rating,
    String? reviewNote,
    bool? isScheduled,
    bool clearPromo = false,
  }) {
    return Trip(
      id: id ?? this.id,
      pickup: pickup ?? this.pickup,
      drop: drop ?? this.drop,
      rideType: rideType ?? this.rideType,
      fare: fare ?? this.fare,
      originalFare: originalFare ?? this.originalFare,
      discount: clearPromo ? 0 : (discount ?? this.discount),
      promoCode: clearPromo ? null : (promoCode ?? this.promoCode),
      distanceKm: distanceKm ?? this.distanceKm,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      status: status ?? this.status,
      dateTime: dateTime ?? this.dateTime,
      driver: driver ?? this.driver,
      rating: rating ?? this.rating,
      reviewNote: reviewNote ?? this.reviewNote,
      isScheduled: isScheduled ?? this.isScheduled,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'pickup': pickup,
        'drop': drop,
        'rideType': rideType.name,
        'fare': fare,
        'originalFare': originalFare,
        'discount': discount,
        'promoCode': promoCode,
        'distanceKm': distanceKm,
        'paymentMethod': paymentMethod.name,
        'status': status.name,
        'dateTime': dateTime.toIso8601String(),
        'driver': driver?.toJson(),
        'rating': rating,
        'reviewNote': reviewNote,
        'isScheduled': isScheduled,
      };

  factory Trip.fromJson(Map<String, dynamic> json) => Trip(
        id: json['id'] as String,
        pickup: json['pickup'] as String,
        drop: json['drop'] as String,
        rideType: RideTypeX.fromName(json['rideType'] as String?),
        fare: (json['fare'] as num).toDouble(),
        originalFare: (json['originalFare'] as num?)?.toDouble(),
        discount: (json['discount'] as num?)?.toDouble() ?? 0,
        promoCode: json['promoCode'] as String?,
        distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 8.0,
        paymentMethod:
            PaymentMethodX.fromName(json['paymentMethod'] as String?),
        status: RideStatusX.fromName(json['status'] as String?),
        dateTime: DateTime.parse(json['dateTime'] as String),
        driver: json['driver'] is Map<String, dynamic>
            ? DriverInfo.fromJson(json['driver'] as Map<String, dynamic>)
            : null,
        rating: (json['rating'] as num?)?.toInt(),
        reviewNote: json['reviewNote'] as String?,
        isScheduled: json['isScheduled'] as bool? ?? false,
      );
}
