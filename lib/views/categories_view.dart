import 'package:flutter/material.dart'; //flutter ui widet such as Scaffold, Text and column
import 'package:get/get.dart';
import '../controllers/typed_category_controller.dart';
import '../domain/models/category.dart';
import '../widgets/categories/category_icon.dart';
import '../domain/models/transaction_type.dart';
import '../domain/models/add_category_result.dart';
import '../widgets/categories/category_form_dialog.dart';

// Accesses the TypedCategoryController already registered through dependency injection.
class CategoriesView extends GetView<TypedCategoryController> {
  const CategoriesView({super.key}); //passes the widget key to its parent 

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    // DefaultTabController owns the selected tab locally.
    //Manage selected tab Icome or Expense
    return DefaultTabController(
      length: 2, //index 0 for income and 1 for expense
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Categories',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
              ),
              // TabBar updates the selection that TabBarView listens to.
              child: TabBar(
                padding: const EdgeInsets.all(4),
                dividerHeight: 0,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                labelColor: colors.onPrimaryContainer,
                unselectedLabelColor: colors.onSurfaceVariant,
                tabs: const [
                  Tab(text: 'Income'),
                  Tab(text: 'Expense'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Expanded gives the tab pages a bounded height from the space below the header.
            Expanded(
              // Rebuilds the category content when the controller's reactive list changes.
              //dont rebuild the entire screen
              //Targetting reactive building
              child: Obx(() {
                // Display the current loading or error state before rendering categories.
                //checking the state of data
                if (controller.isLoading.value) {
                  return const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Loading categories',
                    ),
                  );
                }

                // Handle loading errors and allow the user to retry.
                final error = controller.error.value;
                if (error != null) {
                  return Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize
                            .min, //column occupy only the vertical space needed by its children
                        children: [
                          Icon(Icons.error_outline, color: colors.error),
                          const SizedBox(height: 8),
                          Text(error, textAlign: TextAlign.center),
                          TextButton(
                            onPressed: controller.retry,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final incomeCategories = controller.incomeCategories;
                final expenseCategories = controller.expenseCategories;

                // TabBarView shows one list at a time and also supports swiping between tabs.
                return TabBarView(
                  children: [
                    _buildCategoryPage(
                      context,
                      TransactionType.income,
                      incomeCategories,
                    ),
                    // Reuse the same layout and dialog for expense categories.
                    _buildCategoryPage(
                      context,
                      TransactionType.expense,
                      expenseCategories,
                    ),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  // Compose each tab from the same header, add action and category list.
  //shared layout, add button and categoty list with actions
  Widget _buildCategoryPage(
    BuildContext context,
    TransactionType type,
    List<Category> categories,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isIncome = type == TransactionType.income;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Row displays the section title and Add button horizontally.
        // Row displays the section title and Add button horizontally.
        Row(
          children: [
            // Expanded occupies the remaining horizontal space,
            // pushing the Add button toward the end of the Row.
            // Expanded pushes the Add button toward the end.
            Expanded(
              child: Text(
                isIncome ? 'Income categories' : 'Expense categories',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Tooltip(
              // Tooltip describes the purpose of the button.
              message: isIncome
                  ? 'Add income category'
                  : 'Add expense category',
              child: FilledButton.icon(
                onPressed: () => _addCategory(context, type),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  minimumSize: const Size(0, 48),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: categories.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                    child: Text(
                      isIncome
                          ? 'No income categories available.'
                          : 'No expense categories available.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              : Align(
                  alignment: Alignment.topCenter,
                  child: Card(
                    margin: EdgeInsets.zero,
                    elevation: 0,
                    // Use theme colors so the card and its border adapt to light and dark modes.
                    color: colors.surfaceContainerLow,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: colors.outlineVariant),
                    ),
                    clipBehavior: Clip.antiAlias,
                    //ListView cause its scrollable by default
                    // A builder creates rows as they come into view, even for long lists.
                    // Creates a scrollable list with separators between categories.
                    child: ListView.separated(
                      // Preserves a separate scroll position for each transaction type.
                      key: PageStorageKey<TransactionType>(type),
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      itemCount: categories.length,
                      // Displays a theme-aware divider between consecutive category tiles.
                      separatorBuilder: (context, index) => Divider(
                        height: 1,
                        indent: 16,
                        endIndent: 16,
                        color: colors.outlineVariant,
                      ),
                      // Retrieves the category at the current index and builds its tile.
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        return _CategoryTile(
                          category: category,
                          onActionSelected: (action) {
                            _handleCategoryAction(context, category, action);
                          },
                        );
                      },
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  //this method seperate the widget-building logic from user-action handling logic
  Future<void> _handleCategoryAction(
    BuildContext context,
    Category category,
    String action,
  ) async {
    if (action == 'rename') {
      await _renameCategory(context, category);
    } else if (action == 'deactivate') {
      await _deactivateCategory(context, category);
    }
  }

  //RENAME
  Future<void> _renameCategory(BuildContext context, Category category) async {
    String name = category.name;
    bool isSaving = false;
    String? errorMessage;

    final saved = await showDialog<bool>(
      context: context,
      // Keep the form in the tree while saving so its text survives a failed attempt.
      builder: (_) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          Future<void> save() async {
            if (isSaving) return;

            final categoryController = controller;
            setDialogState(() {
              isSaving = true;
              errorMessage = null;
            });

            final renamed = await categoryController.renameCategory(
              id: category.id,
              name: name.trim(),
            );
            if (!dialogContext.mounted) return;

            if (renamed) {
              Navigator.pop(dialogContext, true);
              return;
            }

            setDialogState(() {
              isSaving = false;
              errorMessage =
                  categoryController.writeError.value ??
                  'Could not rename category.';
            });
          }

          // Once a write starts, wait for its result before allowing back.
          return PopScope(
            canPop: !isSaving,
            child: AlertDialog(
              scrollable: true,
              title: const Text('Rename category'),
              content: TextFormField(
                initialValue: category.name,
                maxLength: 30,

                // Prevents editing the category name during an active save operation.
                readOnly: isSaving,
                decoration: InputDecoration(
                  errorText: errorMessage,
                  errorMaxLines: 3,
                ),

                // Update the entered name and clear any outdated error when the user edits it.
                onChanged: (value) {
                  name = value;
                  if (errorMessage != null) {
                    setDialogState(() => errorMessage = null);
                  }
                },
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: isSaving ? null : save,
                  child: Text(isSaving ? 'Saving…' : 'Save'),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (saved != true || !context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Category renamed successfully.')),
    );
  }

  //DEACTIVATE
  Future<void> _deactivateCategory(
    BuildContext context,
    Category category,
  ) async {
    // Ask for confirmation before deactivating the category.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Deactivate category?'),
          content: Text(
            'Deactivate ${category.name}? '
            'Existing transactions will be preserved.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Deactivate'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    final deactivated = await controller.deactivateCategory(category.id);

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deactivated
              ? 'Category deactivated successfully.'
              : controller.writeError.value ?? 'Could not deactivate category.',
        ),
      ),
    );
  }

  //ADD CATEGORY

  // Opens the category form and displays the operation result.
  Future<void> _addCategory(BuildContext context, TransactionType type) async {
    final result = await showDialog<AddCategoryResult>(
      context: context,
      barrierDismissible: false, //prevent closing dialog by tapping iutside it
      builder: (_) => CategoryFormDialog(
        type: type,
      ), // Builds the category form with the selected transaction type.
    );

    if (result == null || !context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result == AddCategoryResult.reactivated
              ? 'Category reactivated successfully.'
              : 'Category added successfully.',
        ),
      ),
    );
  }
}

// Reusable widget for displaying an individual category
//Each category has icon, name, actions
class _CategoryTile extends StatelessWidget {
  //recieve category from its parent CategoriesView
  const _CategoryTile({required this.category, required this.onActionSelected});

  final Category category;

  // Notifies the parent CategoriesView when an action is selected.
  final ValueChanged<String> onActionSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ListTile(
      contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 8),
      minTileHeight: 60,
      leading: CircleAvatar(
        backgroundColor: colors.primaryContainer,
        child: CategoryIcon(
          iconKey: category.iconKey,
          color: colors.onPrimaryContainer,
        ), //we store an iconkey in the database
      ), //leading is widget at the beginning icon
      title: Text(category.name, maxLines: 2, overflow: TextOverflow.ellipsis),
      // Default categories are protected from rename and deactivation.
      // Display available actions only for custom categories.
      trailing: category.isDefault
          ? Tooltip(
              message: 'Default category is protected',
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Icon(
                  Icons.lock_outline,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          : PopupMenuButton<String>(
              tooltip: 'Actions for ${category.name}',
              onSelected: onActionSelected,
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'rename', child: Text('Rename')),
                PopupMenuItem(value: 'deactivate', child: Text('Deactivate')),
              ],
            ),
      //trailing is the widget at the end represents actions
    );
  }
}
