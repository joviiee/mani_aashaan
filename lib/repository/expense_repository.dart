import 'package:isar/isar.dart';
import '../data/isar_service.dart';
import '../models/expense.dart';
import '../models/category.dart';
import '../utils/date_ranges.dart';

class ExpenseRepository {
  Future<Isar> _db() => IsarService.open();

  // ─────────────── CATEGORY CRUD ───────────────
  Future<int> createCategory(Category c) async {
    final isar = await _db();
    return await isar.writeTxn<int>(() async {
      return await isar.categorys.put(c);
    });
  }

  Future<List<Category>> getAllCategories() async {
    final isar = await _db();
    return await isar.categorys.where().findAll();
  }

  Future<Category?> getCategoryById(Id id) async {
    final isar = await _db();
    return await isar.categorys.get(id);
  }

  /// BUG-04 fix: also delete all expenses linked to the category to avoid
  /// orphaned/dangling IsarLink references.
  Future<void> deleteCategory(Id id) async {
    final isar = await _db();
    await isar.writeTxn(() async {
      // Delete all expenses that belong to this category first
      final orphaned = await isar.expenses
          .filter()
          .category((c) => c.idEqualTo(id))
          .findAll();
      await isar.expenses.deleteAll(orphaned.map((e) => e.id).toList());
      await isar.categorys.delete(id);
    });
  }

  /// Update existing Category
  /// BUG-08 fix: id is now non-nullable — no more ?? -1 fallback needed.
  Future<void> updateCategory(Category updatedCategory) async {
    final isar = await _db();
    await isar.writeTxn(() async {
      final existing = await isar.categorys.get(updatedCategory.id);
      if (existing == null) {
        throw Exception('Category with ID ${updatedCategory.id} not found');
      }

      existing.name = updatedCategory.name;
      existing.colorHex = updatedCategory.colorHex;
      existing.icon = updatedCategory.icon;
      existing.isClosable = updatedCategory.isClosable;
      existing.isRecurring = updatedCategory.isRecurring;
      existing.extraParams = updatedCategory.extraParams;

      await isar.categorys.put(existing);
    });
  }

  // ─────────────── EXPENSE CRUD ───────────────
  Future<int> createExpense(Expense e) async {
    final isar = await _db();
    return await isar.writeTxn<int>(() async {
      await isar.expenses.put(e);
      await e.category.save(); // save link
      return e.id;
    });
  }

  /// BUG-05 fix: eagerly load category links after findAll() so that
  /// expense.category.value is never null in the UI.
  Future<List<Expense>> getExpenses({
    DateTime? start,
    DateTime? end,
    int? category,
  }) async {
    final isar = await _db();

    final now = DateTime.now();
    start ??= startOfDay(now);
    end ??= addCalendarDays(start, 1);

    final q = isar.expenses.filter().timestampBetween(start, end);
    final List<Expense> result;
    if (category != null) {
      result = await q.category((c) => c.idEqualTo(category)).findAll();
    } else {
      result = await q.findAll();
    }

    // BUG-05 fix: load lazy IsarLinks so category.value is populated
    await Future.wait(result.map((e) => e.category.load()));
    return result;
  }

  Future<void> deleteExpense(int id) async {
    final isar = await _db();
    await isar.writeTxn(() async {
      await isar.expenses.delete(id);
    });
  }

  Future<double> getTotalSpentBetween(DateTime start, DateTime end) async {
    final isar = await _db();
    final expenses =
        await isar.expenses.filter().timestampBetween(start, end).findAll();
    await Future.wait(expenses.map((e) => e.category.load()));
    return expenses.fold<double>(0.0, (sum, e) => sum + e.amount);
  }

  Future<double> getTodayTotal() async {
    final now = DateTime.now();
    final start = startOfDay(now);
    final end = addCalendarDays(start, 1);
    return await getTotalSpentBetween(start, end);
  }

  /// BUG-02 fix: use midnight of Monday as start, not `now` with time-of-day.
  /// Previous code caused Monday morning expenses to be missed, and partial
  /// next-Monday expenses to be included.
  Future<double> getWeekTotal() async {
    final start = startOfWeek(DateTime.now());
    final end = addCalendarDays(start, 7);
    return await getTotalSpentBetween(start, end);
  }

  Future<double> getMonthTotal() async {
    final now = DateTime.now();
    final start = startOfMonth(now);
    final end = endOfMonthExclusive(now);
    return await getTotalSpentBetween(start, end);
  }
}
