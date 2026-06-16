import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';

class EmailConfirmPage extends HookConsumerWidget {
  const EmailConfirmPage({super.key, required this._token});

  final String _token;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    useEffect(() {
      ref.read(confirmEmailUseCaseProvider).call(token: _token);

      return null;
    }, const []);

    return const SingleChildScrollView(
      child: Column(mainAxisSize: .min, children: [Text("Email confirmed")]),
    );
  }
}
