import '../../domain/models/category.dart';
import '../../domain/models/transaction_type.dart';

abstract interface class CategoryRepository {
  Future<Category?> findById(String id);
  Future<Category?> findByName(TransactionType type, String name);
}
