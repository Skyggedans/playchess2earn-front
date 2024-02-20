import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/utils/context_extension.dart';

class EmailConfirmPage extends HookConsumerWidget {
  const EmailConfirmPage({
    super.key,
    required this.token,
  });

  final String token;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userRepositoryProvider);
    user.confirmEmail(token: token);

    return const SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [Text("Email confirmed")],
      ),
    );
  }
}
