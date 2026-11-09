import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/cents_input_formatter.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';
import 'package:playchess2earn/src/features/wallet/application/test_money_admin_provider.dart';

/// Test money for the stand (EG-709): an admin credits any account, so staked
/// games can be played there before deposits are live.
///
/// For administrators only, and it says so by not existing for anyone else.
/// The server refuses every other caller regardless, and has no route at all
/// while test credits are switched off.
class AdminTestMoneyPage extends ConsumerWidget {
  const AdminTestMoneyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    if (user.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (user.value?.isAdmin != true) return const NotFoundPage();

    return const _CreditForm();
  }
}

class _CreditForm extends HookConsumerWidget {
  const _CreditForm();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet.testMoney;
    final nickname = useTextEditingController();
    final amount = useTextEditingController();
    final isBusy = useState(false);
    final outcome = useState<String?>(null);

    Future<void> credit() async {
      final name = nickname.text.trim();
      final sum = double.tryParse(amount.text.trim().replaceAll(',', '.'));

      if (name.isEmpty) return;

      if (sum == null || sum <= 0 || sum > _maxCredit || !_isWholeCents(sum)) {
        outcome.value = t.badAmount;

        return;
      }

      isBusy.value = true;

      try {
        final available = await ref
            .read(creditTestMoneyUseCaseProvider)
            .call(nickname: name, amountUsd: sum);

        outcome.value = t.credited(
          nickname: name,
          balance: available.toStringAsFixed(2),
        );
      } catch (failure) {
        if (!context.mounted) return;

        outcome.value = _refusal(context, failure);
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: PageContent(
          top: 28,
          maxWidth: 520,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Text(t.title, style: AppText.h2),
              const SizedBox(height: 8),
              Text(t.subtitle, style: AppText.bodyDim),
              const SizedBox(height: 20),
              TextField(
                key: E2eKeys.adminTestMoneyNickname,
                controller: nickname,
                decoration: InputDecoration(labelText: t.nickname),
              ),
              const SizedBox(height: 12),
              TextField(
                key: E2eKeys.adminTestMoneyAmount,
                controller: amount,
                inputFormatters: const [CentsInputFormatter()],
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: t.amount),
              ),
              const SizedBox(height: 20),
              GoldButton(
                key: E2eKeys.adminTestMoneyCredit,
                onPressed: isBusy.value ? null : credit,
                child: Text(t.credit),
              ),
              if (outcome.value != null) ...[
                const SizedBox(height: 16),
                Text(outcome.value!, style: AppText.body),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// A 404 with the server's own "No user" is an unknown nickname; any other
  /// 404 is the route not being there, i.e. test credits switched off.
  String _refusal(BuildContext context, Object failure) {
    final t = context.t.wallet.testMoney;

    if (failure is! DioException) return t.failed;

    final response = failure.response;
    final body = response?.data;
    final message = body is Map ? body['message'] : null;

    return switch (response?.statusCode) {
      404 when message is String && message.startsWith('No user') =>
        t.noSuchPlayer,
      404 => t.unavailable,
      400 => t.badAmount,
      _ => t.failed,
    };
  }
}

/// The server's ceiling for one credit.
const _maxCredit = 10000;

bool _isWholeCents(double value) =>
    (value * 100).roundToDouble() == value * 100;
