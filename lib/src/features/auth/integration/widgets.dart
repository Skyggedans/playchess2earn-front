// Public widgets exposed by the auth feature for cross-feature composition
// (e.g. the app shell embedding the user account menu).
export 'package:playchess2earn/src/features/auth/presentation/widgets/user_account_button.dart';
// The form fields of the auth pages, reused by other public forms (EG-875).
export 'package:playchess2earn/src/features/auth/presentation/widgets/auth_text_field.dart'
    show AuthTextField;
export 'package:playchess2earn/src/features/auth/presentation/widgets/consent_checkbox.dart'
    show ConsentCheckbox;
