import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/features/updates/models/app_version.dart';

/// Set to true when the server returns force_update: true.
/// The router listens to this and blocks all navigation to /update-required.
final forceUpdateProvider = StateProvider<bool>((ref) => false);

/// Holds the update info so UpdateRequiredScreen can read it without relying on route extra.
final pendingUpdateProvider = StateProvider<AppVersionInfo?>((ref) => null);
