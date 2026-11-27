import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/services/notify_service.dart';

final notifyServiceProvider = Provider<NotifyService>(
  (ref) => NotifyService(),
);
