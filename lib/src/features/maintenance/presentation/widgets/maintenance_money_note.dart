import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The gold-tinted reassurance box (design `.maint-money`).
///
/// First thing under the heading, on purpose: the legend of the whole error
/// screen set is "money emergencies answer 'where's my money' first", and an
/// outage is the loudest money emergency the product has.
class MaintenanceMoneyNote extends StatelessWidget {
  const MaintenanceMoneyNote({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.maintenance.money;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Palette.yellow.withValues(alpha: 0.10),
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.lineStrong),
      ),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.verified_user_outlined,
              size: 19,
              color: Palette.yellow,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: t.title,
                    style: AppText.bodyBold.copyWith(
                      fontSize: 14.5,
                      height: 1.5,
                    ),
                  ),
                  TextSpan(text: ' ${t.body}'),
                ],
              ),
              style: AppText.bodyDim.copyWith(fontSize: 14.5, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
