//storage independent error handling for repository layer
enum RepositoryFailureKind { storage, invalidData, aggregateOverflow }

final class RepositoryException implements Exception {
  const RepositoryException({
    required this.operation,
    required this.kind,
    required this.cause,
  });

  final String operation;
  final RepositoryFailureKind kind;
  final Object cause;

  @override
  String toString() => 'RepositoryException($operation, ${kind.name}): $cause';
}
