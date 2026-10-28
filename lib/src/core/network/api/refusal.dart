import 'package:dio/dio.dart';

/// Whether [error] is the server refusing this caller — a 401 or a 403 — as
/// opposed to failing.
///
/// The difference decides what a surface does with it: a refusal is an answer
/// about who is asking, and a block that is not for this viewer goes away
/// quietly. Anything else is a fault, and a section that vanishes on a fault
/// leaves the viewer unable to tell it from "there is nothing here".
bool isRefusalError(Object? error) =>
    error is DioException &&
    (error.response?.statusCode == 401 || error.response?.statusCode == 403);
