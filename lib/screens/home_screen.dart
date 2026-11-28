import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../viewmodels/expense_viewmodel.dart';
import '../models/expense.dart';
import '../models/category.dart';
import '../main.dart';
import '../utils/category_icons.dart';
import '../utils/date_ranges.dart';
import 'add_expense_screen.dart';
import 'categories_screen.dart';
import 'analytics_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _dateScrollController = ScrollController();

  DateTime _selectedDate = DateTime.now();
  Category? _selectedCategory;

  /// Expenses that were swiped away and must not be rendered again while the
  /// async provider refreshes. Without this, Flutter asserts that a dismissed
  /// Dismissible is still part of the tree.
  final Set<int> _dismissedExpenseIds = <int>{};

  late FilterParams _filterParams;

  @override
  void initState() {
    super.initState();
    _filterParams = _getFilterParams();

    // Scroll to the latest date (rightmost)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_dateScrollController.hasClients) {
        _dateScrollController.jumpTo(
          _dateScrollController.position.maxScrollExtent,
        );
      }
    });
  }

  @override
  void dispose() {
    _dateScrollController.dispose();
    super.dispose();
  }

  FilterParams _getFilterParams() {
    final start = startOfDay(_selectedDate);
    final end = addCalendarDays(start, 1);
    return FilterParams(
      start: start,
      end: end,
      categoryId: _selectedCategory?.id,
    );
  }

  void _updateFilter() {
    setState(() {
      _filterParams = _getFilterParams();
    });
    ref.invalidate(expensesProvider(_filterParams));
  }

  List<DateTime> getLast14Days() {
    final now = DateTime.now();
    return List.generate(14, (i) => addCalendarDays(now, -i))
        .reversed
        .toList();
  }

  Future<void> _pickCustomDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.violetPrimary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      if (!mounted) return;
      setState(() => _selectedDate = picked);
      _updateFilter();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categoriesAsync = ref.watch(categoriesProvider);
    final expensesAsync = ref.watch(expensesProvider(_filterParams));

    // If the selected category is deleted elsewhere, clear the filter instead
    // of handing DropdownButton a value that no longer exists in its items
    // (which throws an assertion and breaks the screen).
    ref.listen<AsyncValue<List<Category>>>(categoriesProvider, (_, next) {
      final cats = next.valueOrNull;
      final selected = _selectedCategory;
      if (cats == null || selected == null) return;
      if (cats.any((c) => c.id == selected.id)) return;

      setState(() {
        _selectedCategory = null;
        _filterParams = _getFilterParams();
      });
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: AppGradients.primary,
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(28),
              bottomRight: Radius.circular(28),
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x266B21A8),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.4),
                  width: 1.5,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/logo.png',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const Icon(Icons.account_balance_wallet_rounded, size: 18, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text('My Expenses', style: theme.appBarTheme.titleTextStyle),
          ],
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(28),
            bottomRight: Radius.circular(28),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Select Date',
            icon: const Icon(Icons.calendar_month_rounded, color: Colors.white),
            onPressed: _pickCustomDate,
          ),
          Container(
            margin: const EdgeInsets.only(right: 14.0),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              tooltip: 'Categories',
              icon: const Icon(Icons.category_rounded, color: Colors.white),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CategoriesScreen()),
              ).then((_) {
                if (!mounted) return;
                ref.invalidate(categoriesProvider);
                _updateFilter();
              }),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 104),
            _buildDateSelector(context),
            const SizedBox(height: 8),
            categoriesAsync.maybeWhen(
              data: (cats) => _buildCategoryChips(cats),
              orElse: () => const SizedBox.shrink(),
            ),
            const SizedBox(height: 8),
            _buildFilterRow(context, categoriesAsync, expensesAsync),
            const SizedBox(height: 8),
            Expanded(
              child: expensesAsync.when(
                data: (list) => _buildList(list),
                loading: () => Center(
                  child: CircularProgressIndicator(
                    color: theme.progressIndicatorTheme.color,
                  ),
                ),
                error: (e, s) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Text('Error loading expenses: $e',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.redAccent)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton.extended(
            heroTag: "analytics",
            elevation: 4,
            backgroundColor: Colors.white,
            foregroundColor: AppColors.violetPrimary,
            icon: const Icon(Icons.analytics_rounded, color: AppColors.violetPrimary),
            label: const Text('Analytics',
                style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AnalyticsScreen()),
            ).then((shouldRefresh) {
              if (shouldRefresh == true && mounted) _updateFilter();
            }),
          ),
          const SizedBox(width: 12),
          FloatingActionButton.extended(
            heroTag: "addExpense",
            elevation: 6,
            backgroundColor: AppColors.violetPrimary,
            foregroundColor: Colors.white,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AddExpenseScreen(initialDate: _selectedDate),
              ),
            ).then((shouldRefresh) {
              if (shouldRefresh == true && mounted) _updateFilter();
            }),
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text('Add Expense',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // 🟣 Horizontal Date Selector with sleek calendar pills
  Widget _buildDateSelector(BuildContext context) {
    final days = getLast14Days();

    return SizedBox(
      height: 88,
      child: ListView.builder(
        controller: _dateScrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        itemCount: days.length,
        itemBuilder: (context, index) {
          final date = days[index];
          final isSelected = DateUtils.isSameDay(date, _selectedDate);
          final isToday = DateUtils.isSameDay(date, DateTime.now());
          final dayName = DateFormat('E').format(date);
          final dayNum = DateFormat('d').format(date);

          return GestureDetector(
            onTap: () {
              setState(() => _selectedDate = date);
              _updateFilter();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeInOut,
              margin: const EdgeInsets.symmetric(horizontal: 5),
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 14),
              decoration: BoxDecoration(
                gradient: isSelected ? AppGradients.primary : null,
                color: isSelected ? null : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? Colors.transparent
                      : (isToday ? AppColors.violetPrimary.withValues(alpha: 0.3) : const Color(0xFFE2E8F0)),
                  width: isToday && !isSelected ? 1.5 : 1,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppColors.violetPrimary.withValues(alpha: 0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : [
                        const BoxShadow(
                          color: Color(0x08000000),
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    dayName,
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.9)
                          : const Color(0xFF64748B),
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    dayNum,
                    style: TextStyle(
                      color: isSelected ? Colors.white : AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (isToday) ...[
                    const SizedBox(height: 3),
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.white : AppColors.violetPrimary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // 🏷️ HabitNow-style Horizontal Category Filter Chips
  Widget _buildCategoryChips(List<Category> cats) {
    if (cats.isEmpty) return const SizedBox.shrink();

    final allOptions = <Category?>[null, ...cats];
    return SizedBox(
      height: 38,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: allOptions.length,
        itemBuilder: (context, index) {
          final cat = allOptions[index];
          final isSelected = cat == null ? _selectedCategory == null : _selectedCategory?.id == cat.id;
          final color = cat != null
              ? CategoryIcons.getColor(cat.colorHex, isClosable: cat.isClosable)
              : AppColors.violetPrimary;
          final icon = cat != null
              ? CategoryIcons.getIcon(cat.icon)
              : Icons.grid_view_rounded;

          return GestureDetector(
            onTap: () {
              setState(() => _selectedCategory = cat);
              _updateFilter();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? color : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? Colors.transparent : const Color(0xFFE2E8F0),
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: color.withValues(alpha: 0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : [
                        const BoxShadow(
                          color: Color(0x06000000),
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 15,
                    color: isSelected ? Colors.white : color,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    cat?.name ?? 'All',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                      color: isSelected ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // 🟣 Compact Filter Row (Category + Total)
  Widget _buildFilterRow(
    BuildContext context,
    AsyncValue<List<Category>> categoriesAsync,
    AsyncValue<List<Expense>> expensesAsync,
  ) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // 🟢 Total Spend Text
          expensesAsync.when(
            data: (list) {
              final total = list.fold<double>(0, (sum, e) => sum + e.amount);
              return Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.violetPrimary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: AppColors.violetPrimary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total: ₹${total.toStringAsFixed(0)}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.violetPrimary,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '${list.length} ${list.length == 1 ? 'item' : 'items'}',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ],
              );
            },
            loading: () => const Text('Total: ₹...', style: TextStyle(fontSize: 14)),
            error: (_, __) =>
                const Text('Error', style: TextStyle(color: Colors.red)),
          ),

          // 🟣 Category Dropdown Selector
          categoriesAsync.when(
            data: (cats) {
              final selected = cats.any((c) => c.id == _selectedCategory?.id)
                  ? _selectedCategory
                  : null;
              final allOptions = [null, ...cats];
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<Category>(
                    value: selected,
                    dropdownColor: Colors.white,
                    isDense: true,
                    icon: const Icon(Icons.filter_list_rounded,
                        color: AppColors.violetPrimary, size: 18),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    items: allOptions
                        .map((cat) => DropdownMenuItem<Category>(
                              value: cat,
                              child: Text(
                                cat?.name ?? 'All',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: cat == selected
                                      ? AppColors.violetPrimary
                                      : const Color(0xFF334155),
                                  fontWeight: cat == selected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                ),
                              ),
                            ))
                        .toList(),
                    onChanged: (val) {
                      setState(() => _selectedCategory = val);
                      _updateFilter();
                    },
                  ),
                ),
              );
            },
            loading: () => const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2)),
            error: (_, __) => const SizedBox(),
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<Expense> list) {
    // Hide locally dismissed items immediately. The provider refresh is async,
    // and keeping a dismissed Dismissible in the tree triggers a Flutter
    // assertion ("A dismissed Dismissible widget is still part of the tree").
    final visible = list
        .where((expense) => !_dismissedExpenseIds.contains(expense.id))
        .toList();

    if (visible.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.violetPrimary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.receipt_long_outlined,
                  size: 64, color: AppColors.violetPrimary),
            ),
            const SizedBox(height: 16),
            const Text('No expenses for this day',
                style: TextStyle(
                    fontSize: 17,
                    color: Color(0xFF475569),
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            const Text(
              'Tap + to record your first transaction',
              style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: visible.length,
      itemBuilder: (context, i) {
        final e = visible[i];
        final dt = DateFormat.jm().format(e.timestamp);
        final category = e.category.value;
        final icon = CategoryIcons.getIcon(category?.icon);
        final categoryColor = CategoryIcons.getColor(
          category?.colorHex,
          isClosable: category?.isClosable ?? false,
        );

        return Dismissible(
          key: Key('expense_${e.id}'),
          direction: DismissDirection.endToStart,
          background: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 24),
            decoration: BoxDecoration(
              color: Colors.red.shade400,
              borderRadius: BorderRadius.circular(18),
            ),
            alignment: Alignment.centerRight,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(Icons.delete_outline_rounded, color: Colors.white, size: 26),
                SizedBox(width: 6),
                Text('Delete', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          onDismissed: (_) async {
            setState(() => _dismissedExpenseIds.add(e.id));
            final repo = ref.read(expenseRepoProvider);
            try {
              await repo.deleteExpense(e.id);
              if (!mounted) return;
              notifyExpenseDataChanged(ref);
              _updateFilter();
              ScaffoldMessenger.of(this.context).showSnackBar(
                SnackBar(
                  content: Text('Deleted "${e.title}"'),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  action: SnackBarAction(
                    label: 'Undo',
                    onPressed: () async {
                      try {
                        await repo.createExpense(e);
                      } catch (_) {
                        if (!mounted) return;
                        setState(() => _dismissedExpenseIds.remove(e.id));
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(content: Text('Could not restore expense')),
                        );
                        return;
                      }
                      if (!mounted) return;
                      setState(() => _dismissedExpenseIds.remove(e.id));
                      notifyExpenseDataChanged(ref);
                      _updateFilter();
                    },
                  ),
                ),
              );
            } catch (error) {
              if (!mounted) return;
              setState(() => _dismissedExpenseIds.remove(e.id));
              ScaffoldMessenger.of(this.context).showSnackBar(
                SnackBar(content: Text('Could not delete expense: $error')),
              );
            }
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFF1F5F9)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x08000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _showExpenseDetailsSheet(context, e, categoryColor, icon),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      // Category icon badge
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: categoryColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(icon, color: categoryColor, size: 24),
                      ),
                      const SizedBox(width: 14),

                      // Title & metadata
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              e.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: categoryColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    category?.name ?? 'Uncategorized',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: categoryColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  dt,
                                  style: const TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                if (e.notes != null && e.notes!.isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  const Icon(Icons.notes_rounded, size: 14, color: Color(0xFF94A3B8)),
                                ],
                                if (e.extraValues.isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      '+${e.extraValues.length}',
                                      style: const TextStyle(fontSize: 10, color: Color(0xFF64748B), fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Amount pill
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.violetPrimary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '₹${e.amount.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: AppColors.violetPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showExpenseDetailsSheet(BuildContext context, Expense e, Color color, IconData icon) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(icon, color: color, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.title,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        Text(
                          e.category.value?.name ?? 'Uncategorized',
                          style: TextStyle(
                              color: color, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '₹${e.amount.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.violetPrimary,
                    ),
                  ),
                ],
              ),
              const Divider(height: 32),
              _buildDetailRow(Icons.calendar_today_rounded, 'Date & Time',
                  DateFormat('EEEE, MMM d, yyyy  •  hh:mm a').format(e.timestamp)),
              if (e.notes != null && e.notes!.isNotEmpty) ...[
                const SizedBox(height: 12),
                _buildDetailRow(Icons.notes_rounded, 'Notes', e.notes!),
              ],
              if (e.extraValues.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text('Custom Details',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: e.extraValues.map((ev) {
                    return Chip(
                      backgroundColor: const Color(0xFFF1F5F9),
                      label: Text('${ev.fieldName}: ${ev.value ?? "—"}',
                          style: const TextStyle(fontSize: 12)),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  label: const Text('Delete Expense',
                      style: TextStyle(color: Colors.red)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.red.shade200),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () async {
                    Navigator.pop(context);
                    final repo = ref.read(expenseRepoProvider);
                    try {
                      await repo.deleteExpense(e.id);
                      if (!mounted) return;
                      notifyExpenseDataChanged(ref);
                      _updateFilter();
                    } catch (error) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                          content: Text('Could not delete expense: $error'),
                        ),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: const Color(0xFF64748B)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
              Text(value,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
            ],
          ),
        ),
      ],
    );
  }
}
