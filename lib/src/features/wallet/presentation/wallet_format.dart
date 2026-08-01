// Small formatting helpers shared by the wallet tabs and dialogs.

import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

extension WalletNetworkChoice on List<WalletNetworkInfo> {
  /// The chain to preselect in the deposit / withdraw pickers: TRC-20 when the
  /// deployment offers it — the cheap USDT rail most players use, and the
  /// design's default — otherwise whatever the backend lists first.
  WalletNetwork get preferredNetwork =>
      firstWhere((info) => info.network == .trx, orElse: () => first).network;
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// A USD amount, unsigned — e.g. `$10.00`.
String walletAmount(double value) => '\$${value.abs().toStringAsFixed(2)}';

/// A USD amount with an explicit sign — e.g. `+$17.00` / `−$5.00`.
String walletSignedAmount(double value) =>
    '${value < 0 ? '−' : '+'}\$${value.abs().toStringAsFixed(2)}';

/// A short date like `Jun 13` (or `Jun 13, 14:02` when [withTime] is set).
String walletDate(DateTime? at, {bool withTime = false}) {
  if (at == null) return '—';

  final date = '${_months[at.month - 1]} ${at.day}';

  if (!withTime) return date;

  final hh = at.hour.toString().padLeft(2, '0');
  final mm = at.minute.toString().padLeft(2, '0');

  return '$date, $hh:$mm';
}

/// A shortened tx hash like `a3f8…9e2c`.
String walletShortHash(String? hash) {
  if (hash == null || hash.isEmpty) return '—';

  if (hash.length <= 12) return hash;

  return '${hash.substring(0, 6)}…${hash.substring(hash.length - 4)}';
}
