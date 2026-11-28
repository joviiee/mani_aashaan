import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mani_aashaan/models/category.dart';
import 'package:mani_aashaan/models/expense.dart';
import 'package:mani_aashaan/repository/expense_repository.dart';
import 'package:mani_aashaan/screens/add_expense_screen.dart';
import 'package:mani_aashaan/viewmodels/expense_viewmodel.dart';

class _SavingExpenseRepository extends ExpenseRepository {
  Expense? savedExpense;

  @override
  Future<int> createExpense(Expense e) async {
    savedExpense = e;
    return 1;
  }
}

void main() {
  testWidgets('AddExpenseScreen shows warning when categories are empty', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith((ref) => []),
        ],
        child: const MaterialApp(
          home: AddExpenseScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Add Expense'), findsOneWidget);
    expect(find.text('No categories. Create one first.'), findsOneWidget);
  });

  testWidgets('AddExpenseScreen validates form fields on submit', (tester) async {
    final cat = Category(name: 'Food')..id = 1;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith((ref) => [cat]),
        ],
        child: const MaterialApp(
          home: AddExpenseScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Expense Details'), findsOneWidget);
    expect(find.text('Title'), findsOneWidget);
    expect(find.text('Amount'), findsOneWidget);
    expect(find.text('Save Expense'), findsOneWidget);

    // Try saving without entering title and amount
    await tester.tap(find.text('Save Expense'));
    await tester.pumpAndSettle();

    expect(find.text('Enter title'), findsOneWidget);
    expect(find.text('Enter amount'), findsOneWidget);
  });

  testWidgets('saving an expense notifies expense-derived providers',
      (tester) async {
    final cat = Category(name: 'Food')..id = 1;
    final repo = _SavingExpenseRepository();
    final container = ProviderContainer(
      overrides: [
        expenseRepoProvider.overrideWithValue(repo),
        categoriesProvider.overrideWith((ref) => [cat]),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: AddExpenseScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final dropdownFinder = find.byType(DropdownButtonFormField<Category>);
    await tester.tap(dropdownFinder);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Food').last);
    await tester.pumpAndSettle();

    final textFields = find.byType(TextFormField);
    await tester.enterText(textFields.at(0), 'Lunch');
    await tester.enterText(textFields.at(1), '120');
    await tester.pump();

    await tester.tap(find.text('Save Expense'));
    await tester.pump();
    await tester.pump();

    expect(repo.savedExpense?.title, 'Lunch');
    expect(repo.savedExpense?.amount, 120.0);
    expect(container.read(expenseDataRevisionProvider), 1);
  });

  testWidgets('initialDate records the expense on the selected day',
      (tester) async {
    final cat = Category(name: 'Food')..id = 1;
    final repo = _SavingExpenseRepository();
    final pastDate = DateTime(2024, 3, 15);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          expenseRepoProvider.overrideWithValue(repo),
          categoriesProvider.overrideWith((ref) => [cat]),
        ],
        child: MaterialApp(home: AddExpenseScreen(initialDate: pastDate)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<Category>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Food').last);
    await tester.pumpAndSettle();

    final textFields = find.byType(TextFormField);
    await tester.enterText(textFields.at(0), 'Museum');
    await tester.enterText(textFields.at(1), '75');
    await tester.pump();

    await tester.tap(find.text('Save Expense'));
    await tester.pump();
    await tester.pump();

    expect(repo.savedExpense, isNotNull);
    expect(DateUtils.isSameDay(repo.savedExpense!.timestamp, pastDate), isTrue);
    expect(repo.savedExpense!.timestamp.year, 2024);
    expect(repo.savedExpense!.timestamp.month, 3);
    expect(repo.savedExpense!.timestamp.day, 15);
  });
}

