import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/data/models/notification.dart';
import 'package:playchess2earn/src/features/shared/data/mappers/converters.dart';

import 'notification_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<StompNotificationModel, Notification>(),
], converters: featureConverters)
class NotificationMapper extends $NotificationMapper {}
