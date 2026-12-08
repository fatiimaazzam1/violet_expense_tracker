import '../../domain/models/transaction_type.dart';

const defaultCategories =
    <({String id, String name, TransactionType type, String iconKey})>[
      (
        id: 'food',
        name: 'Food',
        type: TransactionType.expense,
        iconKey: 'food',
      ),
      (
        id: 'transport',
        name: 'Transport',
        type: TransactionType.expense,
        iconKey: 'transport',
      ),
      (
        id: 'bills',
        name: 'Bills',
        type: TransactionType.expense,
        iconKey: 'bills',
      ),
      (
        id: 'shopping',
        name: 'Shopping',
        type: TransactionType.expense,
        iconKey: 'shopping',
      ),
      (
        id: 'salary',
        name: 'Salary',
        type: TransactionType.income,
        iconKey: 'wallet',
      ),
      (
        id: 'freelance',
        name: 'Freelance',
        type: TransactionType.income,
        iconKey: 'wallet',
      ),
      (
        id: 'sales',
        name: 'Sales',
        type: TransactionType.income,
        iconKey: 'tag',
      ),
      (id: 'gift', name: 'Gift', type: TransactionType.income, iconKey: 'tag'),
      (
        id: 'other_income',
        name: 'Other',
        type: TransactionType.income,
        iconKey: 'category',
      ),
    ];
