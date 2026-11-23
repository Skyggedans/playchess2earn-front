// The wallet feature's public modal surface.
// Consumer: the app router (`/wallet/deposit`, `/wallet/withdraw`,
// `/wallet/withdraw/:id` and `/wallet/history`), reached from the header
// balance popover, the account menu, the home page, the profile wallet tabs,
// and every "add funds" prompt.
// The AI analysis credit packs (EG-807), opened by the analysis feature's
// unlock panel once the player has no credit left.
export 'package:playchess2earn/src/features/wallet/presentation/dialogs/analysis_credit_packs_dialog.dart'
    show showAnalysisCreditPacks;
export 'package:playchess2earn/src/features/wallet/presentation/dialogs/wallet_deposit_dialog.dart'
    show WalletDepositDialog;
export 'package:playchess2earn/src/features/wallet/presentation/dialogs/wallet_history_dialog.dart'
    show WalletHistoryDialog;
export 'package:playchess2earn/src/features/wallet/presentation/dialogs/wallet_withdraw_dialog.dart'
    show WalletWithdrawDialog;
export 'package:playchess2earn/src/features/wallet/presentation/dialogs/wallet_withdraw_status_dialog.dart'
    show WalletWithdrawStatusDialog;
