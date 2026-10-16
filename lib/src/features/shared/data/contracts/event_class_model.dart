// ignore_for_file: constant_identifier_names

/// Mirrors the backend `EventClass`.
///
/// [UNKNOWN] is client-only, as everywhere else on the wire: a class this
/// build predates must not make a whole schedule fail to decode.
enum EventClassModel { CASUAL, RATED, YOUTH, UNKNOWN }
