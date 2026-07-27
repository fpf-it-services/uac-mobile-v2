import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Set to true when the server returns force_update: true.
/// The router listens to this and blocks all navigation to /update-required.
final forceUpdateProvider = StateProvider<bool>((ref) => false);
