import '../models/promo_code.dart';
import '../models/ride_type.dart';
import '../models/saved_place.dart';
import '../models/trip_model.dart';

class AppConstants {
  static const Map<RideType, double> defaultBudgetLimits = {
    RideType.mini: 5000,
    RideType.sedan: 8000,
    RideType.auto: 3000,
    RideType.bike: 2000,
  };

  static const List<PromoCode> promoCodes = [
    PromoCode(
      code: 'SMART20',
      title: '20% Off Any Ride',
      description: 'Save up to ₹150 on fares above ₹100',
      discountPercent: 20,
      maxDiscount: 150,
      minFare: 100,
    ),
    PromoCode(
      code: 'FIRST50',
      title: '50% Welcome Offer',
      description: 'Up to ₹120 off on your next ride',
      discountPercent: 50,
      maxDiscount: 120,
      minFare: 60,
    ),
    PromoCode(
      code: 'BIKE15',
      title: '15% Off Quick Bike',
      description: 'Save up to ₹60 exclusively on Bike rides',
      discountPercent: 15,
      maxDiscount: 60,
      minFare: 30,
      onlyForRideType: RideType.bike,
    ),
    PromoCode(
      code: 'AUTO10',
      title: '10% Off Auto Rides',
      description: 'Save up to ₹50 exclusively on Auto rides',
      discountPercent: 10,
      maxDiscount: 50,
      minFare: 40,
      onlyForRideType: RideType.auto,
    ),
  ];

  static const List<SavedPlace> defaultSavedPlaces = [
    SavedPlace(
      id: 'place_home',
      label: 'Home',
      address: 'Indiranagar 12th Main, Bengaluru',
      iconType: PlaceIconType.home,
    ),
    SavedPlace(
      id: 'place_work',
      label: 'Work',
      address: 'Manyata Tech Park, Hebbal',
      iconType: PlaceIconType.work,
    ),
    SavedPlace(
      id: 'place_airport',
      label: 'Airport',
      address: 'Kempegowda Int. Airport (BLR)',
      iconType: PlaceIconType.airport,
    ),
    SavedPlace(
      id: 'place_station',
      label: 'Station',
      address: 'KSR Bengaluru City Junction',
      iconType: PlaceIconType.station,
    ),
  ];

  static const List<String> ratingTags = [
    'Smooth driving',
    'Clean vehicle',
    'On time',
    'Polite driver',
    'Great route',
    'Safe ride',
  ];

  static const List<DriverInfo> _driverPool = [
    DriverInfo(
      name: 'Rajesh Verma',
      rating: 4.9,
      vehicleModel: 'Maruti Swift Dzire',
      vehicleNumber: 'KA 01 MG 4521',
      phone: '+91 98450 11223',
      etaMinutes: 3,
    ),
    DriverInfo(
      name: 'Suresh Nair',
      rating: 4.8,
      vehicleModel: 'Hyundai Aura',
      vehicleNumber: 'KA 03 NK 7834',
      phone: '+91 99001 44556',
      etaMinutes: 4,
    ),
    DriverInfo(
      name: 'Kiran Reddy',
      rating: 4.7,
      vehicleModel: 'Bajaj RE Compact',
      vehicleNumber: 'KA 05 AE 2290',
      phone: '+91 97412 66789',
      etaMinutes: 2,
    ),
    DriverInfo(
      name: 'Vikram Patel',
      rating: 4.9,
      vehicleModel: 'Honda Activa 6G',
      vehicleNumber: 'KA 02 HB 9012',
      phone: '+91 96111 33445',
      etaMinutes: 2,
    ),
    DriverInfo(
      name: 'Meena Sharma',
      rating: 4.95,
      vehicleModel: 'Toyota Etios',
      vehicleNumber: 'KA 04 JD 5567',
      phone: '+91 98802 77889',
      etaMinutes: 5,
    ),
  ];

  static DriverInfo pickDriver(RideType rideType, String seed) {
    final idx = seed.codeUnits.fold<int>(0, (a, b) => a + b);
    final base = _driverPool[idx % _driverPool.length];
    final model = switch (rideType) {
      RideType.mini => 'Maruti WagonR',
      RideType.sedan => 'Hyundai Aura Prime',
      RideType.auto => 'Bajaj RE Auto',
      RideType.bike => 'Honda Activa 6G',
    };
    return DriverInfo(
      name: base.name,
      rating: base.rating,
      vehicleModel: model,
      vehicleNumber: base.vehicleNumber,
      phone: base.phone,
      etaMinutes: rideType.etaMinutes,
    );
  }

  static List<Trip> buildDemoTrips() {
    final now = DateTime.now();
    return [
      Trip(
        id: 'demo-1',
        pickup: 'Indiranagar 12th Main',
        drop: 'Manyata Tech Park',
        rideType: RideType.sedan,
        fare: 312,
        originalFare: 390,
        discount: 78,
        promoCode: 'SMART20',
        distanceKm: 17.5,
        paymentMethod: PaymentMethod.upi,
        status: RideStatus.completed,
        dateTime: now.subtract(const Duration(hours: 3)),
        driver: pickDriver(RideType.sedan, 'demo-1'),
        rating: 5,
        reviewNote: 'Super comfortable morning commute!',
      ),
      Trip(
        id: 'demo-2',
        pickup: 'Koramangala 4th Block',
        drop: 'MG Road Metro',
        rideType: RideType.auto,
        fare: 108,
        originalFare: 120,
        discount: 12,
        promoCode: 'AUTO10',
        distanceKm: 8.2,
        paymentMethod: PaymentMethod.cash,
        status: RideStatus.completed,
        dateTime: now.subtract(const Duration(days: 1, hours: 2)),
        driver: pickDriver(RideType.auto, 'demo-2'),
        rating: 4,
      ),
      Trip(
        id: 'demo-3',
        pickup: 'Indiranagar 12th Main',
        drop: 'Kempegowda Int. Airport',
        rideType: RideType.sedan,
        fare: 685,
        originalFare: 685,
        discount: 0,
        distanceKm: 34.0,
        paymentMethod: PaymentMethod.card,
        status: RideStatus.completed,
        dateTime: now.subtract(const Duration(days: 2, hours: 5)),
        driver: pickDriver(RideType.sedan, 'demo-3'),
        rating: 5,
      ),
      Trip(
        id: 'demo-4',
        pickup: 'HSR Layout Sector 2',
        drop: 'Electronic City Phase 1',
        rideType: RideType.mini,
        fare: 214,
        originalFare: 214,
        discount: 0,
        distanceKm: 13.0,
        paymentMethod: PaymentMethod.wallet,
        status: RideStatus.completed,
        dateTime: now.subtract(const Duration(days: 3, hours: 1)),
        driver: pickDriver(RideType.mini, 'demo-4'),
        rating: 5,
      ),
      Trip(
        id: 'demo-5',
        pickup: 'Whitefield ITPL',
        drop: 'Marathahalli Bridge',
        rideType: RideType.bike,
        fare: 66,
        originalFare: 78,
        discount: 12,
        promoCode: 'BIKE15',
        distanceKm: 8.3,
        paymentMethod: PaymentMethod.upi,
        status: RideStatus.completed,
        dateTime: now.subtract(const Duration(days: 4, hours: 4)),
        driver: pickDriver(RideType.bike, 'demo-5'),
        rating: 4,
      ),
      Trip(
        id: 'demo-6',
        pickup: 'Jayanagar 4th Block',
        drop: 'UB City Mall',
        rideType: RideType.mini,
        fare: 162,
        originalFare: 162,
        discount: 0,
        distanceKm: 9.0,
        paymentMethod: PaymentMethod.upi,
        status: RideStatus.cancelled,
        dateTime: now.subtract(const Duration(days: 5)),
        driver: pickDriver(RideType.mini, 'demo-6'),
      ),
    ];
  }
}
