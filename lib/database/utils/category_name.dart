/// Derives the display name and lookup key for seeding, creation, renaming,
/// and migration backfills. Reactivation uses the key for lookup and preserves
/// the stored name, key, identity, and icon.
({String name, String key}) normalizeCategoryName(String input) {
  final name = input.trim();
  if (name.isEmpty || name.runes.length > 30 || name.contains('\u0000')) {
    throw ArgumentError.value(input, 'name', 'Use 1 to 30 characters.');
  }
  return (name: name, key: name.toLowerCase());
}

//input validation when searching a category
