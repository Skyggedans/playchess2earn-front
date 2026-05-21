import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/features/notifications/data/models/notification.dart';

import 'notification.auto_mappr.dart';

@AutoMappr([
  MapType<StompNotificationModel, Notification>(),
], converters: converters)
class NotificationMapper extends $NotificationMapper {}
