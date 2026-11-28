import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mani_aashaan/models/category.dart';
import 'package:mani_aashaan/models/expense.dart';
import 'package:mani_aashaan/repository/expense_repository.dart';
import 'package:mani_aashaan/screens/add_expense_screen.dart';
import 'package:mani_aashaan/screens/home_screen.dart';
import 'package:mani_aashaan/viewmodels/expense_viewmodel.dart';

class _FakeExpenseRepository extends ExpenseRepository {
  final List<int> deletedIds = [];
  final List<int?> requestedCategories = [];
  List<Expense> expenses = [];

  @override
  Future<List<Expense>> getExpenses({
    DateTime? start,
    DateTime? end,
    int? category,
  }) async {
    requestedCategories.add(category);
    return expenses;
  }

  @override
  Future<void> deleteExpense(int id) async {
    deletedIds.add(id);
  }
}

void main() {
  testWidgets('HomeScreen displays app bar, date selector and empty state', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith((ref) => []),
          expensesProvider.overrideWith((ref, params) => []),
        ],
        child: const MaterialApp(
          home: HomeScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('My Expenses'), findsOneWidget);
    expect(find.text('No expenses for this day'), findsOneWidget);
    expect(find.text('Add Expense'), findsOneWidget);
    expect(find.text('Analytics'), findsOneWidget);
    expect(find.text('Total: ₹0'), findsOneWidget);
  });

  testWidgets('HomeScreen renders expense items when data is available', (tester) async {
    final testCategory = Category(name: 'Shopping')..id = 1;
    final testExpense = Expense.create(
      amount: 450.0,
      title: 'Coffee Beans',
      category: testCategory,
      timestamp: DateTime.now(),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith((ref) => [testCategory]),
          expensesProvider.overrideWith((ref, params) => [testExpense]),
        ],
        child: const MaterialApp(
          home: HomeScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Coffee Beans'), findsOneWidget);
    expect(find.text('₹450'), findsOneWidget);
    expect(find.text('Total: ₹450'), findsOneWidget);
  });

  testWidgets('clears the category filter when that category is deleted',
      (tester) async {
    final food = Category(name: 'Food')..id = 1;
    final rent = Category(name: 'Rent')..id = 2;
    final categoryState = StateProvider<List<Category>>((ref) => [food, rent]);
    final repo = _FakeExpenseRepository();

    final container = ProviderContainer(
      overrides: [
        expenseRepoProvider.overrideWithValue(repo),
        categoriesProvider.overrideWith((ref) => ref.watch(categoryState)),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButton<Category>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Food').last);
    await tester.pumpAndSettle();

    expect(repo.requestedCategories.last, food.id);

    // Deleting the selected category invalidates categoriesProvider, and the
    // categories screen also bumps the expense revision after the cascade.
    final callsBeforeDelete = repo.requestedCategories.length;
    container.read(categoryState.notifier).state = [rent];
    await tester.pumpAndSettle();
    container.read(expenseDataRevisionProvider.notifier).state++;
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('All'), findsWidgets);
    expect(
      repo.requestedCategories
          .skip(callsBeforeDelete)
          .any((categoryId) => categoryId == null),
      isTrue,
    );
  });

  testWidgets('adding an expense uses the currently selected day',
      (tester) async {
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith((ref) => []),
          expensesProvider.overrideWith((ref, params) => []),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('${yesterday.day}'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Expense'));
    await tester.pumpAndSettle();

    final addScreen =
        tester.widget<AddExpenseScreen>(find.byType(AddExpenseScreen));
    expect(addScreen.initialDate, isNotNull);
    expect(
      DateUtils.isSameDay(addScreen.initialDate!, yesterday),
      isTrue,
    );
  });

  testWidgets('a dismissed expense is not rebuilt while the list refreshes',
      (tester) async {
    final category = Category(name: 'Food')..id = 1;
    final expense = Expense.create(
      amount: 120.0,
      title: 'Lunch',
      category: category,
      timestamp: DateTime.now(),
    );
    final fakeRepo = _FakeExpenseRepository();
    var providerCalls = 0;

    final container = ProviderContainer(
      overrides: [
        expenseRepoProvider.overrideWithValue(fakeRepo),
        categoriesProvider.overrideWith((ref) => [category]),
        expensesProvider.overrideWith((ref, params) {
          providerCalls++;
          if (providerCalls == 1) {
            return [expense];
          }
          // The real repository refresh is asynchronous and Riverpod keeps
          // showing the previous list while it is in flight.
          return Completer<List<Expense>>().future;
        }),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Lunch'), findsOneWidget);

    await tester.drag(find.text('Lunch'), const Offset(-500, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));

    expect(tester.takeException(), isNull);
    expect(fakeRepo.deletedIds, [expense.id]);
    expect(container.read(expenseDataRevisionProvider), 1);
    expect(find.text('Lunch'), findsNothing);
  });
}

