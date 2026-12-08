import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';

class DecimalConverter extends TypeConverter<Decimal, String> {
  const DecimalConverter();

  @override
  Decimal fromSql(String fromDb) {
    return Decimal.parse(fromDb);
  }

  @override
  String toSql(Decimal value) {
    //protect conversion accuracy
    if (value.scale > 2) {
      throw RangeError('Stored amounts cannot exceed two decimal places.');
    }

    return value.toStringAsFixed(2);
  }
}

//Each layer should protect its own responsibilities.
//We cannot assume that every database operation will always pass through our domain validation
