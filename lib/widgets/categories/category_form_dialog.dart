import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../domain/models/transaction_type.dart';
import '../../controllers/typed_category_controller.dart';
import 'category_icon.dart';

// Manages the temporary UI state of the add category form.
class CategoryFormDialog extends StatefulWidget {
  const CategoryFormDialog({
    required this.type,
    super.key,
  }); //passes key to superclass statefulwidget

  final TransactionType type; // Received from parent CategoriesView.

  @override
  State<CategoryFormDialog> createState() => _CategoryFormDialogState();
}

// ADD CATEGORY
class _CategoryFormDialogState extends State<CategoryFormDialog> {
  // Allows us to access and manage the entered text.
  final TextEditingController _nameController = TextEditingController();

  @override
  //called automatically by flutter when navigator.pop execute 
  void dispose() {
    // Release text controller resources when the dialog is removed.
    _nameController.dispose();
    super.dispose();
  }

  static const Map<String, String> _iconLabels = {
    'food': 'Dining',
    'transport': 'Transport',
    'bills': 'Utilities',
    'shopping': 'Shopping',
    'coffee': 'Coffee',
    'wallet': 'Wallet',
    'tag': 'Tag',
    'card': 'Card',
  };

  // Holds the currently selected icon.
  String _selectedIconKey = 'tag';
  bool _isSaving = false;
  String? _errorMessage;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.type == TransactionType.income
            ? 'Add income category'
            : 'Add expense category',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              maxLength: 30,
              decoration: const InputDecoration(labelText: 'Category name'),
            ),
            const SizedBox(height: 12),
            const Text('Choose an icon'),
            Wrap(
              // Moves widgets to the next line if needed.
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in _iconLabels.entries)
                  ChoiceChip(
                    // Represents a selectable option.
                    avatar: CategoryIcon(iconKey: entry.key),
                    label: Text(entry.value),
                    selected: _selectedIconKey == entry.key,
                    onSelected: (_) {
                      setState(() {
                        _selectedIconKey = entry.key;
                      });
                    },
                  ),
              ],
            ),

            // Display the error if saving fails.
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving
              ? null
              : () => Navigator.pop(context), //return null and closes dialog
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }

  // Handles the form submission and its UI feedback.
  Future<void> _save() async {
    if (_isSaving) return;

    final controller = Get.find<TypedCategoryController>();

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final result = await controller.addCategory(
      name: _nameController.text,
      type: widget.type,
      iconKey: _selectedIconKey,
    );

    if (!mounted) return;

    if (result != null) {
      // Close the dialog and return the result to CategoriesView whether created or reactivated
      Navigator.pop(context, result);
    } else {
      setState(() {
        _isSaving = false;
        _errorMessage =
            controller.writeError.value ?? 'Could not save category.';
      });
    }
  }
}
