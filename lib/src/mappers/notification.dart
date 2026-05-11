import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/models.dart';

import 'notification.auto_mappr.dart';

@AutoMappr([
  MapType<StompNotificationModel, Notification>(),
], converters: converters)
class NotificationMapper extends $NotificationMapper {}
