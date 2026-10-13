import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/theme/app_theme.dart';

/// Enveloppe un widget dans le minimum nécessaire pour être monté en test :
/// MaterialApp (thème + Directionality) et un Scaffold.
///
/// [size] force une taille d'écran — utile pour les widgets responsifs.
Widget wrap(
  Widget child, {
  Size? size,
  List<Override> overrides = const [],
  ThemeData? theme,
}) {
  Widget app = MaterialApp(
    theme: theme ?? AppTheme.light,
    home: Scaffold(body: child),
  );

  if (size != null) {
    app = MediaQuery(
      data: MediaQueryData(size: size),
      child: app,
    );
  }

  return ProviderScope(overrides: overrides, child: app);
}

/// Monte un écran qui utilise `context.go` / `context.push` : GoRouter doit
/// être présent dans l'arbre, sinon l'appel lève.
///
/// [extraRoutes] déclare les destinations attendues pour vérifier une navigation.
Widget wrapRouted(
  Widget screen, {
  String initialLocation = '/',
  List<GoRoute> extraRoutes = const [],
  List<Override> overrides = const [],
}) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(path: '/', builder: (_, _) => screen),
      ...extraRoutes,
    ],
  );

  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(
      theme: AppTheme.light,
      routerConfig: router,
    ),
  );
}

/// Largeurs de référence correspondant à `Breakpoints`.
abstract final class TestSizes {
  static const phone = Size(400, 800);
  static const tablet = Size(800, 1000);
  static const desktop = Size(1400, 900);
}
