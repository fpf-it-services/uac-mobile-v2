import 'package:flutter_riverpod/flutter_riverpod.dart';

enum CooperationScope { national, international }

final publicScopeProvider = StateProvider<CooperationScope>(
  (ref) => CooperationScope.international,
);
