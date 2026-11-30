import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/vet_colors.dart';

/// Pinta atrás dos ícones do sistema e entrega à página o espaço restante.
class VetStatusArea extends StatelessWidget {
  const VetStatusArea({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemStatusBarContrastEnforced: false,
    ),
    child: ColoredBox(
      color: VetColors.rose,
      child: SafeArea(left: false, right: false, bottom: false, child: child),
    ),
  );
}
