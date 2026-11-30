import 'package:flutter/material.dart';
import 'package:flutter_inset_shadow/flutter_inset_shadow.dart' as inset;

import '../../theme/vet_colors.dart';
import '../pets/pets_theme.dart';

class GabrielaBottomNav extends StatelessWidget {
  const GabrielaBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _icons = [
    'frame-53.png',
    'frame-52.png',
    'frame-50.png',
    'frame-49-2.png',
  ];
  static const _selectedIcons = [
    'frame-51-2.png',
    'frame-52-5.png',
    'frame-52-3.png',
    'frame-49.png',
  ];
  static const _labels = ['Perfil', 'Chat', 'Agenda', 'Configurações'];

  @override
  Widget build(BuildContext context) {
    final s = PetsTheme.scaleOf(context);
    final media = MediaQuery.of(context);
    final bottomGap =
        media.viewInsets.bottom == 0 && media.size.height >= 844 * s
        ? (50 * s - media.viewPadding.bottom).clamp(10 * s, 50 * s).toDouble()
        : 10 * s;
    return SafeArea(
      top: false,
      child: Container(
        key: const ValueKey('gabriela-bottom-nav-surface'),
        margin: EdgeInsets.fromLTRB(12 * s, 6 * s, 12 * s, bottomGap),
        padding: EdgeInsets.symmetric(vertical: 10 * s, horizontal: 4 * s),
        decoration: inset.BoxDecoration(
          color: VetColors.rose.withValues(alpha: .5),
          borderRadius: BorderRadius.circular(25 * s),
          boxShadow: const [
            inset.BoxShadow(
              inset: true,
              color: VetColors.shadowDark,
              offset: Offset(2, 2),
              blurRadius: 2,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (var i = 0; i < _icons.length; i++)
              Semantics(
                button: true,
                selected: i == selectedIndex,
                label: _labels[i],
                child: InkResponse(
                  onTap: () => onSelected(i),
                  radius: 32 * s,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 5 * s),
                    child: Image.asset(
                      'assets/imagens/figma/${i == selectedIndex ? _selectedIcons[i] : _icons[i]}',
                      width: 50 * s,
                      height: 50 * s,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
