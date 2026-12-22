import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/colors.dart';
import '../../models/ride_type.dart';
import '../../models/trip_model.dart';
import '../../provider/dashboard_provider.dart';
import '../../provider/trip_provider.dart';
import '../booking/live_booking_screen.dart';
import '../budget/budget_insights_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../trips/add_trip_screen.dart';
import '../trips/trip_list_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _selectedIndex = 0;
  RideType? _prefillRideType;
  String? _prefillDrop;
  int _bookingKey = 0;

  void _navigateToTab(int index) {
    setState(() => _selectedIndex = index);
  }

  void _openQuickBook({RideType? rideType, String? drop}) {
    setState(() {
      _prefillRideType = rideType;
      _prefillDrop = drop;
      _bookingKey++;
      _selectedIndex = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = ref.watch(dashboardProvider).activeTripsCount;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    ref.listen<RideEvent?>(rideEventProvider, (previous, next) {
      if (next == null || previous?.sequence == next.sequence) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      if (messenger == null) return;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          content: Row(
            children: [
              Icon(next.status.icon, color: next.status.color, size: 18),
              const SizedBox(width: 10),
              Expanded(child: Text(next.message)),
            ],
          ),
          action: next.status.isActive
              ? SnackBarAction(
                  label: 'TRACK',
                  textColor: AppColors.primaryLight,
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            LiveBookingScreen(tripId: next.tripId),
                      ),
                    );
                  },
                )
              : null,
        ),
      );
    });

    final pages = <Widget>[
      DashboardScreen(
        onNavigateTab: _navigateToTab,
        onQuickBook: _openQuickBook,
      ),
      AddTripScreen(
        key: ValueKey('book_tab_$_bookingKey'),
        initialRideType: _prefillRideType,
        initialDrop: _prefillDrop,
        embeddedInTab: true,
        onBooked: (trip) {
          if (trip.status.isActive) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => LiveBookingScreen(tripId: trip.id),
              ),
            );
          } else {
            _navigateToTab(2);
          }
        },
      ),
      TripListScreen(
        onBookRide: () => _openQuickBook(),
      ),
      const BudgetInsightsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
              width: 1,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _navigateToTab,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: 'Home',
            ),
            const NavigationDestination(
              icon: Icon(Icons.add_location_alt_outlined),
              selectedIcon: Icon(Icons.add_location_alt_rounded),
              label: 'Book',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: activeCount > 0,
                backgroundColor: AppColors.success,
                label: Text('$activeCount'),
                child: const Icon(Icons.receipt_long_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: activeCount > 0,
                backgroundColor: AppColors.success,
                label: Text('$activeCount'),
                child: const Icon(Icons.receipt_long_rounded),
              ),
              label: 'Rides',
            ),
            const NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet_rounded),
              label: 'Insights',
            ),
          ],
        ),
      ),
    );
  }
}
