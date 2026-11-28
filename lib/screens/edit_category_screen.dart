import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../models/category.dart';
import '../main.dart';
import '../utils/category_icons.dart';
import '../viewmodels/expense_viewmodel.dart';

class EditCategoryScreen extends ConsumerStatefulWidget {
  final Id? categoryId;

  const EditCategoryScreen({super.key, this.categoryId});

  @override
  ConsumerState<EditCategoryScreen> createState() => _EditCategoryScreenState();
}

class _EditCategoryScreenState extends ConsumerState<EditCategoryScreen> {
  final _nameCtrl = TextEditingController();
  bool _isClosable = false;
  bool _isRecurring = false;
  String _selectedIcon = 'shopping_cart';
  int _selectedColor = 0xFF6366F1;

  // Controllers for custom parameter inputs
  final _paramNameCtrl = TextEditingController();
  String _paramType = 'string';
  bool _paramRequired = false;

  // Local temporary storage for CategoryField objects
  final List<CategoryField> _extraParams = [];

  bool _isLoading = false;

  final List<String> _availableTypes = ['string', 'number', 'date', 'boolean'];

  @override
  void initState() {
    super.initState();
    _loadCategoryIfNeeded();
  }

  Future<void> _loadCategoryIfNeeded() async {
    if (widget.categoryId == null) return;

    setState(() => _isLoading = true);

    Category? cat;
    try {
      final repo = ref.read(expenseRepoProvider);
      cat = await repo.getCategoryById(widget.categoryId!);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load category: $error')),
      );
      return;
    }

    if (!mounted) return;

    if (cat == null) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Category no longer exists')),
      );
      Navigator.pop(context);
      return;
    }

    _nameCtrl.text = cat.name;
    _isClosable = cat.isClosable;
    _isRecurring = cat.isRecurring;
    _selectedIcon = cat.icon ?? 'shopping_cart';
    _selectedColor = cat.colorHex ?? 0xFF6366F1;
    _extraParams
      ..clear()
      ..addAll(cat.extraParams);

    setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _paramNameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditMode = widget.categoryId != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(isEditMode ? 'Edit Category' : 'Create Category'),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: AppGradients.primary,
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(24),
              bottomRight: Radius.circular(24),
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildBasicForm(theme),
                    const SizedBox(height: 16),
                    _buildIconAndColorPicker(),
                    const SizedBox(height: 16),
                    _buildExtraParamsHeader(),
                    const SizedBox(height: 8),
                    _buildExtraParamsList(),
                    const SizedBox(height: 12),
                    _buildParamInputCard(theme),
                    const SizedBox(height: 20),
                    _buildActionButtons(theme),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildBasicForm(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(color: Color(0x06000000), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'Category Name',
              hintText: 'e.g. Groceries, Rent, Gym',
              prefixIcon: Icon(Icons.category_rounded),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => setState(() => _isClosable = !_isClosable),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _isClosable
                            ? AppColors.violetPrimary.withValues(alpha: 0.08)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _isClosable
                              ? AppColors.violetPrimary.withValues(alpha: 0.4)
                              : const Color(0xFFE2E8F0),
                          width: _isClosable ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: _isClosable
                                      ? AppColors.violetPrimary
                                      : const Color(0xFFE2E8F0),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.lock_clock_rounded,
                                  size: 16,
                                  color: _isClosable
                                      ? Colors.white
                                      : const Color(0xFF64748B),
                                ),
                              ),
                              Transform.scale(
                                scale: 0.85,
                                child: Switch.adaptive(
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  value: _isClosable,
                                  activeThumbColor: AppColors.violetPrimary,
                                  onChanged: (v) =>
                                      setState(() => _isClosable = v),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Closable',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Can be settled',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => setState(() => _isRecurring = !_isRecurring),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _isRecurring
                            ? AppColors.violetPrimary.withValues(alpha: 0.08)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _isRecurring
                            ? AppColors.violetPrimary.withValues(alpha: 0.4)
                            : const Color(0xFFE2E8F0),
                          width: _isRecurring ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: _isRecurring
                                      ? AppColors.violetPrimary
                                      : const Color(0xFFE2E8F0),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.repeat_rounded,
                                  size: 16,
                                  color: _isRecurring
                                      ? Colors.white
                                      : const Color(0xFF64748B),
                                ),
                              ),
                              Transform.scale(
                                scale: 0.85,
                                child: Switch.adaptive(
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  value: _isRecurring,
                                  activeThumbColor: AppColors.violetPrimary,
                                  onChanged: (v) =>
                                      setState(() => _isRecurring = v),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Recurring',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Repeats monthly',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildIconAndColorPicker() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(color: Color(0x06000000), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Category Appearance', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 12),

          // Color selector
          const Text('Pick Color', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          const SizedBox(height: 8),
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: CategoryIcons.colorPalette.map((hex) {
                final isSelected = _selectedColor == hex;
                return GestureDetector(
                  onTap: () => setState(() => _selectedColor = hex),
                  child: Container(
                    width: 38,
                    height: 38,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: Color(hex),
                      shape: BoxShape.circle,
                      border: isSelected ? Border.all(color: Colors.white, width: 3) : null,
                      boxShadow: isSelected
                          ? [BoxShadow(color: Color(hex).withValues(alpha: 0.5), blurRadius: 6, offset: const Offset(0, 2))]
                          : null,
                    ),
                    child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),

          // Icon selector
          const Text('Pick Icon', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          const SizedBox(height: 8),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: CategoryIcons.iconMap.entries.map((entry) {
                final isSelected = _selectedIcon == entry.key;
                return GestureDetector(
                  onTap: () => setState(() => _selectedIcon = entry.key),
                  child: Container(
                    width: 48,
                    height: 48,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? Color(_selectedColor).withValues(alpha: 0.15) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                      border: isSelected ? Border.all(color: Color(_selectedColor), width: 2) : null,
                    ),
                    child: Icon(
                      entry.value,
                      color: isSelected ? Color(_selectedColor) : const Color(0xFF64748B),
                      size: 22,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExtraParamsHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Custom Parameters',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.violetPrimary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${_extraParams.length}',
            style: const TextStyle(color: AppColors.violetPrimary, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _buildExtraParamsList() {
    if (_extraParams.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        alignment: Alignment.center,
        child: const Text(
          'No custom parameters added',
          style: TextStyle(color: Color(0xFF94A3B8)),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _extraParams.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final p = _extraParams[index];
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFF1F5F9)),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.violetPrimary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.tune_rounded, color: AppColors.violetPrimary, size: 20),
            ),
            title: Text(
              p.name.isEmpty ? '(unnamed)' : p.name,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text('Type: ${p.type}  •  Required: ${p.required ? "Yes" : "No"}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 20, color: Color(0xFF64748B)),
                  onPressed: () => _editParam(index),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20, color: Colors.redAccent),
                  onPressed: () => setState(() => _extraParams.removeAt(index)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildParamInputCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(color: Color(0x06000000), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Add / Edit Parameter',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 12),
          TextField(
            controller: _paramNameCtrl,
            decoration: const InputDecoration(
              labelText: 'Parameter Name',
              hintText: 'e.g., vehicle, litres, store',
              prefixIcon: Icon(Icons.edit_road_rounded),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _paramType,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: _availableTypes
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) => setState(() => _paramType = v ?? 'string'),
                ),
              ),
              const SizedBox(width: 14),
              Row(
                children: [
                  const Text('Required', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(width: 8),
                  Switch.adaptive(
                    value: _paramRequired,
                    onChanged: (v) => setState(() => _paramRequired = v),
                    activeThumbColor: AppColors.violetPrimary,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Parameter', style: TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.violetPrimary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _addParameter,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(ThemeData theme) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Clear Field', style: TextStyle(fontWeight: FontWeight.bold)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              side: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
            onPressed: _clearParameterInput,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: ElevatedButton.icon(
            icon: const Icon(Icons.save_rounded, size: 18),
            label: const Text('Save Category', style: TextStyle(fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.violetPrimary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: _saveCategory,
          ),
        ),
      ],
    );
  }

  void _addParameter() {
    final name = _paramNameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Enter parameter name'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    final duplicate = _extraParams.any(
      (p) => p.name.toLowerCase() == name.toLowerCase(),
    );
    if (duplicate) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('A parameter named "$name" already exists'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    setState(() {
      _extraParams.add(CategoryField(
        name: name,
        type: _paramType,
        required: _paramRequired,
      ));
      _paramNameCtrl.clear();
      _paramType = 'string';
      _paramRequired = false;
    });
  }

  void _editParam(int index) {
    final p = _extraParams[index];
    _paramNameCtrl.text = p.name;
    _paramType = p.type;
    _paramRequired = p.required;
    setState(() => _extraParams.removeAt(index));
  }

  void _clearParameterInput() {
    setState(() {
      _paramNameCtrl.clear();
      _paramType = 'string';
      _paramRequired = false;
    });
  }

  Future<void> _saveCategory() async {
    final repo = ref.read(expenseRepoProvider);
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please enter a category name'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    final category = Category(
      name: name,
      colorHex: _selectedColor,
      icon: _selectedIcon,
      isClosable: _isClosable,
      isRecurring: _isRecurring,
      extraParams: List<CategoryField>.from(_extraParams),
    );

    if (widget.categoryId != null) {
      category.id = widget.categoryId!;
      await repo.updateCategory(category);
    } else {
      await repo.createCategory(category);
    }

    if (mounted) Navigator.pop(context, true);
  }
}
