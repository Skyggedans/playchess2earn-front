/// The window a performance panel is asking about.
///
/// The wire form is the uppercase name, which is what the backend's
/// `PerformancePeriod` request parameter parses.
enum PerformancePeriod {
  day,
  week,
  month;

  /// The value the `period` query parameter takes.
  String get query => name.toUpperCase();
}
