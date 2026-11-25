import 'package:playchess2earn/src/features/wallet/data/models/network_mode.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/network_mode.dart';

/// Only a clear TESTNET or MAINNET counts; anything else is off, so a server
/// that grows a mode never puts the test ribbon on the real site.
WalletNetworkMode walletNetworkModeFromModel(NetworkModeModel source) =>
    switch (source.mode) {
      'TESTNET' => .testnet,
      'MAINNET' => .mainnet,
      _ => .off,
    };
