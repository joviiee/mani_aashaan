import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/expense.dart';
import '../models/category.dart';
import '../utils/category_icons.dart';
import '../viewmodels/expense_viewmodel.dart';
import '../main.dart';
import 'edit_category_screen.dart';

class AddExpenseScreen extends ConsumerStatefulWidget {
  const AddExpenseScreen({super.key, this.initialDate});

  /// Date the new expense should default to. When opened from the home screen
  /// this is the day currently being viewed, so adding an expense while
  /// browsing a past day records it on that day.
  final DateTime? initialDate;

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  late DateTime _selectedTimestamp;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final initialDate = widget.initialDate;
    _selectedTimestamp = initialDate == null
        ? now
        : DateTime(
            initialDate.year,
            initialDate.month,
            initialDate.day,
            now.hour,
            now.minute,
          );
  }

  Category? _selectedCategory;

  final Map<String, TextEditingController> _customFieldControllers = {};
  final Map<String, bool> _customFieldBoolValues = {};

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    for (final c in _customFieldControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _addQuickAmount(double delta) {
    final current = double.tryParse(_amountCtrl.text.trim()) ?? 0.0;
    final updated = current + delta;
    _amountCtrl.text = updated % 1 == 0 ? updated.toInt().toString() : updated.toStringAsFixed(2);
  }

  Future<void> _pickDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedTimestamp,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedTimestamp),
    );
    if (pickedTime == null || !mounted) return;

    setState(() {
      _selectedTimestamp = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categoriesAsync = ref.watch(categoriesProvider);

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
          ),
        ),
        title: Text('Add Expense', style: theme.appBarTheme.titleTextStyle),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(28),
            bottomRight: Radius.circular(28),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 32,
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x08000000),
                      blurRadius: 14,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Expense Details', style: theme.textTheme.titleLarge),
                          GestureDetector(
                            onTap: _pickDateTime,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.access_time_rounded, size: 14, color: AppColors.violetPrimary),
                                  const SizedBox(width: 4),
                                  Text(
                                    DateFormat('MMM d, hh:mm a').format(_selectedTimestamp),
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.violetPrimary),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      /// 🟪 CATEGORY DROPDOWN / SELECTOR
                      categoriesAsync.when(
                        data: (cats) {
                          if (cats.isEmpty) {
                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade50,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.orange.shade200),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.warning_amber_rounded, color: Colors.orange.shade700),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Text(
                                      'No categories. Create one first.',
                                      style: TextStyle(fontWeight: FontWeight.w500),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => _navigateToAddCategory(context),
                                    child: const Text('Go', style: TextStyle(fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                            );
                          }

                          if (_selectedCategory != null) {
                            final existing = cats.firstWhere(
                              (c) => c.id == _selectedCategory!.id,
                              orElse: () => cats.first,
                            );
                            if (existing.id != _selectedCategory!.id) {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (!mounted) return;
                                setState(() {
                                  _selectedCategory = existing;
                                  _setupCustomFields(existing);
                                });
                              });
                            }
                          }

                          final selected =
                              cats.any((c) => c.id == _selectedCategory?.id)
                                  ? _selectedCategory
                                  : null;

                          return DropdownButtonFormField<Category>(
                            // Recreate the FormField when the selected category
                            // changes (or is deleted); otherwise its internal
                            // value can reference an item no longer in `items`.
                            key: ValueKey('category-${selected?.id}'),
                            initialValue: selected,
                            decoration: const InputDecoration(
                              labelText: 'Category',
                              prefixIcon: Icon(Icons.category_rounded),
                            ),
                            items: cats
                                .map((c) => DropdownMenuItem(
                                      value: c,
                                      child: Row(
                                        children: [
                                          Icon(
                                            CategoryIcons.getIcon(c.icon),
                                            size: 18,
                                            color: CategoryIcons.getColor(c.colorHex, isClosable: c.isClosable),
                                          ),
                                          const SizedBox(width: 10),
                                          Text(c.name),
                                        ],
                                      ),
                                    ))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _selectedCategory = val;
                                  _setupCustomFields(val);
                                });
                              }
                            },
                            validator: (val) => val == null ? 'Select category' : null,
                          );
                        },
                        loading: () => const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16.0),
                            child: CircularProgressIndicator(),
                          ),
                        ),
                        error: (e, s) => Text('Error: $e', style: const TextStyle(color: Colors.red)),
                      ),
                      const SizedBox(height: 16),

                      /// TITLE
                      TextFormField(
                        controller: _titleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Title',
                          hintText: 'e.g., Groceries, Fuel, Movie tickets',
                          prefixIcon: Icon(Icons.title_rounded),
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Enter title' : null,
                      ),
                      const SizedBox(height: 16),

                      /// AMOUNT INPUT WITH QUICK INCREMENTS
                      TextFormField(
                        controller: _amountCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Amount',
                          hintText: '0.00',
                          prefixIcon: Icon(Icons.currency_rupee_rounded),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Enter amount';
                          final val = double.tryParse(v);
                          if (val == null || val <= 0) return 'Enter valid amount';
                          return null;
                        },
                      ),
                      const SizedBox(height: 8),

                      // Quick Amount Increment Chips
                      Row(
                        children: [
                          _buildQuickAmountChip('+100', 100),
                          const SizedBox(width: 8),
                          _buildQuickAmountChip('+500', 500),
                          const SizedBox(width: 8),
                          _buildQuickAmountChip('+1000', 1000),
                        ],
                      ),
                      const SizedBox(height: 16),

                      /// NOTES
                      TextFormField(
                        controller: _notesCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Notes (optional)',
                          hintText: 'Add additional details or location...',
                          prefixIcon: Padding(
                            padding: EdgeInsets.only(bottom: 24),
                            child: Icon(Icons.notes_rounded),
                          ),
                        ),
                      ),

                      /// 🔹 DYNAMIC CUSTOM FIELDS
                      if (_selectedCategory?.extraParams.isNotEmpty == true) ...[
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            const Icon(Icons.tune_rounded, size: 16, color: AppColors.violetPrimary),
                            const SizedBox(width: 6),
                            Text(
                              '${_selectedCategory!.name} Specific Details',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.violetPrimary),
                            ),
                          ],
                        ),
                        ..._selectedCategory!.extraParams.map((field) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: _buildCustomField(field),
                          );
                        }),
                      ],

                      const SizedBox(height: 28),

                      /// SAVE BUTTON
                      ElevatedButton(
                        onPressed: _save,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 3,
                          backgroundColor: AppColors.violetPrimary,
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.save_rounded, color: Colors.white),
                            SizedBox(width: 8),
                            Text(
                              'Save Expense',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickAmountChip(String label, double delta) {
    return InkWell(
      onTap: () => _addQuickAmount(delta),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Color(0xFF475569),
          ),
        ),
      ),
    );
  }

  /// 🔧 Initialize controllers for selected category’s custom fields
  void _setupCustomFields(Category category) {
    final staleControllers = _customFieldControllers.values.toList();
    _customFieldControllers.clear();
    _customFieldBoolValues.clear();

    // Dispose after the frame so the old TextFields have detached first.
    if (staleControllers.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final controller in staleControllers) {
          controller.dispose();
        }
      });
    }

    for (final f in category.extraParams) {
      switch (f.type.toLowerCase()) {
        case 'boolean':
          _customFieldBoolValues[f.name] = false;
          break;
        default:
          _customFieldControllers[f.name] = TextEditingController();
      }
    }
  }

  /// 🧩 Build dynamic widgets for each field type
  Widget _buildCustomField(CategoryField field) {
    switch (field.type.toLowerCase()) {
      case 'number':
        final ctrl = _customFieldControllers[field.name]!;
        return TextFormField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: field.name,
            prefixIcon: const Icon(Icons.numbers_rounded),
          ),
          validator: (v) =>
              (field.required && (v == null || v.isEmpty)) ? 'Enter ${field.name}' : null,
        );

      case 'boolean':
        final value = _customFieldBoolValues[field.name] ?? false;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(field.name,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
              const SizedBox(width: 8),
              Switch.adaptive(
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                value: value,
                activeThumbColor: AppColors.violetPrimary,
                onChanged: (val) {
                  setState(() => _customFieldBoolValues[field.name] = val);
                },
              ),
            ],
          ),
        );

      case 'date':
        final ctrl = _customFieldControllers[field.name]!;
        return TextFormField(
          controller: ctrl,
          readOnly: true,
          decoration: InputDecoration(
            labelText: field.name,
            prefixIcon: const Icon(Icons.calendar_today_rounded),
          ),
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: DateTime.now(),
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
            );
            if (picked != null && mounted) {
              ctrl.text = DateFormat('yyyy-MM-dd').format(picked);
            }
          },
          validator: (v) =>
              (field.required && (v == null || v.isEmpty)) ? 'Pick ${field.name}' : null,
        );

      case 'string':
      default:
        final ctrl = _customFieldControllers[field.name]!;
        return TextFormField(
          controller: ctrl,
          decoration: InputDecoration(
            labelText: field.name,
            prefixIcon: const Icon(Icons.text_fields_rounded),
          ),
          validator: (v) =>
              (field.required && (v == null || v.isEmpty)) ? 'Enter ${field.name}' : null,
        );
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Select category'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    final repo = ref.read(expenseRepoProvider);

    /// Collect dynamic custom field values
    final extraValues = <ExpenseExtraValue>[];
    for (final field in _selectedCategory!.extraParams) {
      switch (field.type.toLowerCase()) {
        case 'boolean':
          extraValues.add(ExpenseExtraValue(
            fieldName: field.name,
            type: field.type,
            value: (_customFieldBoolValues[field.name] ?? false).toString(),
          ));
          break;
        default:
          extraValues.add(ExpenseExtraValue(
            fieldName: field.name,
            type: field.type,
            value: _customFieldControllers[field.name]?.text.trim() ?? '',
          ));
      }
    }

    final expense = Expense.create(
      amount: double.parse(_amountCtrl.text.trim()),
      title: _titleCtrl.text.trim(),
      category: _selectedCategory!,
      timestamp: _selectedTimestamp,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      extraValues: extraValues,
    );

    await repo.createExpense(expense);
    if (!mounted) return;
    notifyExpenseDataChanged(ref);
    Navigator.pop(context, true);
  }

  void _navigateToAddCategory(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EditCategoryScreen()),
    ).then((_) {
      if (mounted) ref.invalidate(categoriesProvider);
    });
  }
}
