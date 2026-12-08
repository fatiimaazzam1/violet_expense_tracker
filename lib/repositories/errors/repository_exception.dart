// Storage-independent error handling for the repository layer.
enum RepositoryFailureKind { storage, invalidData }

final class RepositoryException implements Exception {
  const RepositoryException({
    required this.operation, //findCash
    required this.kind, //storage
    required this.cause, //sqliteexception..
  });

  final String operation;
  final RepositoryFailureKind kind;
  final Object cause;

  @override
  String toString() => 'RepositoryException($operation, ${kind.name}): $cause';
}
