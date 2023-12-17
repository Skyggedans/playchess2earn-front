import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:playchess2earn/src/components/components.dart';
import 'package:playchess2earn/src/components/lobby/lobby_card.dart';
import 'package:playchess2earn/src/components/play_for_money/play_for_money_card.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/utils/utils.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Logger.root.level = Level.ALL;

  Logger.root.onRecord.listen((record) {
    if (kDebugMode) {
      debugPrint(
          '${record.level.name}: ${record.time}: [${record.loggerName}] ${record.message}');
    }
  });

  // await Firebase.initializeApp(
  //   options: DefaultFirebaseOptions.currentPlatform,
  // );

  runApp(
    ProviderScope(
      observers: [
        AppObserver(),
      ],
      child: const ChessApp(),
    ),
  );
}

class ChessApp extends ConsumerWidget {
  const ChessApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeData = ref.watch(themeDataProvider);

    return MaterialApp(
      theme: themeData,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const HomePage(),
      onGenerateTitle: (context) => context.l10n.appTitle,
    );
  }
}

class HomePage extends ConsumerStatefulWidget {
  const HomePage({
    super.key,
  });

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.l10n.appTitle,
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        toolbarHeight: 40,
        actions: const [
          MainMenu(),
          SizedBox(
            width: 10,
          ),
        ],
      ),
      body: const SingleChildScrollView(
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PlayForMoneyCard(),
                LobbyCard(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
