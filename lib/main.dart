import 'dart:developer';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:playchess2earn/src/components/components.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/utils/utils.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initPlatformSpecifics();

  Logger.root.level = Level.ALL;
  // Logger.root.onRecord.listen((record) {
  // log(
  //   record.message,
  //   name: record.loggerName,
  //   time: record.time,
  //   level: record.level.value,
  // );
  // stdout.writeln(record.message);
  // });

  // await Firebase.initializeApp(
  //   options: DefaultFirebaseOptions.currentPlatform,
  // );

  runApp(
    ProviderScope(
      observers: [
        AppObserver(),
      ],
      child: const _EagerInitialization(
        child: ChessApp(),
      ),
    ),
  );
}

class ChessApp extends ConsumerWidget {
  const ChessApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeData = ref.watch(themeDataProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => context.l10n.appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
      theme: themeData,
      builder: (context, child) {
        return Scaffold(
          appBar: AppBar(
            backgroundColor: context.appColors.backgroundSwatch.shade500,
            title: Text(
              context.l10n.appTitle,
              style: TextStyle(
                color: context.colorScheme.primary,
              ),
            ),
            toolbarHeight: 40,
            actions: const [
              MainMenu(),
              Spacer10(),
            ],
          ),
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.2],
                colors: [
                  context.appColors.backgroundSwatch.shade500,
                  context.appColors.backgroundSwatch.shade600,
                ],
              ),
            ),
            child: child,
          ),
        );
      },
    );
  }
}

class _EagerInitialization extends ConsumerWidget {
  const _EagerInitialization({
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(currenciesProvider);
    ref.watch(accessTokenStateProvider);

    return child;
  }
}
