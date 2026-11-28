import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mani_aashaan/screens/analytics_screen.dart';
import 'package:mani_aashaan/viewmodels/expense_viewmodel.dart';

void main() {
  testWidgets('AnalyticsScreen displays spending cards and amounts', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          todayTotalProvider.overrideWith((ref) => 150.0),
          weekTotalProvider.overrideWith((ref) => 1200.0),
          monthTotalProvider.overrideWith((ref) => 5400.0),
        ],
        child: const MaterialApp(
          home: AnalyticsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Analytics Overview'), findsOneWidget);
    expect(find.text('Spending Summary'), findsOneWidget);
    expect(find.text("Today's Spend"), findsOneWidget);
    expect(find.text("This Week's Spend"), findsOneWidget);
    expect(find.text("This Month's Spend"), findsOneWidget);

    expect(find.text('₹150.00'), findsOneWidget);
    expect(find.text('₹1200.00'), findsOneWidget);
    expect(find.text('₹5400.00'), findsOneWidget);
  });
}

