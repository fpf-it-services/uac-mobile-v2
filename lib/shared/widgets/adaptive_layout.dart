import 'package:flutter/widgets.dart';
import 'package:uac_app/core/utils/breakpoints.dart';

/// Affiche [mobile] ou [desktop] selon la largeur de l'écran.
/// Si [desktop] est null, [mobile] s'affiche sur toutes les tailles.
class AdaptiveLayout extends StatelessWidget {
  const AdaptiveLayout({
    super.key,
    required this.mobile,
    this.desktop,
  });

  final WidgetBuilder mobile;
  final WidgetBuilder? desktop;

  @override
  Widget build(BuildContext context) {
    if (desktop != null && Breakpoints.isDesktop(context)) {
      return desktop!(context);
    }
    return mobile(context);
  }
}
