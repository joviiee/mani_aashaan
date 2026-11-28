import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mani_aashaan/models/category.dart';
import 'package:mani_aashaan/models/expense.dart';
import 'package:mani_aashaan/repository/expense_repository.dart';
import 'package:mani_aashaan/screens/analytics_detail_screen.dart';
import 'package:mani_aashaan/viewmodels/expense_viewmodel.dart';

class FakeExpenseRepository extends ExpenseRepository {
  List<Category> categories;
  List<Expense> expenses;
  double todayTotal;
  double weekTotal;
  double monthTotal;

  FakeExpenseRepository({
    this.categories = const [],
    this.expenses = const [],
    this.todayTotal = 250.0,
    this.weekTotal = 1250.0,
    this.monthTotal = 5000.0,
  });

  @override
  Future<List<Category>> getAllCategories() async => categories;

  @override
  Future<List<Expense>> getExpenses({
    DateTime? start,
    DateTime? end,
    int? category,
  }) async {
    return expenses.where((e) {
      if (start != null && e.timestamp.isBefore(start)) return false;
      if (end != null && e.timestamp.isAfter(end)) return false;
      if (category != null && e.category.value?.id != category) return false;
      return true;
    }).toList();
  }

  @override
  Future<double> getTodayTotal() async => todayTotal;

  @override
  Future<double> getWeekTotal() async => weekTotal;

  @override
  Future<double> getMonthTotal() async => monthTotal;
}

void main() {
  group('Analytics filterParamsProvider Tests (BUG-03)', () {
    test('filterParamsProvider default range is not zero-length', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final params = container.read(filterParamsProvider);
      expect(params.start.isBefore(params.end), isTrue);
      expect(params.end.difference(params.start).inDays, 1);
    });
  });

  group('Expense Viewmodel & Providers Tests', () {
    late FakeExpenseRepository fakeRepo;
    late Category foodCategory;
    late Expense foodExpense;

    setUp(() {
      foodCategory = Category(name: 'Food')..id = 1;
      foodExpense = Expense.create(
        amount: 300.0,
        title: 'Lunch',
        category: foodCategory,
        timestamp: DateTime(2026, 11, 4, 12, 0),
      );

      fakeRepo = FakeExpenseRepository(
        categories: [foodCategory],
        expenses: [foodExpense],
      );
    });

    test('categoriesProvider fetches categories from repository', () async {
      final container = ProviderContainer(
        overrides: [
          expenseRepoProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(container.dispose);

      final categories = await container.read(categoriesProvider.future);
      expect(categories.length, 1);
      expect(categories.first.name, 'Food');
    });

    test('expensesProvider filters by category and date range', () async {
      final container = ProviderContainer(
        overrides: [
          expenseRepoProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(container.dispose);

      final params = FilterParams(
        start: DateTime(2026, 11, 4),
        end: DateTime(2026, 11, 5),
        categoryId: 1,
      );

      final list = await container.read(expensesProvider(params).future);
      expect(list.length, 1);
      expect(list.first.title, 'Lunch');
      expect(list.first.amount, 300.0);
    });

    test('todayTotalProvider, weekTotalProvider, and monthTotalProvider return totals', () async {
      final container = ProviderContainer(
        overrides: [
          expenseRepoProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(container.dispose);

      final today = await container.read(todayTotalProvider.future);
      final week = await container.read(weekTotalProvider.future);
      final month = await container.read(monthTotalProvider.future);

      expect(today, 250.0);
      expect(week, 1250.0);
      expect(month, 5000.0);
    });

    test('bumping the revision refreshes totals and all cached expense lists',
        () async {
      final container = ProviderContainer(
        overrides: [
          expenseRepoProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(container.dispose);

      final params = FilterParams(
        start: DateTime(2026, 11, 4),
        end: DateTime(2026, 11, 5),
        categoryId: 1,
      );

      // Prime both the totals and the family cache.
      expect(await container.read(todayTotalProvider.future), 250.0);
      expect(
        (await container.read(expensesProvider(params).future)).length,
        1,
      );

      // Simulate a repository write and notify the providers.
      fakeRepo.todayTotal = 999.0;
      fakeRepo.expenses = [];
      container.read(expenseDataRevisionProvider.notifier).state++;

      expect(await container.read(todayTotalProvider.future), 999.0);
      expect(await container.read(expensesProvider(params).future), isEmpty);
    });
  });
}

