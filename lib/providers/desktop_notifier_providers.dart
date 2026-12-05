import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/notifications/desktop_notifier.dart';

/// System notifications on Linux and Windows; null elsewhere (D-874).
final desktopNotifierProvider = Provider<DesktopNotifier?>((ref) => desktopNotifierForPlatform());
