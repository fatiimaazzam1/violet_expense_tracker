import 'transaction_type.dart';

/// A category keeps its identity when its name or availability changes.
final class Category {
  Category({
    required this.id,
    required this.name,
    required this.type,
    required this.iconKey,
    required this.isDefault,
    required this.isActive,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'A category ID is required.');
    }
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'A category name is required.');
    }
    if (iconKey.trim().isEmpty) {
      throw ArgumentError.value(
        iconKey,
        'iconKey',
        'A category icon is required.',
      );
    }
  }

  final String id;
  final String name;
  final TransactionType type;
  final String iconKey;
  final bool isDefault;
  final bool isActive;
}
