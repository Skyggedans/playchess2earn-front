// The wallet feature's public dialogs.
// Consumer: the app router (`/add-funds` renders [WalletDepositDialog] as a
// modal route, so the header balance pill, the home page and the challenge
// dialog all reach the real deposit flow).
export 'package:playchess2earn/src/features/wallet/presentation/dialogs/wallet_deposit_dialog.dart'
    show WalletDepositDialog, showWalletDepositDialog;
