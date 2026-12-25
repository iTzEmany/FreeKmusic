import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The clock of the greeting; tests override it to be independent of the time of day.
final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);
