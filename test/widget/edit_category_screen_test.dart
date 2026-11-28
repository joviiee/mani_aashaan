import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mani_aashaan/models/category.dart';
import 'package:mani_aashaan/repository/expense_repository.dart';
import 'package:mani_aashaan/screens/edit_category_screen.dart';
import 'package:mani_aashaan/viewmodels/expense_viewmodel.dart';

class _SlowCategoryRepository extends ExpenseRepository {
  final Completer<Category?> completer = Completer<Category?>();

  @override
  Future<Category?> getCategoryById(int id) => completer.future;
}

void main() {
  testWidgets('EditCategoryScreen renders form and allows adding custom parameter', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: EditCategoryScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Create Category'), findsOneWidget);
    expect(find.text('Category Name'), findsOneWidget);
    expect(find.text('Closable'), findsOneWidget);
    expect(find.text('Recurring'), findsOneWidget);
    expect(find.text('Add Parameter'), findsOneWidget);

    // Enter parameter name
    final paramField = find.widgetWithText(TextField, 'Parameter Name');
    await tester.enterText(paramField, 'mileage');
    await tester.pumpAndSettle();

    // Scroll down and tap Add Parameter
    await tester.ensureVisible(find.text('Add Parameter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Parameter'));
    await tester.pumpAndSettle();

    expect(find.text('mileage'), findsOneWidget);
    expect(find.text('Type: string  •  Required: No'), findsOneWidget);
  });

  testWidgets('EditCategoryScreen Clear Field does not clear category name (BUG-18)', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: EditCategoryScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Enter category name
    final nameField = find.widgetWithText(TextField, 'Category Name');
    await tester.enterText(nameField, 'Vehicle');
    await tester.pumpAndSettle();

    // Enter parameter name
    final paramField = find.widgetWithText(TextField, 'Parameter Name');
    await tester.enterText(paramField, 'fuel_litres');
    await tester.pumpAndSettle();

    // Scroll down to make Clear Field button visible
    await tester.ensureVisible(find.text('Clear Field'));
    await tester.pumpAndSettle();

    // Tap 'Clear Field'
    await tester.tap(find.text('Clear Field'));
    await tester.pumpAndSettle();

    // Category name must still be intact (BUG-18 fix)
    expect(find.text('Vehicle'), findsOneWidget);
    // Parameter name input should be cleared
    expect(find.text('fuel_litres'), findsNothing);
  });

  testWidgets('does not touch state when loading finishes after disposal',
      (tester) async {
    final repo = _SlowCategoryRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          expenseRepoProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(
          home: EditCategoryScreen(categoryId: 1),
        ),
      ),
    );
    await tester.pump();

    // Navigate away while getCategoryById is still in flight.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          expenseRepoProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(home: SizedBox()),
      ),
    );

    repo.completer.complete(null);
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
