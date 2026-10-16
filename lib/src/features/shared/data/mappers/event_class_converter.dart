import 'package:playchess2earn/src/features/shared/data/contracts/event_class_model.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/event_class.dart';

// A top-level function because AutoMappr's `TypeConverter` lists are `const`
// and so cannot tear off an extension method.
EventClass decodeEventClass(EventClassModel model) => switch (model) {
  .CASUAL => .casual,
  .RATED => .rated,
  .YOUTH => .youth,
  .UNKNOWN => .unknown,
};
