import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Adds a player to the brand's team.
Future<void> showMemberAddDialog(
  BuildContext context, {
  required String slug,
}) => showDialog<void>(
  context: context,
  builder: (_) => MemberAddDialog(slug: slug),
);

class MemberAddDialog extends HookConsumerWidget {
  const MemberAddDialog({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const AlertDialog();
  }
}
