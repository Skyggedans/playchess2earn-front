import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/admin/domain/enums/account_role.dart';
import 'package:playchess2earn/src/features/admin/presentation/role_labels.dart';

/// A role an account holds, staff roles in gold.
class RoleChip extends StatelessWidget {
  const RoleChip({super.key, required this._role});

  final AccountRole _role;

  @override
  Widget build(BuildContext context) {
    final color = _role.isGrantable ? Palette.yellow : Palette.inkDim;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: color.withValues(alpha: 0.6)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          roleLabel(context, _role),
          style: AppText.captionStrong.copyWith(color: color),
        ),
      ),
    );
  }
}
