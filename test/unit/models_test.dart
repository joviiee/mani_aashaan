import 'package:flutter_test/flutter_test.dart';
import 'package:mani_aashaan/models/category.dart';
import 'package:mani_aashaan/models/expense.dart';
import 'package:mani_aashaan/viewmodels/expense_viewmodel.dart';

void main() {
  group('FilterParams Tests', () {
    test('FilterParams equality and hashCode work correctly', () {
      final start = DateTime(2026, 11, 4);
      final end = DateTime(2026, 11, 5);

      final param1 = FilterParams(start: start, end: end, categoryId: 1);
      final param2 = FilterParams(start: start, end: end, categoryId: 1);
      final param3 = FilterParams(start: start, end: end, categoryId: 2);

      expect(param1, equals(param2));
      expect(param1.hashCode, equals(param2.hashCode));
      expect(param1 == param3, isFalse);
      expect(param1.props, [start, end, 1]);
    });
  });

  group('Category Model Tests (BUG-08, BUG-14)', () {
    test('Category constructor sets default values properly', () {
      final category = Category(name: 'Groceries');

      expect(category.name, 'Groceries');
      expect(category.isClosable, isFalse);
      expect(category.isRecurring, isFalse);
      expect(category.extraParams, isEmpty);
      expect(category.colorHex, isNull);
      expect(category.icon, isNull);
    });

    test('Category id equality and hashCode work as expected', () {
      final cat1 = Category(name: 'Food')..id = 10;
      final cat2 = Category(name: 'Dining')..id = 10;
      final cat3 = Category(name: 'Food')..id = 20;

      expect(cat1 == cat2, isTrue);
      expect(cat1.hashCode, equals(cat2.hashCode));
      expect(cat1 == cat3, isFalse);
    });

    test('CategoryField embedded model initializes correctly', () {
      final field = CategoryField(
        name: 'litres',
        type: 'number',
        required: true,
      );

      expect(field.name, 'litres');
      expect(field.type, 'number');
      expect(field.required, isTrue);
    });
  });

  group('Expense Model Tests', () {
    test('Expense.create creates expense with defaults and category link', () {
      final category = Category(name: 'Fuel')..id = 5;
      final now = DateTime(2026, 11, 4, 10, 30);

      final extra = ExpenseExtraValue(
        fieldName: 'litres',
        type: 'number',
        value: '15.5',
      );

      final expense = Expense.create(
        amount: 1500.0,
        title: 'Petrol',
        category: category,
        timestamp: now,
        notes: 'Shell station',
        extraValues: [extra],
      );

      expect(expense.amount, 1500.0);
      expect(expense.title, 'Petrol');
      expect(expense.category.value, equals(category));
      expect(expense.timestamp, equals(now));
      expect(expense.notes, 'Shell station');
      expect(expense.extraValues.length, 1);
      expect(expense.extraValues.first.fieldName, 'litres');
      expect(expense.extraValues.first.value, '15.5');
    });

    test('Expense.create defaults timestamp to current time when null', () {
      final category = Category(name: 'Misc')..id = 1;
      final before = DateTime.now().subtract(const Duration(seconds: 1));
      final expense = Expense.create(
        amount: 250.0,
        title: 'Snacks',
        category: category,
      );
      final after = DateTime.now().add(const Duration(seconds: 1));

      expect(expense.timestamp.isAfter(before), isTrue);
      expect(expense.timestamp.isBefore(after), isTrue);
      expect(expense.notes, isNull);
      expect(expense.extraValues, isEmpty);
    });
  });
}

