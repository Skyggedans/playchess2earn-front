import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/cents_input_formatter.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/kyc_standing_chip.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_fields.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_toggle.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

/// Settings → Payments: the standing auto-withdrawal instruction, read from and
/// written to the server. Nothing here is local state — the switch used to flip
/// a `useState` and forget it, which promised a payout the platform never made.
class PaymentsSection extends ConsumerWidget {
  const PaymentsSection({super.key, required this.onOpenResponsiblePlay});

  final VoidCallback onOpenResponsiblePlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.settings.payments;
    final configAsync = ref.watch(walletAutoWithdrawalProvider);

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        SettingsCard(
          title: t.title,
          // Where the mockup puts it, and where it is read: the question this
          // card answers is "can I withdraw?", and verification is half of
          // that answer. Security keeps the row with the way in.
          trailing: const KycStandingChip(),
          children: [
            configAsync.when(
              data: (config) => _AutoWithdraw(config: config),
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: PfSpinner()),
              ),
              error: (_, _) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: PfMuted(context.t.settings.loadFailed),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        SettingsCard(
          title: t.limitsTitle,
          trailing: Text(
            t.limitsHint,
            style: AppText.caption.copyWith(color: Palette.inkFaint),
          ),
          children: [
            SettingsRow(
              label: t.limits,
              description: t.limitsDesc,
              hasDivider: false,
              control: GhostButton(
                onPressed: onOpenResponsiblePlay,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                child: Text(
                  t.openResponsiblePlay,
                  style: AppText.captionStrong,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The switch, its threshold and its destination.
///
/// The destination is a choice among addresses the server has already paid this
/// user at, never a free-form field: with no 2FA on the account, a typed payout
/// address would let a stolen session redirect the balance. With no such address
/// yet, the switch cannot be turned on at all.
///
/// All three controls commit optimistically and roll back on a failed save —
/// the toggle most of all, since a switch that shows OFF while the server still
/// holds the instruction means the scheduler keeps paying out with nothing on
/// screen to say so.
class _AutoWithdraw extends HookConsumerWidget {
  const _AutoWithdraw({required this._config});

  final WalletAutoWithdrawal _config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.settings.payments;

    final addresses = _config.availableAddresses;
    final hasAddresses = addresses.isNotEmpty;

    // A stored destination can outlive its own network being offered (the
    // network was turned off in config): the player still has a live
    // instruction, just nothing left to pick from. That is a different state
    // from never having withdrawn at all, and it must never block turning off.
    final hasStoredDestination = _config.toAddress != null;

    final isOn = useState(_config.isEnabled);

    // The (network, token, address) the player picked, held exactly as given
    // — never pre-resolved against [addresses]. Resolving it here would
    // silently swap a stored destination the whitelist no longer offers for
    // whatever happens to sit first on the list, which is exactly how a
    // threshold edit used to redirect a live instruction's payout to an
    // address the player never chose. [effectiveDestination] below is the
    // *resolved* view, used only where standing in for a genuinely absent
    // selection is correct — never to paper over a real one gone missing.
    //
    // The server's row order also isn't guaranteed stable across a refetch,
    // so [effectiveDestination] is recomputed fresh against the *current*
    // [addresses] on every build rather than cached as a position.
    final selectedDestination = useState<WalletPayoutAddress?>(
      _stored(_config),
    );
    final effectiveDestination = _resolve(addresses, selectedDestination.value);

    // What a commit actually sends: the player's own destination whenever
    // there is one — on file or freshly picked — even if the whitelist no
    // longer carries it. Only falls through to [effectiveDestination] when
    // nothing has ever been chosen at all, i.e. there is no destination to
    // preserve.
    final currentDestination =
        selectedDestination.value ?? effectiveDestination;

    // What the server last accepted — the description reads this, never the
    // live field text, so a keystroke can't narrate a change that was never
    // sent. Only a successful submit moves it.
    final storedThreshold = useState(
      _config.thresholdUsd ?? _config.minThresholdUsd,
    );

    final thresholdController = useTextEditingController(
      text: _usd(storedThreshold.value),
    );

    final error = useState<String?>(null);

    useListenable(thresholdController);

    final typedThreshold = double.tryParse(thresholdController.text.trim());
    final isThresholdUnparseable = typedThreshold == null;
    final isThresholdBelowMinimum =
        typedThreshold != null && typedThreshold < _config.minThresholdUsd;

    final canToggle = hasAddresses || isOn.value;

    // Sends the whole instruction; each caller owns its own optimistic update
    // and rolls it back on failure. [destination] is resolved by the caller,
    // never guessed here — every caller passes [currentDestination] except
    // [selectDestination], which passes the address the player just tapped.
    // Null only in the one state that has no destination to fall back on at
    // all (never withdrawn, nothing picked yet), which no caller can reach
    // with the switch on.
    Future<bool> commit({
      required bool isEnabled,
      required double thresholdUsd,
      required WalletPayoutAddress? destination,
    }) async {
      if (destination == null) {
        error.value = t.autoWithdrawSaveFailed;

        return false;
      }

      try {
        await ref
            .read(walletActionsProvider.notifier)
            .saveAutoWithdrawal(
              isEnabled: isEnabled,
              thresholdUsd: thresholdUsd,
              network: destination.network,
              token: destination.token,
              toAddress: destination.address,
            );

        error.value = null;

        return true;
      } catch (_) {
        error.value = t.autoWithdrawSaveFailed;

        return false;
      }
    }

    Future<void> toggle(bool value) async {
      final previous = isOn.value;

      isOn.value = value;

      final isSaved = await commit(
        isEnabled: value,
        thresholdUsd: storedThreshold.value,
        destination: currentDestination,
      );

      // Only synced into local state on success: a rolled-back toggle must
      // leave the destination exactly as it was too.
      if (isSaved) {
        selectedDestination.value = currentDestination;
      } else {
        isOn.value = previous;
      }
    }

    // Off, there is no live instruction for a pick to update — the switch is
    // the only thing a save would change, and toggle() already owns that.
    // Staging the pick locally and letting toggle(true) carry it is what
    // lets a player stuck off (their stored destination no longer
    // whitelisted) choose a valid one and turn back on: turning on always
    // sends [currentDestination], which reads this staged pick first.
    Future<void> selectDestination(WalletPayoutAddress picked) async {
      if (!isOn.value) {
        selectedDestination.value = picked;

        return;
      }

      final previous = selectedDestination.value;

      selectedDestination.value = picked;

      final isSaved = await commit(
        isEnabled: isOn.value,
        thresholdUsd: storedThreshold.value,
        destination: picked,
      );

      if (!isSaved) {
        selectedDestination.value = previous;
      }
    }

    Future<void> submitThreshold(String text) async {
      final parsed = _validThreshold(text, _config.minThresholdUsd);

      // Refused locally, never sent: the persistent hint below the field
      // already says why (it just turned red), and the typed text is left in
      // place so fixing a typo doesn't mean retyping the whole value.
      if (parsed == null) return;

      final isSaved = await commit(
        isEnabled: isOn.value,
        thresholdUsd: parsed,
        destination: currentDestination,
      );

      if (isSaved) {
        storedThreshold.value = parsed;
        selectedDestination.value = currentDestination;
      } else {
        thresholdController.text = _usd(storedThreshold.value);
      }
    }

    // The "nothing is being paid out" reassurance and the "turn it off here"
    // pointer are both only true while the switch reads on — off, there is
    // nothing running to reassure about and no live control that sentence
    // could be pointing at. Shared by [emptyPickerMessage] (no addresses at
    // all) and the in-picker notice below (addresses exist, but not the
    // stored one) — both name the same fact, just with a different lead-in.
    String destinationUnavailableMessage() {
      if (!isOn.value) return t.autoWithdrawDestinationUnavailable;

      return '${t.autoWithdrawDestinationUnavailable} '
          '${t.autoWithdrawDestinationUnavailableWhileOn}';
    }

    // Never having withdrawn, a live instruction whose destination the switch
    // can still stop, and the same instruction already off, are three
    // different truths — collapsing the last two loses either the "nothing is
    // paying out" reassurance or, once the switch is off, an instruction to
    // turn off a control that no longer exists.
    String emptyPickerMessage() {
      if (!hasStoredDestination) return t.autoWithdrawNeedsHistory;

      return destinationUnavailableMessage();
    }

    // The addresses list can be non-empty and still miss the one destination
    // that actually matters: a stored (or just-picked) address the whitelist
    // has since dropped. Showing it "selected" among options that aren't it
    // would be the same silent-swap lie the picker exists to avoid — so the
    // picker shows nothing chosen instead, with the real saved address named
    // as the (unselectable) hint text, and a plain notice above it.
    final isStoredDestinationMissing =
        selectedDestination.value != null &&
        !addresses.contains(selectedDestination.value);

    final pickerSelection = isStoredDestinationMissing
        ? null
        : effectiveDestination;

    // The flat per-filing network fee, read from the same catalogue the
    // manual withdraw dialog quotes from rather than a hardcoded figure.
    // Absent while loading or on error just omits the line instead of
    // blocking the rest of the section on it.
    final networksAsync = ref.watch(walletNetworksProvider);
    final feeUsd = currentDestination == null
        ? null
        : networksAsync.asData?.value
              .where((n) => n.network == currentDestination.network)
              .map((n) => n.withdrawalFeeUsd)
              .firstOrNull;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        SettingsRow(
          label: t.autoWithdraw,
          description: t.autoWithdrawDesc(
            threshold: _usd(storedThreshold.value),
          ),
          hasDivider: hasAddresses,
          control: SettingsToggle(
            isOn: isOn.value,
            onChanged: canToggle ? (v) => toggle(v) : null,
          ),
        ),
        if (!hasAddresses)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 10),
            child: PfMuted(emptyPickerMessage()),
          ),
        // Shown whether the switch is on or off, whenever there is at least
        // one whitelisted address to choose from: off is exactly the state a
        // player whose stored destination fell off the whitelist is stuck
        // in, and picking a valid one here is the only way back to on — the
        // picker cannot live inside the on-only block below.
        if (hasAddresses) ...[
          const SizedBox(height: 12),
          SettingsFieldLabel(text: t.destination),
          if (isStoredDestinationMissing)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: PfMuted(destinationUnavailableMessage()),
            ),
          SettingsSelect(
            options: [
              for (final a in addresses) (a, _addressLabel(context, a)),
            ],
            selected: pickerSelection,
            hintText: isStoredDestinationMissing
                ? _addressLabel(context, selectedDestination.value!)
                : null,
            onSelect: (v) => selectDestination(v),
          ),
        ],
        if (isOn.value && hasAddresses) ...[
          const SizedBox(height: 12),
          SettingsFieldLabel(text: t.threshold),
          SettingsTextField(
            controller: thresholdController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: const [CentsInputFormatter()],
            onSubmitted: (v) => submitThreshold(v),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              isThresholdUnparseable
                  ? t.thresholdInvalid
                  : t.thresholdMin(amount: _usd(_config.minThresholdUsd)),
              style: AppText.caption.copyWith(
                color: (isThresholdUnparseable || isThresholdBelowMinimum)
                    ? Palette.red
                    : Palette.inkFaint,
              ),
            ),
          ),
          if (feeUsd != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                t.autoWithdrawFee(fee: _usd(feeUsd)),
                style: AppText.caption.copyWith(color: Palette.inkFaint),
              ),
            ),
        ],
        if (error.value != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              error.value!,
              style: AppText.caption.copyWith(color: Palette.red),
            ),
          ),
      ],
    );
  }
}

/// Always two decimals — the seed text, the description and the minimum
/// notice all agree, so a fractional stored threshold neither displays
/// rounded nor gets written back rounded on the next save.
String _usd(double amount) => amount.toStringAsFixed(2);

/// Null for anything the server would refuse: unparseable, empty, or below
/// [minimum]. The caller must not send a value this returns null for.
double? _validThreshold(String text, double minimum) {
  final parsed = double.tryParse(text.trim());

  if (parsed == null || parsed < minimum) return null;

  return parsed;
}

/// The server's stored destination as a [WalletPayoutAddress], or null if
/// [config] has none. Built from all three fields together — never from
/// [WalletAutoWithdrawal.toAddress] alone — so a wallet whitelisted under two
/// tokens is never confused with itself under the other one.
WalletPayoutAddress? _stored(WalletAutoWithdrawal config) {
  final network = config.network;
  final token = config.token;
  final address = config.toAddress;

  if (network == null || token == null || address == null) return null;

  return WalletPayoutAddress(network: network, token: token, address: address);
}

/// [wanted] itself when [addresses] still holds it — equality is the whole
/// (network, token, address) triple, generated by Freezed, so this is never
/// fooled by two entries that merely share an address — the first entry when
/// [wanted] isn't offered any more but something else is, and null when
/// nothing is offered.
///
/// Called fresh on every build against whatever [addresses] currently is,
/// never cached as a position: the server makes no ordering promise across a
/// refetch, and a cached index checked against a list it wasn't derived from
/// is exactly the unguarded lookup that used to throw.
WalletPayoutAddress? _resolve(
  List<WalletPayoutAddress> addresses,
  WalletPayoutAddress? wanted,
) {
  if (addresses.isEmpty) return null;

  if (wanted != null && addresses.contains(wanted)) return wanted;

  return addresses.first;
}

String _addressLabel(BuildContext context, WalletPayoutAddress address) {
  final w = context.t.wallet;

  final network = switch (address.network) {
    .eth => w.network.eth,
    .trx => w.network.trx,
  };

  final token = switch (address.token) {
    .usdt => w.token.usdt,
    .usdc => w.token.usdc,
  };

  return '$network · $token · ${address.address}';
}
