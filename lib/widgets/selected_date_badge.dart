import 'package:flutter/material.dart';

import '../theme.dart';
import '../theme/vet_colors.dart';

class SelectedDateBadge extends StatelessWidget {
  const SelectedDateBadge({
    super.key,
    required this.label,
    required this.scale,
  });
  final String label;
  final double scale;

  @override
  Widget build(BuildContext context) => Container(
    width: 268 * scale,
    constraints: BoxConstraints(minHeight: 51 * scale),
    alignment: Alignment.center,
    padding: EdgeInsets.symmetric(horizontal: 5 * scale),
    decoration: BoxDecoration(
      border: Border.all(color: VetColors.rose, width: 5 * scale),
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(20 * scale),
        bottom: Radius.circular(32 * scale),
      ),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [VetColors.roseOverlay50, VetColors.pink],
      ),
    ),
    child: Text(
      label,
      key: const ValueKey('agenda-selected-date-label'),
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: VH.headingFontFamily,
        fontWeight: FontWeight.bold,
        fontSize: 22 * scale,
        color: VetColors.brown,
      ),
    ),
  );
}
