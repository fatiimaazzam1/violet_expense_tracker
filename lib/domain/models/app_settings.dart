import 'package:decimal/decimal.dart';

enum ThemePreference { light, dark }

enum ReportingCurrency { usd, lbp }

final class AppSettings {
  AppSettings({
    this.theme = ThemePreference.light,
    this.reportingCurrency = ReportingCurrency.usd,
    this.lbpPerUsd,
    this.onboardingCompleted = false,
  }) {
    final rate = lbpPerUsd;

    if (rate != null) {
      // Exchange rate must be positive.
      if (rate <= Decimal.zero) {
        throw RangeError('Use a positive exchange rate.');
      }

      // Exchange rate supports up to two decimal places.
      if (rate.scale > 2) {
        throw RangeError('Exchange rate cannot exceed two decimal places.');
      }
    }

    // LBP requires a configured exchange rate.
    if (reportingCurrency == ReportingCurrency.lbp && rate == null) {
      throw ArgumentError('A configured exchange rate is required for LBP.');
    }
  }

  final ThemePreference theme;
  final ReportingCurrency reportingCurrency;

  // Exact LBP per USD exchange rate.
  // Example: Decimal.parse('89500.50').
  final Decimal? lbpPerUsd;

  final bool onboardingCompleted;
}
