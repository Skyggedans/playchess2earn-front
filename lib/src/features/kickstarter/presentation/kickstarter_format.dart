import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';

/// US cents as dollars with thousands separators: `123456` → `$1,234.56`.
String formatCents(int cents) {
  final isNegative = cents < 0;
  final absolute = cents.abs();
  final dollars = (absolute ~/ 100).toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  final rest = (absolute % 100).toString().padLeft(2, '0');

  return '${isNegative ? '−' : ''}\$$dollars.$rest';
}

/// `2027-01-10`.
String formatDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// A platform's name as its brand writes it; brand names are not translated.
String platformName(CreatorPlatform platform) => switch (platform) {
  .youtube => 'YouTube',
  .tiktok => 'TikTok',
  .instagram => 'Instagram',
  .x => 'X',
  .telegram => 'Telegram',
  .twitch => 'Twitch',
  .other || .unknown => 'Other',
};

/// Dollars typed by the admin (`1,234.5`) as cents, rounding down; null when
/// it is not a number.
int? centsFromDollars(String input) {
  final text = input.replaceAll(',', '').replaceAll(r'$', '').trim();

  if (text.isEmpty) return null;

  final value = double.tryParse(text);

  if (value == null || value < 0) return null;

  return (value * 100 + 1e-6).floor();
}
