import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mani_aashaan/main.dart';
import 'package:mani_aashaan/viewmodels/expense_viewmodel.dart';

void main() {
  testWidgets('ExpenseApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith((ref) => []),
          expensesProvider.overrideWith((ref, params) => []),
        ],
        child: const ExpenseApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('My Expenses'), findsOneWidget);
    expect(find.text('Analytics'), findsOneWidget);
    expect(find.text('Add Expense'), findsOneWidget);
  });
}
