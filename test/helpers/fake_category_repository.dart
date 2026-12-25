import 'dart:async';

import 'package:violet_expense_tracker/database/utils/category_name.dart';
import 'package:violet_expense_tracker/domain/models/add_category_result.dart';
import 'package:violet_expense_tracker/domain/models/category.dart';
import 'package:violet_expense_tracker/domain/models/transaction_type.dart';
import 'package:violet_expense_tracker/repositories/contracts/category_repository.dart';

class FakeCategoryRepository implements CategoryRepository {
  FakeCategoryRepository({
    List<Category> categories = const <Category>[],
    this.emitInitialCategories = false,
  }) : _categories = List<Category>.of(categories);

  final List<StreamController<List<Category>>> streams =
      <StreamController<List<Category>>>[];
  final bool emitInitialCategories;
  final List<Category> _categories;

  Object? writeFailure;
  Completer<AddCategoryResult>? pendingAdd;
  Completer<void>? cancellationGate;
  AddCategoryResult? nextAddResult;

  int addCalls = 0;
  int _nextId = 0;

  List<Category> get categories => List<Category>.unmodifiable(_categories);

  StreamController<List<Category>> get currentStream => streams.last;

  @override
  Stream<List<Category>> watchCategories() {
    late final StreamController<List<Category>> stream;
    stream = StreamController<List<Category>>(
      onListen: emitInitialCategories ? () => stream.add(categories) : null,
      onCancel: () async {
        await cancellationGate?.future;
      },
    );
    streams.add(stream);
    return stream.stream;
  }

  @override
  Future<Category?> findById(String id) async {
    for (final category in _categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  @override
  Future<Category?> findByName(TransactionType type, String name) async {
    final key = normalizeCategoryName(name).key;
    for (final category in _categories) {
      if (category.type == type &&
          normalizeCategoryName(category.name).key == key) {
        return category;
      }
    }
    return null;
  }

  void checkFailure() {
    final failure = writeFailure;
    if (failure != null) throw failure;
  }

  @override
  Future<AddCategoryResult> addCategory({
    required String name,
    required TransactionType type,
    required String iconKey,
  }) async {
    addCalls++;
    checkFailure();

    final pending = pendingAdd;
    if (pending != null) return pending.future;

    final resultOverride = nextAddResult;
    if (resultOverride != null) {
      nextAddResult = null;
      return resultOverride;
    }

    final normalized = normalizeCategoryName(name);
    final existing = await findByName(type, normalized.name);
    if (existing != null) {
      if (existing.isActive) {
        throw ArgumentError('Category already exists.');
      }

      _replace(
        existing,
        Category(
          id: existing.id,
          name: existing.name,
          type: existing.type,
          iconKey: existing.iconKey,
          isDefault: existing.isDefault,
          isActive: true,
        ),
      );
      _emitCategories();
      return AddCategoryResult.reactivated;
    }

    _categories.add(
      Category(
        id: 'fake-category-${++_nextId}',
        name: normalized.name,
        type: type,
        iconKey: iconKey,
        isDefault: false,
        isActive: true,
      ),
    );
    _emitCategories();
    return AddCategoryResult.created;
  }

  @override
  Future<void> renameCategory({
    required String id,
    required String name,
  }) async {
    checkFailure();
    final existing = await findById(id);
    if (existing == null) return;
    if (existing.isDefault) {
      throw ArgumentError('Default categories cannot be renamed.');
    }
    if (!existing.isActive) {
      throw ArgumentError('Inactive categories cannot be renamed.');
    }

    final normalized = normalizeCategoryName(name);
    final duplicate = await findByName(existing.type, normalized.name);
    if (duplicate != null && duplicate.id != id) {
      throw ArgumentError('Category already exists.');
    }

    _replace(
      existing,
      Category(
        id: existing.id,
        name: normalized.name,
        type: existing.type,
        iconKey: existing.iconKey,
        isDefault: existing.isDefault,
        isActive: existing.isActive,
      ),
    );
    _emitCategories();
  }

  @override
  Future<void> deactivateCategory(String id) async {
    checkFailure();
    final existing = await findById(id);
    if (existing == null) return;
    if (existing.isDefault) {
      throw ArgumentError('Default categories cannot be deactivated.');
    }

    _replace(
      existing,
      Category(
        id: existing.id,
        name: existing.name,
        type: existing.type,
        iconKey: existing.iconKey,
        isDefault: existing.isDefault,
        isActive: false,
      ),
    );
    _emitCategories();
  }

  void _replace(Category oldCategory, Category newCategory) {
    final index = _categories.indexOf(oldCategory);
    _categories[index] = newCategory;
  }

  void _emitCategories() {
    final snapshot = categories;
    for (final stream in streams) {
      if (!stream.isClosed) stream.add(snapshot);
    }
  }
}
