import 'package:money2/money2.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'currencies.g.dart';

@Riverpod(keepAlive: true)
Currencies currencies(CurrenciesRef ref) {
  final currencies = Currencies();

  currencies.register(Currency.create('USDT', 2, symbol: ''));

  return currencies;
}
