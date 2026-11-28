import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../utils/time_utils.dart';
import '../utils/string_extensions.dart';
import '../utils/category_icons.dart';
import '../utils/date_ranges.dart';
import '../models/expense.dart';
import '../viewmodels/expense_viewmodel.dart';
import '../models/category.dart';
import '../main.dart';

// ---------------- Scoped Provider ----------------
final filterParamsProvider = StateProvider<FilterParams>((ref) {
  final today = startOfDay(DateTime.now());
  return FilterParams(start: today, end: addCalendarDays(today, 1));
});

// ---------------- Screen Entry -------------------
class AnalyticsDetailScreen extends StatelessWidget {
  final String period;
  const AnalyticsDetailScreen({super.key, required this.period});

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        filterParamsProvider.overrideWith((ref) {
          final now = DateTime.now();
          late DateTime start, end;

          if (period == 'daily') {
            start = startOfDay(now);
            end = addCalendarDays(start, 1); // exclusive
          } else if (period == 'weekly') {
            start = startOfWeek(now);
            end = addCalendarDays(start, 7); // exclusive
          } else {
            start = startOfMonth(now);
            end = endOfMonthExclusive(now); // next month start
          }

          return FilterParams(start: start, end: end);
        }),
      ],
      child: _AnalyticsDetailBody(period: period),
    );
  }
}

// ---------------- Stateful Logic -------------------
class _AnalyticsDetailBody extends ConsumerStatefulWidget {
  final String period;
  const _AnalyticsDetailBody({required this.period});

  @override
  ConsumerState<_AnalyticsDetailBody> createState() =>
      _AnalyticsDetailBodyState();
}

class _AnalyticsDetailBodyState extends ConsumerState<_AnalyticsDetailBody> {
  Category? selectedCategory;
  DateTime selectedDate = DateTime.now();
  int touchedSectionIndex = -1;

  void _updateFilter({DateTime? date, Category? category, bool clearCategory = false}) {
    if (date != null) selectedDate = date;
    if (clearCategory || category != null) selectedCategory = category;

    late DateTime start, end;

    if (widget.period == 'daily') {
      start = startOfDay(selectedDate);
      end = addCalendarDays(start, 1);
    } else if (widget.period == 'weekly') {
      start = startOfWeek(selectedDate);
      end = addCalendarDays(start, 7);
    } else {
      start = startOfMonth(selectedDate);
      end = endOfMonthExclusive(selectedDate);
    }

    ref.read(filterParamsProvider.notifier).state = FilterParams(
      start: start,
      end: end,
      categoryId: selectedCategory?.id,
    );

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final params = ref.watch(filterParamsProvider);
    final expensesAsync = ref.watch(expensesProvider(params));
    final categoriesAsync = ref.watch(categoriesProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: AppGradients.primary,
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(28),
              bottomRight: Radius.circular(28),
            ),
          ),
        ),
        title: Text(
          '${widget.period.capitalize()} Analysis',
          style: theme.appBarTheme.titleTextStyle,
        ),
      ),
      body: Column(
        children: [
          _buildFilters(categoriesAsync),
          Expanded(
            child: expensesAsync.when(
              data: (expenses) => _buildBody(context, expenses, params),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- Filters UI -------------------
  Widget _buildFilters(AsyncValue<List<Category>> categoriesAsync) {
    return categoriesAsync.when(
      data: (categories) {
        return Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFF1F5F9)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06000000),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<Category>(
                  initialValue: selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    isDense: true,
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text("All")),
                    ...categories.map(
                      (c) => DropdownMenuItem(value: c, child: Text(c.name)),
                    ),
                  ],
                  onChanged: (c) => _updateFilter(category: c, clearCategory: c == null),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                icon: const Icon(Icons.calendar_today, size: 16),
                label: const Text("Pick", style: TextStyle(fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.violetPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null && mounted) _updateFilter(date: picked);
                },
              ),
            ],
          ),
        );
      },
      loading: () => const LinearProgressIndicator(),
      error: (_, __) => const SizedBox(),
    );
  }

  // ---------------- Content -------------------
  Widget _buildBody(
      BuildContext context, List<Expense> expenses, FilterParams params) {
    final theme = Theme.of(context);
    final total = expenses.fold<double>(0, (s, e) => s + e.amount);

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            gradient: AppGradients.primary,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: AppColors.violetPrimary.withValues(alpha: 0.25),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Period', style: TextStyle(color: Colors.white70, fontSize: 11)),
                    Text(
                      formatDateRange(params, widget.period),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Total Spent', style: TextStyle(color: Colors.white70, fontSize: 11)),
                  Text(
                    'Total: ₹${total.toStringAsFixed(2)}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Donut breakdown chart if multiple expenses
        if (expenses.isNotEmpty) ...[
          _buildCategoryPieChart(expenses),
        ],

        Expanded(child: _buildList(expenses)),
      ],
    );
  }

  Widget _buildCategoryPieChart(List<Expense> expenses) {
    final categoryTotals = <String, double>{};
    for (final e in expenses) {
      final name = e.category.value?.name ?? 'Other';
      categoryTotals[name] = (categoryTotals[name] ?? 0.0) + e.amount;
    }

    final total = expenses.fold<double>(0, (s, e) => s + e.amount);
    if (total <= 0) return const SizedBox();

    final entries = categoryTotals.entries.toList();
    final colors = [
      const Color(0xFF6366F1),
      const Color(0xFFEC4899),
      const Color(0xFFF59E0B),
      const Color(0xFF10B981),
      const Color(0xFF8B5CF6),
      const Color(0xFF06B6D4),
    ];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            height: 110,
            child: PieChart(
              PieChartData(
                sectionsSpace: 3,
                centerSpaceRadius: 30,
                sections: entries.asMap().entries.map((item) {
                  final idx = item.key;
                  final entry = item.value;
                  final color = colors[idx % colors.length];
                  final pct = (entry.value / total) * 100;
                  return PieChartSectionData(
                    color: color,
                    value: entry.value,
                    title: '${pct.toStringAsFixed(0)}%',
                    radius: 24,
                    titleStyle: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: entries.take(4).map((entry) {
                final idx = entries.indexOf(entry);
                final color = colors[idx % colors.length];
                final pct = (entry.value / total) * 100;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          entry.key,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text('${pct.toStringAsFixed(0)}%', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<Expense> expenses) {
    if (expenses.isEmpty) {
      return const Center(
        child: Text('No expenses recorded for this selection',
            style: TextStyle(color: Color(0xFF94A3B8))),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: expenses.length,
      itemBuilder: (_, i) {
        final e = expenses[i];
        final date = DateFormat.yMMMd().format(e.timestamp);
        final category = e.category.value;
        final icon = CategoryIcons.getIcon(category?.icon);
        final color = CategoryIcons.getColor(category?.colorHex, isClosable: category?.isClosable ?? false);

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF1F5F9)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06000000),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            title: Text(
              e.title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            subtitle: Text(
              '${category?.name ?? "No category"} • $date',
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
            ),
            trailing: Text(
              '₹${e.amount.toStringAsFixed(2)}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: AppColors.violetPrimary,
              ),
            ),
          ),
        );
      },
    );
  }
}
