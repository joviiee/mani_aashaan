import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mani_aashaan/models/category.dart';
import 'package:mani_aashaan/models/expense.dart';
import 'package:mani_aashaan/repository/expense_repository.dart';
import 'package:mani_aashaan/screens/analytics_detail_screen.dart';
import 'package:mani_aashaan/viewmodels/expense_viewmodel.dart';

class _RecordingExpenseRepository extends ExpenseRepository {
  final List<int?> requestedCategories = [];

  @override
  Future<List<Expense>> getExpenses({
    DateTime? start,
    DateTime? end,
    int? category,
  }) async {
    requestedCategories.add(category);
    return [];
  }
}

void main() {
  testWidgets('AnalyticsDetailScreen capitalizes title and renders data (BUG-15)', (tester) async {
    final cat = Category(name: 'Travel')..id = 2;
    final exp = Expense.create(
      amount: 120.0,
      title: 'Bus Ticket',
      category: cat,
      timestamp: DateTime.now(),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith((ref) => [cat]),
          expensesProvider.overrideWith((ref, params) => [exp]),
        ],
        child: const MaterialApp(
          home: AnalyticsDetailScreen(period: 'daily'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify title is capitalized via BUG-15 fix
    expect(find.text('Daily Analysis'), findsOneWidget);
    expect(find.text('Bus Ticket'), findsOneWidget);
    expect(find.text('₹120.00'), findsWidgets);
  });

  testWidgets('AnalyticsDetailScreen category filter supports selecting All (BUG-07)', (tester) async {
    final cat = Category(name: 'Utilities')..id = 3;
    final repo = _RecordingExpenseRepository();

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
        child: const MaterialApp(
          home: AnalyticsDetailScreen(period: 'monthly'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Monthly Analysis'), findsOneWidget);
    expect(find.text('Pick'), findsOneWidget);

    // Tap dropdown to open it
    final dropdownFinder = find.byType(DropdownButtonFormField<Category>);
    expect(dropdownFinder, findsOneWidget);
    await tester.tap(dropdownFinder);
    await tester.pumpAndSettle();

    // Tap 'Utilities'
    await tester.tap(find.text('Utilities').last);
    await tester.pumpAndSettle();
    expect(repo.requestedCategories.last, cat.id);

    // Reopen dropdown and select 'All' (BUG-07 test)
    await tester.tap(dropdownFinder);
    await tester.pumpAndSettle();
    await tester.tap(find.text('All').last);
    await tester.pumpAndSettle();

    // Selecting All must actually clear the category filter. The original
    // "All" family instance is cached, so force a refetch to observe it.
    final callsBeforeRefresh = repo.requestedCategories.length;
    container.read(expenseDataRevisionProvider.notifier).state++;
    await tester.pumpAndSettle();

    expect(repo.requestedCategories.last, isNull);
    expect(repo.requestedCategories.skip(callsBeforeRefresh).isNotEmpty, isTrue);
    expect(find.text('Monthly Analysis'), findsOneWidget);
  });

  testWidgets('weekly period label does not overflow on a narrow screen',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith((ref) => []),
          expensesProvider.overrideWith((ref, params) => []),
        ],
        child: const MaterialApp(
          home: AnalyticsDetailScreen(period: 'weekly'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    final periodFinder = find.textContaining(' – ');
    expect(periodFinder, findsOneWidget);
    final periodParagraph = tester.renderObject<RenderParagraph>(periodFinder);
    expect(periodParagraph.didExceedMaxLines, isFalse, reason: 'the weekly period label should fit without truncation');
  });
}

