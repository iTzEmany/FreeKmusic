import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The route on top of the root navigator: what must not stay hidden under a modal follows it.
class TopRoute extends NavigatorObserver {
  final route = ValueNotifier<Route<dynamic>?>(null);

  /// A sheet or a dialog covers the page.
  bool get covered => route.value is PopupRoute;

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) => route.value = topRoute;
}

/// The app's navigator observes it.
final topRouteProvider = Provider<TopRoute>((_) => TopRoute());
