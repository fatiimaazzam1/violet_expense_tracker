enum ThemePreference { light, dark }

enum ReportingCurrency { usd, lbp }

final class AppSettings {
  AppSettings({
    this.theme = ThemePreference.light,
    this.reportingCurrency = ReportingCurrency.usd,
    this.lbpPerUsdHundredths,
    this.onboardingCompleted = false,
  }) {
    final rate = lbpPerUsdHundredths;
    if (rate != null && rate <= 0) {
      throw RangeError.value(
        rate,
        'lbpPerUsdHundredths',
        'Use a positive rate.',
      );
    }
    if (reportingCurrency == ReportingCurrency.lbp && rate == null) {
      throw ArgumentError('A configured exchange rate is required for LBP.');
    }
  }

  final ThemePreference theme;
  final ReportingCurrency reportingCurrency;

  /// For example, 89,500.50 LBP per USD is stored as 8,950,050 here.
  final int? lbpPerUsdHundredths;
  final bool onboardingCompleted;
}
