# 🐛 Bug Report & Fixes — `mani_aashaan`

> **Analysed:** 2026-11-04  
> **Stack:** Flutter · Riverpod 2 · Isar 3  
> **Verification:** `flutter analyze` → **0 issues**; `flutter test` → **46 tests passed**

---

## Executive summary

| Severity | Found | Fixed | Rejected |
|----------|------:|------:|---------:|
| 🔴 Critical | 3 | 3 | — |
| 🟠 High | 8 | 8 | — |
| 🟡 Medium | 9 | 9 | — |
| 🔵 Low / quality | 9 | 9 | — |
| ⚪ Investigated, not a bug | 1 | 0 | 1 (BUG-01) |

The original scan’s fixes were retained and verified. A second pass found additional
runtime bugs that were not in the first report, most importantly:

1. **Analytics totals were cached forever** after adding/deleting expenses.
2. **A swiped-away `Dismissible` caused a Flutter assertion** while the list refreshed.
3. **`setState()` could run after disposal** when leaving the category editor early.

All are now fixed and covered by regression tests. A follow-up user report also found
that expenses added while browsing a past day were saved with today’s date (BUG-30).

---

## 🔴 Critical

### BUG-02 · Weekly total missed Monday expenses / included next Monday
**File:** `lib/repository/expense_repository.dart` (`getWeekTotal`)

`start` was derived from `DateTime.now()` including the current time-of-day, so a
Monday 14:30 start excluded Monday morning expenses. `DateTime.add(Duration(days: 7))`
also drifts across DST.

**Fix:** use calendar helpers (`startOfWeek`, `addCalendarDays`) in
`lib/utils/date_ranges.dart`. The same helpers now drive today/month ranges,
`getLast14Days`, analytics date filters and weekly range formatting.

**Tests:** `test/unit/repository_logic_test.dart`, `test/unit/date_ranges_test.dart`,
`test/unit/utils_test.dart`.

---

### BUG-03 · `filterParamsProvider` default had a zero-length range
**File:** `lib/screens/analytics_detail_screen.dart`

Default state was `start == end`. The detail screen normally overrides it, but any
other consumer (tests, hot reload, future screens) would get zero results.

**Fix:** default to today, `[startOfDay(now), startOfDay(now) + 1 day)`.
**Test:** `filterParamsProvider default range is not zero-length` in
`test/unit/viewmodels_test.dart`.

---

### BUG-04 · Deleting a category left orphaned expenses
**File:** `lib/repository/expense_repository.dart` (`deleteCategory`)

Only the category row was deleted, leaving `IsarLink` references dangling.

**Fix:** the delete transaction now removes every expense whose category link
matches the deleted category, then deletes the category.
**Test:** covered by the UI regression test for the category filter plus code
inspection; this requires a native Isar database and is not run in the pure Dart
test suite.

---

## 🟠 High

### BUG-05 · `getExpenses` never loaded lazy category links
**File:** `lib/repository/expense_repository.dart`

`IsarLink`s are lazy, so `expense.category.value` was `null` in every list.

**Fix:** `await Future.wait(result.map((e) => e.category.load()))` before returning.
**Test:** `HomeScreen renders expense items when data is available` and the
analytics-detail widget tests render category names from loaded links.

---

### BUG-06 · `_selectedCategory` mutated directly during `build`
**File:** `lib/screens/add_expense_screen.dart`

The selected category was reassigned inside `build`, and the dropdown had no
stable identity when the category changed.

**Fix:** synchronise via a post-frame `setState`, key the form field by category id,
and set up the custom-field controllers in the same update.
**Test:** existing add-expense widget tests plus `flutter analyze`.

---

### BUG-07 · Selecting “All” in the analytics category filter did nothing
**File:** `lib/screens/analytics_detail_screen.dart`

`if (category != null)` could never clear the previous category.

**Fix:** added `clearCategory` handling:
`_updateFilter(category: c, clearCategory: c == null)`.
**Test:** `AnalyticsDetailScreen category filter supports selecting All (BUG-07)`
now asserts that the repository is called with `category == null`.

---

### BUG-19 · Analytics totals and cached expense lists were never refreshed
**Files:** `lib/viewmodels/expense_viewmodel.dart`,
`lib/screens/add_expense_screen.dart`, `lib/screens/home_screen.dart`,
`lib/screens/categories_screen.dart`

`todayTotalProvider`, `weekTotalProvider`, `monthTotalProvider` and each
`expensesProvider(FilterParams)` instance are `FutureProvider`s. They cached their
first result. Adding an expense invalidated only the currently visible list, and
deleting a category did not invalidate any totals. Analytics could display old
numbers indefinitely.

**Fix:** introduced `expenseDataRevisionProvider` and `notifyExpenseDataChanged(ref)`.
Every expense-derived provider watches the revision, and all create/delete/undo/
category-cascade paths bump it. One notification invalidates every cached filter
combination **and** all three totals.

**Tests:** `bumping the revision refreshes totals and all cached expense lists`
(unit) and the two category/dismiss widget regression tests.

---

### BUG-20 · Home kept filtering by a category after it was deleted
**File:** `lib/screens/home_screen.dart`

If the selected category was removed, `_selectedCategory` still held a stale object.
The list stayed filtered by the deleted category id (empty results), and the
dropdown could be handed a value absent from its items.

**Fix:** `ref.listen(categoriesProvider)` clears the selection and rebuilds
`_filterParams` when the selected id disappears. The dropdown also clamps its
`value` to an id that exists in the current item list.
**Test:** `clears the category filter when that category is deleted`.

---

### BUG-21 · Dismissed expense could remain in the widget tree
**File:** `lib/screens/home_screen.dart`

`onDismissed` awaited a database delete and an async provider refresh. Riverpod’s
`AsyncValue.when` keeps the previous list while refreshing, so the already-dismissed
`Dismissible` was rebuilt and Flutter threw:

> A dismissed Dismissible widget is still part of the tree.

**Fix:** track dismissed expense ids locally, filter them out immediately, restore
the id on undo/failure, and show a snackbar with Undo.
**Test:** `a dismissed expense is not rebuilt while the list refreshes`
(this test fails with the production `FlutterError` when the fix is removed).

---

### BUG-22 · `setState()` after disposal in the category editor
**File:** `lib/screens/edit_category_screen.dart`

`_loadCategoryIfNeeded()` awaited the repository, then called `setState` without a
`mounted` check. Leaving the screen while the query was in flight crashed.
The same method also treated a missing category as a blank “create” form.

**Fix:** `mounted` checks after every await, error handling, and a “Category no longer
exists” path that pops the screen.
**Tests:** `does not touch state when loading finishes after disposal`.

---

### BUG-23 · Add-expense custom fields leaked controllers / could crash
**File:** `lib/screens/add_expense_screen.dart`

- `_setupCustomFields` replaced `TextEditingController`s without disposing them.
- If the selected category changed automatically, the old controllers were reused for
  a new parameter set; `_customFieldControllers[field.name]!` could throw.
- A missing boolean value was saved as the string `"null"`.

**Fix:** dispose stale controllers after the frame, re-run setup whenever the selected
category changes, guard the saved boolean with `?? false`.
**Test:** existing add-expense widget tests plus static analysis.

---

### BUG-30 · Adding an expense on a past day saved it with today’s date
**Files:** `lib/screens/home_screen.dart`, `lib/screens/add_expense_screen.dart`

The home screen always opened `AddExpenseScreen` with no date argument, and the add
screen initialised `_selectedTimestamp` to `DateTime.now()`. Selecting an earlier day
on the home page therefore still recorded new expenses under today.

**Fix:** `AddExpenseScreen` accepts an optional `initialDate`; the home screen passes
the day currently being viewed. The add screen keeps that calendar day but preserves
the current time of day, so the timestamp is editable and behaves the same as before
when today is selected.

**Tests:** `test/widget/home_screen_test.dart` (`adding an expense uses the currently
selected day`) and `test/widget/add_expense_screen_test.dart` (`initialDate records the
expense on the selected day`).

---

## 🟡 Medium

### BUG-01 · “`_updateFilter` invalidates old params” — **rejected**
**File:** `lib/screens/home_screen.dart`

The first report claimed a race because `ref.invalidate` was outside `setState`.
`setState` executes its callback synchronously, so `_filterParams` is already the new
value when `invalidate` runs. There is no stale-key race; moving the call inside
`setState` would not change behaviour. No code change was made for this item.

---

### BUG-08 · `Category.id` was nullable
**Fix:** changed to `Id id = Isar.autoIncrement;`, matching `Expense`.
**Test:** `Category id equality and hashCode work as expected`.

### BUG-09 · Deprecated `withOpacity`
**Fix:** replaced with `withValues(alpha: ...)` throughout.
**Test:** analyzer (`deprecated_member_use`) is clean.

### BUG-10 · Duplicate `ref.watch` subscriptions
**Fix:** `build` passes the watched `AsyncValue`s into `_buildFilterRow`.

### BUG-11 · `SizedBox(height: 8)` inside a `Row`
**Fix:** changed to `SizedBox(width: 8)`.

### BUG-12 · Unpadded custom date values
**Fix:** `DateFormat('yyyy-MM-dd')`.
**Test:** add-expense widget tests render the screen without errors.

### BUG-13 · `print` statements in production code
**Fix:** removed from the repository.

### BUG-14 · Dead `Category.create` constructor
**Fix:** removed; callers use `Category(...)`.

### BUG-15 · Unused `capitalize()` extension
**Fix:** analytics detail title now uses `widget.period.capitalize()`.
**Test:** `AnalyticsDetailScreen capitalizes title and renders data (BUG-15)` and
`StringCasingExtension Tests`.

### BUG-24 · Custom date picker wrote to a disposed controller
**File:** `lib/screens/add_expense_screen.dart`  
**Fix:** check `mounted` after `showDatePicker` before writing the controller text.

### BUG-25 · Concurrent Isar opens could throw
**File:** `lib/data/isar_service.dart`  
Two providers can call `IsarService.open()` simultaneously at startup. Both could see
an empty instance list and call `Isar.open()` twice.
**Fix:** single-flight in-flight future (`_opening`), plus `close()` now finds an
existing instance even if `_isar` was not synced.

### BUG-26 · Calendar arithmetic used `Duration(days: ...)`
**Files:** repository, home date selector, analytics filters, `time_utils.dart`  
`Duration` is absolute time, not calendar days; DST transitions can land on the wrong
day/time. `getExpenses` also defaulted `end` to “now”, excluding the rest of today.
**Fix:** new `lib/utils/date_ranges.dart` with `startOfDay`, `addCalendarDays`,
`startOfWeek`, `startOfMonth`, `endOfMonthExclusive`; all ranges and weekly formatting
use it. `getExpenses` defaults to `[today 00:00, tomorrow 00:00)`.
**Tests:** `test/unit/date_ranges_test.dart` and updated
`test/unit/repository_logic_test.dart`.

### BUG-27 · Category deletion dialog did not mention cascading expense deletion
**File:** `lib/screens/categories_screen.dart`  
**Fix:** dialog now explicitly warns that all expenses in the category will also be
permanently deleted.
**Test:** `CategoriesScreen displays category list and delete confirmation dialog`.

---

## 🔵 Low / code quality

### BUG-16 · Isar inspector always enabled
**Fix:** `inspector: kDebugMode`.

### BUG-17 · `IsarService._isar` could go out of sync
**Fix:** assign `_isar` whenever an existing instance is reused; `close()` also
recovers an instance from `Isar.getInstance()`.

### BUG-18 · “Clear” erased the category name while editing
**Fix:** renamed to “Clear Field”; it now clears only the parameter input fields.
**Test:** `EditCategoryScreen Clear Field does not clear category name (BUG-18)`.

### BUG-28 · Duplicate custom parameter names
**File:** `lib/screens/edit_category_screen.dart`  
Duplicate names overwrote each other’s controller/value in the add-expense form.
**Fix:** case-insensitive duplicate check with a snackbar.

### BUG-29 · Long category names could overflow the expense row
**File:** `lib/screens/home_screen.dart`  
**Fix:** category text is wrapped in `Flexible` with ellipsis.

### Residual notes (not blocking)
- Repository code paths that need Isar (`deleteCategory` cascade, link loading) are
  covered by code review; the test suite uses repository fakes because Isar’s native
  core is not available for the Linux `flutter test` VM.
- `ExpenseRepository.deleteCategory` is destructive by design. A future undo/trash
  feature should replace the hard cascade.
- `AnalyticsDetailScreen`’s pie legend shows only the first four category entries; it
  could sort by amount if desired.

---

## Test coverage added / updated

| Test file | Regression covered |
|-----------|--------------------|
| `test/unit/date_ranges_test.dart` | Calendar ranges, Monday/Sunday, month/year rollover, midnight |
| `test/unit/repository_logic_test.dart` | Weekly/today/month ranges via production helpers |
| `test/unit/viewmodels_test.dart` | `filterParamsProvider`; revision refreshes totals + family cache |
| `test/unit/utils_test.dart` | `capitalize`, weekly date formatting |
| `test/widget/home_screen_test.dart` | Deleted category clears filter; dismissed item stays out of tree; delete bumps revision; add uses the selected day |
| `test/widget/add_expense_screen_test.dart` | Saving an expense validates input and bumps the revision; `initialDate` seeds the saved date |
| `test/widget/analytics_detail_screen_test.dart` | Selecting “All” clears `categoryId` |
| `test/widget/edit_category_screen_test.dart` | Clear-field safety; no `setState` after disposal |
| `test/widget/categories_screen_test.dart` | Cascade-delete warning |
| `test/widget_test.dart` | App smoke test |

### Commands run

```bash
flutter analyze          # No issues found
flutter test             # 46 tests passed
```

The `Dismissible` regression test was additionally verified to fail with the old
behaviour (`A dismissed Dismissible widget is still part of the tree`), confirming it
actually guards the fix.
