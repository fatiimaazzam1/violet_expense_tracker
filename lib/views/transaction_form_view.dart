import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';

import '../controllers/transaction_controller.dart';
import '../controllers/typed_category_controller.dart';
import '../domain/models/account.dart';
import '../domain/models/category.dart';
import '../domain/models/transaction.dart';
import '../domain/models/transaction_type.dart';
import '../domain/money/usd_amount.dart';
import '../widgets/categories/category_icon.dart';
import '../widgets/expense_date_selector.dart';
import '../widgets/expense_form_actions.dart';
import '../widgets/transactions/transaction_confirmation.dart';
import '../widgets/transactions/transaction_date_picker.dart';

class TransactionFormView extends GetView<TransactionController> {
  const TransactionFormView({super.key}) : transactionId = null;

  const TransactionFormView.edit({required String id, super.key})
    : transactionId = id;

  final String? transactionId;

  @override
  Widget build(BuildContext context) {
    final id = transactionId;
    if (id == null) return const _TransactionForm();

    return Obx(() {
      final original = controller.transactions.firstWhereOrNull(
        (row) => row.id == id,
      );
      if (original != null) {
        return _TransactionForm(key: ValueKey(id), original: original);
      }
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Transaction')),
        body: Center(
          child: controller.isLoading.value
              ? const CircularProgressIndicator()
              : controller.error.value != null
              ? TextButton(
                  onPressed: controller.retry,
                  child: Text('${controller.error.value} Retry'),
                )
              : const Text('Transaction not found'),
        ),
      );
    });
  }
}

class _TransactionForm extends StatefulWidget {
  const _TransactionForm({this.original, super.key});

  final Transaction? original;

  @override
  State<_TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends State<_TransactionForm> {
  final _transactions = Get.find<TransactionController>();
  final _categories = Get.find<TypedCategoryController>();
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late final String _id;
  late final String _accountId;

  TransactionType _type = TransactionType.expense;
  String? _categoryId;
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  String? _categoryError;
  String? _saveError;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    // Seed a route-local draft once. History refreshes must not reset edits.
    final original = widget.original;
    _id = original?.id ?? const Uuid().v4();
    _accountId = original?.accountId ?? cashAccountId;
    if (original != null) {
      _amount.text = original.amount.toStringAsFixed(2);
      _type = original.type;
      _categoryId = original.categoryId;
      _date = DateUtils.dateOnly(original.date.toLocal());
      _note.text = original.note ?? '';
    }
  }

  List<Category> get _choices {
    final original = widget.original;
    final active = _type == TransactionType.income
        ? _categories.incomeCategories
        : _categories.expenseCategories;
    // Only an unchanged historical assignment can keep an inactive category.
    if (original != null &&
        original.type == _type &&
        _categoryId == original.categoryId) {
      final retained = _categories.categories.firstWhereOrNull(
        (category) =>
            category.id == original.categoryId &&
            category.type == _type &&
            !category.isActive,
      );
      if (retained != null) return [retained, ...active];
    }
    return active;
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_submitting,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.original == null ? 'Add Transaction' : 'Edit Transaction',
          ),
          leading: BackButton(onPressed: _cancel),
        ),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: _submitting,
            child: Form(
              key: _form,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<TransactionType>(
                      segments: const [
                        ButtonSegment(
                          value: TransactionType.expense,
                          label: Text('Expense'),
                        ),
                        ButtonSegment(
                          value: TransactionType.income,
                          label: Text('Income'),
                        ),
                      ],
                      selected: {_type},
                      onSelectionChanged: (selection) {
                        if (_type == selection.single) return;
                        setState(() {
                          _type = selection.single;
                          _categoryId = null;
                          _categoryError = null;
                        });
                      },
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      key: const Key('transaction.amount'),
                      controller: _amount,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Amount (USD)',
                        prefixText: r'$ ',
                        prefixIcon: Icon(Icons.payments_outlined),
                        border: OutlineInputBorder(),
                        errorMaxLines: 2,
                      ),
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      validator: _validateAmount,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Category',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Obx(_categoryChoices),
                    const SizedBox(height: 20),
                    ExpenseDateSelector(date: _date, onPressed: _pickDate),
                    const SizedBox(height: 20),
                    TextFormField(
                      key: const Key('transaction.note'),
                      controller: _note,
                      maxLength: 200,
                      minLines: 2,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Note (optional)',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
                      ),
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      validator: (text) {
                        if (text != null &&
                            (text.runes.length > 200 ||
                                text.contains('\u0000'))) {
                          return 'Use up to 200 characters without null characters.';
                        }
                        return null;
                      },
                    ),
                    if (_saveError != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          _saveError!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    Obx(
                      () => ExpenseFormActions(
                        isSaving: _transactions.isSaving.value,
                        saveLabel: widget.original == null
                            ? 'Save'
                            : 'Save changes',
                        onCancel: _cancel,
                        onSave: _save,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _categoryChoices() {
    if (_categories.isLoading.value) {
      return const LinearProgressIndicator(
        semanticsLabel: 'Loading categories',
      );
    }
    final error = _categories.error.value;
    if (error != null) {
      return Column(
        children: [
          Text(error),
          TextButton(onPressed: _categories.retry, child: const Text('Retry')),
        ],
      );
    }
    final choices = _choices;
    if (choices.isEmpty) {
      return const Text(
        'Add an active category in Categories to use this type.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final category in choices)
              ChoiceChip(
                key: ValueKey('transaction.category.${category.id}'),
                avatar: CategoryIcon(iconKey: category.iconKey),
                label: Text(category.name),
                tooltip: category.isActive
                    ? null
                    : 'Inactive category retained from this transaction',
                selected: category.id == _categoryId,
                onSelected: (_) => setState(() {
                  _categoryId = category.id;
                  _categoryError = null;
                }),
              ),
          ],
        ),
        if (_categoryError != null)
          Text(
            _categoryError!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    );
  }

  String? _validateAmount(String? text) {
    try {
      UsdAmount.parseTransaction(text ?? '');
      return null;
    } on FormatException catch (error) {
      return error.message;
    } on RangeError {
      return 'Enter a positive amount up to ${UsdAmount.format(UsdAmount.maxAmount)}.';
    }
  }

  Future<void> _pickDate() async {
    final selected = await pickTransactionDate(
      context,
      initialDate: _date,
      helpText: 'Select transaction date',
    );
    if (mounted && selected != null) setState(() => _date = selected);
  }

  void _cancel() {
    if (!_submitting) Navigator.of(context).pop();
  }

  Future<void> _save() async {
    if (_submitting || _transactions.isSaving.value) return;
    FocusScope.of(context).unfocus();
    final valid = _form.currentState!.validate();
    final hasCategory =
        !_categories.isLoading.value &&
        _categories.error.value == null &&
        _choices.any((category) => category.id == _categoryId);
    setState(() {
      _categoryError = hasCategory ? null : 'Choose a category.';
      _saveError = null;
    });
    if (!valid || !hasCategory) return;

    final note = _note.text.trim();
    final transaction = Transaction(
      id: _id,
      accountId: _accountId,
      categoryId: _categoryId!,
      type: _type,
      amount: UsdAmount.parseTransaction(_amount.text),
      date: _date,
      note: note.isEmpty ? null : note,
    );

    // Keep the form locked across dialogs as well as database calls.
    setState(() => _submitting = true);
    try {
      final outcome = await resolveTransactionWrite(
        context,
        _transactions,
        widget.original == null
            ? _transactions.addTransaction(transaction)
            : _transactions.updateTransaction(transaction),
      );
      if (!mounted) return;
      if (outcome.saved) {
        Navigator.of(context).pop(true);
      } else {
        _saveError = outcome.error;
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}
