import 'package:freezed_annotation/freezed_annotation.dart';

part 'chat_quote.freezed.dart';

/// A compact snapshot of the message a reply quotes — sender handle + text.
@Freezed(toJson: false, fromJson: false)
abstract class ChatQuote with _$ChatQuote {
  const factory ChatQuote({String? who, String? text}) = _ChatQuote;
}
