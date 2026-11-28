import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mani_aashaan/models/category.dart';
import 'package:mani_aashaan/screens/categories_screen.dart';
import 'package:mani_aashaan/viewmodels/expense_viewmodel.dart';

void main() {
  testWidgets('CategoriesScreen shows empty state when list is empty', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith((ref) => []),
        ],
        child: const MaterialApp(
          home: CategoriesScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('No categories available'), findsOneWidget);
    expect(find.text('Add Category'), findsOneWidget);
  });

  testWidgets('CategoriesScreen displays category list and delete confirmation dialog', (tester) async {
    final cat1 = Category(name: 'Rent', isClosable: true)..id = 1;
    final cat2 = Category(name: 'Groceries', isClosable: false)..id = 2;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith((ref) => [cat1, cat2]),
        ],
        child: const MaterialApp(
          home: CategoriesScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Rent'), findsOneWidget);
    expect(find.text('Closable'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Consumption'), findsOneWidget);

    // Tap delete button on the first category
    final deleteButtons = find.byIcon(Icons.delete_rounded);
    expect(deleteButtons, findsNWidgets(2));
    await tester.tap(deleteButtons.first);
    await tester.pumpAndSettle();

    // Verify dialog appears
    expect(find.text('Delete Category'), findsOneWidget);
    expect(
      find.textContaining(
        'All expenses recorded under this category will also be permanently deleted.',
      ),
      findsOneWidget,
    );

    // Tap Cancel
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Delete Category'), findsNothing);
  });
}

