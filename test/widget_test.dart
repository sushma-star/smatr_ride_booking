import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_ridebooking/app.dart';
import 'package:smart_ridebooking/services/storage_service.dart';

void main() {
  testWidgets(
      'Smart Ride app renders all 4 tabs, loads sample data, and toggles dark mode',
      (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    await StorageService.init();

    await tester.pumpWidget(const ProviderScope(child: MyApp()));
    await tester.pumpAndSettle();

    expect(find.text('Smart Ride'), findsOneWidget);
    expect(find.text('Quick Book'), findsOneWidget);

    // Scroll down on Dashboard until the Sample Data button is visible
    await tester.scrollUntilVisible(
      find.text('Sample Data'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Ready for your first ride?'), findsOneWidget);

    // Drag slightly more so the button is comfortably above the bottom bar
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -180));
    await tester.pumpAndSettle();

    // Tap "Sample Data" button to populate demo trips
    await tester.tap(find.text('Sample Data'));
    await tester.pumpAndSettle();

    // Switch to Book tab
    await tester.tap(find.text('Book'));
    await tester.pumpAndSettle();
    expect(find.text('Choose Ride Type'), findsOneWidget);
    expect(find.text('Fare Estimator'), findsOneWidget);

    // Switch to Rides tab
    await tester.tap(find.text('Rides'));
    await tester.pumpAndSettle();
    expect(find.text('Ride History'), findsOneWidget);
    expect(find.text('Indiranagar 12th Main'), findsWidgets);

    // Open Live/Ride Summary screen by tapping a ride card
    await tester.tap(find.text('Indiranagar 12th Main').first);
    await tester.pumpAndSettle();
    expect(find.text('Ride Summary'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Rate Your Ride'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Rate Your Ride'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Switch to Insights tab
    await tester.tap(find.text('Insights'));
    await tester.pumpAndSettle();
    expect(find.text('Budget & Insights'), findsOneWidget);
    expect(find.text('Last 7 Days Spending'), findsOneWidget);

    // Toggle dark mode from Insights AppBar
    await tester.tap(find.byTooltip('Toggle Theme'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.light_mode_rounded), findsWidgets);
  });
}
