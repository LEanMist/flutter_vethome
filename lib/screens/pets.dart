import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_inset_shadow/flutter_inset_shadow.dart' as inset_shadow;

import '../data/vet_repository.dart';
import '../models/pet_model.dart';
import '../models/service_catalog.dart';
import '../pages/pets_page.dart';
import '../theme.dart';
import '../theme/vet_colors.dart';
import '../widgets/pet_summary.dart';
import '../widgets/pets/pet_avatar.dart';
import '../widgets/vet_choice_pill.dart';
import '../widgets/pets/pet_card_widget.dart';
import '../widgets/pets/pets_theme.dart';
import '../widgets.dart';
import '../widgets/vet/vet_page_scaffold.dart';

Future<void> openPetChoiceDialog(BuildContext context) async {
  if (VetRepository.pets.isEmpty) {
    await Navigator.pushNamed(context, '/pets');
    return;
  }

  final result = await showDialog<Object?>(
    context: context,
    builder: (dialogContext) => EscolhaPetScreen(
      compact: true,
      onPetSelected: (id) => Navigator.pop(dialogContext, id),
    ),
  );
  if (!context.mounted || result == null) return;
  if (result is! String) return;

  VetRepository.selectedPetId = result;
  Navigator.pushNamed(context, '/servicos');
}

class EscolhaPetScreen extends StatefulWidget {
  const EscolhaPetScreen({super.key, this.compact = false, this.onPetSelected});

  final bool compact;
  final ValueChanged<String>? onPetSelected;

  @override
  State<EscolhaPetScreen> createState() => _EscolhaPetScreenState();
}

class _EscolhaPetScreenState extends State<EscolhaPetScreen> {
  final ScrollController _petsController = ScrollController();

  @override
  void dispose() {
    _petsController.dispose();
    super.dispose();
  }

  void _scrollPets(double delta) {
    if (!_petsController.hasClients) return;
    final position = _petsController.position;
    _petsController.animateTo(
      (position.pixels + delta).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
    );
  }

  bool _canScrollPets({required bool up}) {
    if (VetRepository.pets.length <= 4) return false;
    if (!_petsController.hasClients ||
        !_petsController.position.hasContentDimensions) {
      return !up;
    }
    final position = _petsController.position;
    return up ? position.extentBefore > 0.5 : position.extentAfter > 0.5;
  }

  @override
  Widget build(BuildContext context) {
    if (VetRepository.pets.isEmpty) return const PetsPage();

    if (widget.compact) {
      final size = MediaQuery.sizeOf(context);
      final scale = math.min(
        1.0,
        math.min(size.width / 390, size.height / 408),
      );
      return Dialog(
        key: const ValueKey('pet-choice-dialog'),
        insetPadding: EdgeInsets.zero,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        child: SizedBox(
          width: 390 * scale,
          height: 408 * scale,
          child: _mobilePanel(context, scale),
        ),
      );
    }

    final desktop = MediaQuery.sizeOf(context).width >= 900;
    if (desktop) {
      return VHPage(
        tab: '/escolhaPet',
        children: [
          const VHHeader('Escolha seu Pet'),
          Padding(
            padding: const EdgeInsets.all(22),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = (constraints.maxWidth - 22) / 2;
                return Wrap(
                  key: const ValueKey('pet-choice-desktop-grid'),
                  spacing: 22,
                  runSpacing: 18,
                  children: [
                    for (final pet in VetRepository.pets)
                      SizedBox(
                        width: width,
                        child: PetCardWidget(
                          pet: pet,
                          nameColor: VetColors.brownOnRose,
                          onTap: () => _selectPet(context, pet.id),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      );
    }

    return VHPage(
      tab: '/escolhaPet',
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final scale = (constraints.maxWidth / 390).clamp(0.8, 1.0);
            return Center(child: _mobilePanel(context, scale));
          },
        ),
      ],
    );
  }

  void _selectPet(BuildContext context, String petId) {
    final onPetSelected = widget.onPetSelected;
    if (onPetSelected != null) {
      onPetSelected(petId);
      return;
    }
    VetRepository.selectedPetId = petId;
    Navigator.pushNamed(context, '/servicos');
  }

  Widget _mobilePanel(BuildContext context, double scale) => SizedBox(
    key: const ValueKey('pet-choice-panel'),
    width: 390 * scale,
    height: 408 * scale,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(25 * scale),
      child: ColoredBox(
        color: VetColors.petChoicePanel,
        child: Stack(
          children: [
            Positioned(
              top: 37 * scale,
              left: 37 * scale,
              width: 316 * scale,
              child: Text(
                'Escolha seu Pet',
                textAlign: TextAlign.center,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: PetsTheme.fontComfortaa,
                  fontSize: 35 * scale,
                  fontWeight: FontWeight.w700,
                  color: VetColors.brownSecondary,
                ),
              ),
            ),
            Positioned(
              top: 110 * scale,
              left: 28 * scale,
              width: 275 * scale,
              height: 262 * scale,
              child: ListView.separated(
                key: const ValueKey('pet-choice-mobile-list'),
                controller: _petsController,
                padding: EdgeInsets.zero,
                itemCount: VetRepository.pets.length,
                separatorBuilder: (_, _) => SizedBox(height: 18 * scale),
                itemBuilder: (context, index) {
                  final pet = VetRepository.pets[index];
                  return SizedBox(
                    width: 275 * scale,
                    height: 52 * scale,
                    child: PetCardWidget(
                      key: ValueKey('pet-choice-${pet.id}'),
                      pet: pet,
                      figmaList: true,
                      onTap: () => _selectPet(context, pet.id),
                    ),
                  );
                },
              ),
            ),
            Positioned(
              left: 330 * scale,
              top: 130 * scale,
              width: 48 * scale,
              height: 48 * scale,
              child: AnimatedBuilder(
                animation: _petsController,
                builder: (context, _) => IconButton(
                  tooltip: 'Rolar pets para cima',
                  onPressed: _canScrollPets(up: true)
                      ? () => _scrollPets(-70 * scale)
                      : null,
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints.tightFor(
                    width: 48 * scale,
                    height: 48 * scale,
                  ),
                  color: VetColors.brown,
                  disabledColor: VetColors.brown,
                  iconSize: 30 * scale,
                  icon: const Icon(Icons.keyboard_arrow_up),
                ),
              ),
            ),
            Positioned(
              left: 330 * scale,
              top: 300 * scale,
              width: 48 * scale,
              height: 48 * scale,
              child: AnimatedBuilder(
                animation: _petsController,
                builder: (context, _) => IconButton(
                  tooltip: 'Rolar pets para baixo',
                  onPressed: _canScrollPets(up: false)
                      ? () => _scrollPets(70 * scale)
                      : null,
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints.tightFor(
                    width: 48 * scale,
                    height: 48 * scale,
                  ),
                  color: VetColors.brown,
                  disabledColor: VetColors.brown,
                  iconSize: 30 * scale,
                  icon: const Icon(Icons.keyboard_arrow_down),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class ServicosScreen extends StatefulWidget {
  const ServicosScreen({super.key});
  @override
  State<ServicosScreen> createState() => _ServicosScreenState();
}

class _ServicosScreenState extends State<ServicosScreen> {
  final Set<String> _expanded = <String>{};
  final Set<String> _selected = <String>{};
  String? _desktopExpandedCategory;
  final _optionControllers = <String, ScrollController>{
    'Exames': ScrollController(),
    'Vacinas': ScrollController(),
  };

  @override
  void dispose() {
    for (final controller in _optionControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  static const _selectedServiceMarker =
      'assets/imagens/figma/services-checkbox-selected.svg';
  static const _unselectedServiceMarker =
      'assets/imagens/figma/services-checkbox-unselected.svg';

  bool _isCategoryExpanded(String name) {
    if (MediaQuery.sizeOf(context).width < VH.desktopBreakpoint) {
      return _expanded.contains(name);
    }
    return _desktopExpandedCategory == name && _expanded.contains(name);
  }

  void _toggleCategory(String name) => setState(() {
    final desktop = MediaQuery.sizeOf(context).width >= VH.desktopBreakpoint;
    if (desktop) {
      if (_desktopExpandedCategory == name && _expanded.contains(name)) {
        _desktopExpandedCategory = null;
        _expanded.remove(name);
      } else {
        _desktopExpandedCategory = name;
        _expanded.add(name);
      }
    } else if (!_expanded.remove(name)) {
      _expanded.add(name);
      _desktopExpandedCategory = name;
    } else if (_desktopExpandedCategory == name) {
      _desktopExpandedCategory = _expanded.isEmpty ? null : _expanded.first;
    }
  });

  void _toggleService(String name) => setState(() {
    if (!_selected.remove(name)) _selected.add(name);
  });

  void _continueToPlan(String petId, List<String> selection) {
    Navigator.pushNamed(
      context,
      '/convenio',
      arguments: {'petId': petId, 'service': selection.join(' + ')},
    );
  }

  @override
  Widget build(BuildContext context) {
    final routeArguments = ModalRoute.of(context)?.settings.arguments;
    final routePetId = routeArguments is Map ? routeArguments['petId'] : null;
    final pet = routePetId is String
        ? VetRepository.petById(routePetId)
        : VetRepository.selectedPet;
    if (pet == null) return const PetsPage();
    final media = MediaQuery.of(context);
    final desktop = media.size.width >= VH.desktopBreakpoint;
    final availableHeight =
        media.size.height - media.padding.top - media.viewInsets.bottom;
    final shortViewport = availableHeight < 825 + media.padding.bottom;
    final petSpecies = PetSpecies.parse(pet.species);
    final categories = ServiceCatalog.categoriesFor(petSpecies);
    final orderedSelection = [
      for (final group in categories.values) ...group.where(_selected.contains),
    ];
    return VHPage(
      tab: '/servicos',
      showBottomNav: false,
      footer: shortViewport
          ? SafeArea(
              top: false,
              bottom: true,
              child: _continueButton(pet.id, orderedSelection, topPadding: 8),
            )
          : null,
      children: [
        desktop
            ? const VHHeader('Serviços')
            : _BookingChoiceHeader(title: 'Serviços', pet: pet),
        Padding(
          padding: EdgeInsets.fromLTRB(
            desktop ? 20 : 0,
            desktop ? 20 : 25,
            desktop ? 20 : 0,
            20,
          ),
          child: VetResponsiveLayout(
            breakpoint: VH.compactBreakpoint,
            mobile: LayoutBuilder(
              builder: (context, constraints) => Column(
                children: [
                  const SizedBox(height: 8),
                  Align(
                    alignment: constraints.maxWidth > 390
                        ? Alignment.topCenter
                        : Alignment.topLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ...categories.entries.map(_category),
                        if (!shortViewport)
                          _continueButton(
                            pet.id,
                            orderedSelection,
                            topPadding: 12,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            desktop: Row(
              key: const ValueKey('services-desktop-layout'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: PetSummary(pet: pet)),
                const SizedBox(width: 32),
                Expanded(
                  child: Column(
                    children: [
                      ...categories.entries.map(_category),
                      if (!shortViewport)
                        _continueButton(pet.id, orderedSelection),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _continueButton(
    String petId,
    List<String> selection, {
    double topPadding = 16,
  }) => Padding(
    padding: EdgeInsets.only(top: topPadding, bottom: 16),
    child: Center(
      child: SizedBox(
        width: 157,
        height: 57,
        child: ElevatedButton(
          key: const ValueKey('services-continue'),
          onPressed: selection.isEmpty
              ? null
              : () => _continueToPlan(petId, selection),
          style: VH.continueButtonStyle,
          child: const Text('Continuar'),
        ),
      ),
    ),
  );

  Widget _servicePill(
    String name, {
    required VoidCallback onTap,
    bool selected = false,
  }) {
    if (MediaQuery.sizeOf(context).width >= VH.desktopBreakpoint) {
      return _desktopServicePill(name, selected);
    }
    final visual = _ServiceCategoryVisual.forName(name);
    final radius = visual.radius;
    final isExpanded = _isCategoryExpanded(name);
    final largeText = MediaQuery.textScalerOf(context).scale(20) > 22;
    final label = Text(
      name,
      key: ValueKey('services-category-label-$name'),
      style: TextStyle(
        fontFamily: VH.bodyFontFamily,
        fontWeight: FontWeight.bold,
        fontSize: 20,
        color: MediaQuery.highContrastOf(context)
            ? VetColors.calendarTextOnRose
            : Colors.white,
        shadows: const [Shadow(color: VetColors.brownSecondary, blurRadius: 2)],
      ),
    );
    return SizedBox(
      key: ValueKey('services-category-row-$name'),
      width: visual.width,
      child: _BookingChoiceSurface(
        surfaceKey: ValueKey('services-pill-$name'),
        radius: radius,
        gradient: LinearGradient(
          begin: Alignment(-1, -visual.gradientTilt),
          end: Alignment(1, visual.gradientTilt),
          colors: const [VH.secondary, VH.background],
          stops: visual.gradientStops,
        ),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 59),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              10,
              visual.directChoice ? 25 : 22,
              10,
            ),
            child: Row(
              children: [
                SizedBox(
                  key: ValueKey('services-category-icon-$name'),
                  width: 30,
                  height: 30,
                  child: VetPictogram(name),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: largeText
                      ? label
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: label,
                        ),
                ),
                const SizedBox(width: 8),
                if (visual.directChoice)
                  SvgPicture.asset(
                    selected
                        ? _selectedServiceMarker
                        : _unselectedServiceMarker,
                    key: ValueKey('services-category-checkbox-$name'),
                    width: 16,
                    height: 16,
                  )
                else
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_down
                        : Icons.chevron_right,
                    key: ValueKey('services-category-arrow-$name'),
                    size: 22,
                    color: VH.foreground,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _desktopServicePill(String name, bool selected) => LayoutBuilder(
    builder: (context, constraints) {
      final textScaler = MediaQuery.textScalerOf(context);
      final scaledFontSize = textScaler.scale(20);
      const labelStyle = TextStyle(
        fontFamily: VH.bodyFontFamily,
        fontWeight: FontWeight.bold,
        fontSize: 20,
        color: Colors.white,
      );
      final labelWidth =
          constraints.maxWidth - 48 - 16 - 8 - 30 - 12 - (selected ? 24 : 0);
      final singleLinePainter = TextPainter(
        text: TextSpan(text: name, style: labelStyle),
        textDirection: Directionality.of(context),
        textScaler: textScaler,
        maxLines: 1,
      )..layout(maxWidth: labelWidth);
      final needsWrap =
          scaledFontSize > 20.5 && singleLinePainter.didExceedMaxLines;
      final int? maxLines = needsWrap ? null : 1;
      final displayName = needsWrap
          ? switch (name) {
              'Microchipagem' => 'Micro\nchip\nagem',
              'Atestados' => 'Ate\nstados',
              _ => name,
            }
          : name;
      final labelPainter = TextPainter(
        text: TextSpan(text: displayName, style: labelStyle),
        textDirection: Directionality.of(context),
        textScaler: textScaler,
        maxLines: maxLines,
      )..layout(maxWidth: labelWidth);
      final pillHeight = labelPainter.height + 24 > 59
          ? labelPainter.height + 24
          : 59.0;

      return Row(
        children: [
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: Ink(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment(-1.005, 0.876),
                    end: Alignment(1.005, -0.876),
                    colors: [VH.secondary, VH.background],
                  ),
                  borderRadius: BorderRadius.circular(100),
                  boxShadow: VH.controlShadow,
                ),
                child: InkWell(
                  onTap: () => _toggleCategory(name),
                  borderRadius: BorderRadius.circular(100),
                  overlayColor: WidgetStateProperty.resolveWith(
                    VH.interactionOverlay,
                  ),
                  child: SizedBox(
                    height: pillHeight,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 30,
                            height: 30,
                            child: VetPictogram(name),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              displayName,
                              key: ValueKey('services-category-label-$name'),
                              maxLines: maxLines,
                              overflow: maxLines == null
                                  ? null
                                  : TextOverflow.ellipsis,
                              style: labelStyle,
                            ),
                          ),
                          if (selected) ...[
                            const SizedBox(width: 8),
                            SvgPicture.asset(
                              _selectedServiceMarker,
                              key: ValueKey('services-category-checkbox-$name'),
                              width: 16,
                              height: 16,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 48,
            height: 48,
            child: ExcludeFocus(
              child: IconButton(
                key: ValueKey('services-category-arrow-$name'),
                tooltip: name,
                onPressed: () => _toggleCategory(name),
                icon: Transform.translate(
                  offset: const Offset(3, 0),
                  child: _isCategoryExpanded(name)
                      ? const Icon(
                          Icons.keyboard_arrow_down,
                          color: VH.foreground,
                        )
                      : const VetChevron(),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );

  Widget _category(MapEntry<String, List<String>> entry) {
    final mobile = MediaQuery.sizeOf(context).width < VH.desktopBreakpoint;
    final directChoice =
        mobile && (entry.key == 'Microchipagem' || entry.key == 'Atestados');
    final selectedServices = entry.value
        .where(_selected.contains)
        .toList(growable: false);
    final categoryAction = directChoice
        ? () => _toggleService(entry.value.single)
        : () => _toggleCategory(entry.key);
    return SizedBox(
      width: MediaQuery.sizeOf(context).width >= VH.desktopBreakpoint
          ? 306
          : 320,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.sizeOf(context).width < VH.compactBreakpoint
              ? switch (entry.key) {
                  'Exames' || 'Vacinas' => 18,
                  'Microchipagem' => 22,
                  _ => 20,
                }
              : MediaQuery.sizeOf(context).width >= VH.desktopBreakpoint
              ? 4
              : 14,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              key: ValueKey('services-category-semantics-${entry.key}'),
              button: !directChoice,
              label: entry.key,
              hint: selectedServices.isEmpty
                  ? null
                  : 'Selecionados: ${selectedServices.join(', ')}',
              checked: directChoice
                  ? _selected.contains(entry.value.single)
                  : null,
              expanded: directChoice ? null : _isCategoryExpanded(entry.key),
              onTap: categoryAction,
              child: ExcludeSemantics(
                child: _servicePill(
                  entry.key,
                  onTap: categoryAction,
                  selected: selectedServices.isNotEmpty,
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              alignment: Alignment.topLeft,
              child: directChoice || !_isCategoryExpanded(entry.key)
                  ? const SizedBox(width: 228)
                  : _serviceOptions(entry, mobile),
            ),
          ],
        ),
      ),
    );
  }

  Widget _serviceOptions(MapEntry<String, List<String>> entry, bool mobile) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < VH.compactBreakpoint;
    final baseRowHeight = compact
        ? 101 / 3
        : mobile
        ? 48.0
        : 44.0;
    final rowHeight = math.max(
      baseRowHeight,
      MediaQuery.textScalerOf(context).scale(15) * 1.25 + 8,
    );
    final controller = _optionControllers[entry.key];
    final options = Column(
      children: [
        for (final option in entry.value)
          Semantics(
            label: option,
            checked: _selected.contains(option),
            onTap: () => _toggleService(option),
            child: InkWell(
              excludeFromSemantics: true,
              onTap: () => _toggleService(option),
              overlayColor: WidgetStateProperty.resolveWith(
                VH.interactionOverlay,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: rowHeight),
                child: ExcludeSemantics(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(14, 4, mobile ? 32 : 14, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            option,
                            style: const TextStyle(
                              color: VH.foreground,
                              fontFamily: VH.bodyFontFamily,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SvgPicture.asset(
                          _selected.contains(option)
                              ? _selectedServiceMarker
                              : _unselectedServiceMarker,
                          key: ValueKey('services-checkbox-$option'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    return ClipRRect(
      borderRadius: const BorderRadius.only(bottomRight: Radius.circular(25)),
      child: Material(
        key: ValueKey('services-options-${entry.key}'),
        color: VH.secondary.withValues(alpha: .25),
        child: SizedBox(
          width: 228,
          child: entry.value.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(14),
                  child: Text('Opções cadastradas para cães e gatos.'),
                )
              : controller == null
              ? options
              : SizedBox(
                  height: rowHeight * math.min(3, entry.value.length),
                  child: RawScrollbar(
                    key: ValueKey('services-options-indicator-${entry.key}'),
                    controller: controller,
                    thumbVisibility: true,
                    thumbColor: VH.foreground,
                    thickness: 3,
                    radius: const Radius.circular(2),
                    minThumbLength: 28,
                    mainAxisMargin: 8,
                    crossAxisMargin: mobile ? 10 : 4,
                    child: ScrollConfiguration(
                      behavior: ScrollConfiguration.of(
                        context,
                      ).copyWith(scrollbars: false),
                      child: SingleChildScrollView(
                        key: PageStorageKey('services-scroll-${entry.key}'),
                        controller: controller,
                        primary: false,
                        child: options,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _ServiceCategoryVisual {
  const _ServiceCategoryVisual(
    this.width,
    this.gradientTilt,
    this.radius, {
    this.directChoice = false,
    this.gradientStops,
  });

  final double width;
  final double gradientTilt;
  final BorderRadius radius;
  final bool directChoice;
  final List<double>? gradientStops;

  static _ServiceCategoryVisual forName(String name) => switch (name) {
    'Exames' => const _ServiceCategoryVisual(
      263,
      1.07212,
      BorderRadius.only(
        topRight: Radius.circular(800),
        bottomRight: Radius.circular(400),
      ),
    ),
    'Vacinas' => const _ServiceCategoryVisual(
      263,
      .0756,
      BorderRadius.horizontal(right: Radius.circular(25)),
      gradientStops: [.0019273, .99814],
    ),
    'Microchipagem' => const _ServiceCategoryVisual(
      300,
      .0756,
      BorderRadius.horizontal(right: Radius.circular(25)),
      directChoice: true,
      gradientStops: [.0019273, .99814],
    ),
    'Atestados' => const _ServiceCategoryVisual(
      300,
      -.8813,
      BorderRadius.only(
        topRight: Radius.circular(400),
        bottomRight: Radius.circular(800),
      ),
      directChoice: true,
    ),
    _ => throw ArgumentError.value(name, 'name', 'Categoria desconhecida'),
  };
}

class _BookingChoiceHeader extends StatelessWidget {
  const _BookingChoiceHeader({required this.title, required this.pet});

  final String title;
  final PetModel pet;

  @override
  Widget build(BuildContext context) {
    final species = switch (PetSpecies.parse(pet.species)) {
      PetSpecies.dog => 'CÃO',
      PetSpecies.cat => 'GATO',
      null => switch (pet.species?.trim()) {
        null || '' => 'PET',
        final label => label.toUpperCase(),
      },
    };
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: VH.secondary,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(VH.radiusXLarge),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 37),
        child: Column(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 61),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: VH.onSecondary,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      fontFamily: VH.headingFontFamily,
                    ),
                  ),
                ),
              ),
            ),
            Semantics(
              label: 'Pet selecionado: ${pet.name}, espécie $species',
              excludeSemantics: true,
              child: Container(
                constraints: const BoxConstraints(minHeight: 59, maxWidth: 195),
                width: 173,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: inset_shadow.BoxDecoration(
                  border: Border.all(
                    color: VetColors.brown.withValues(alpha: .30),
                  ),
                  borderRadius: VH.headerInsetBorderRadius,
                  boxShadow: const [
                    inset_shadow.BoxShadow(
                      color: VH.shadowSubtle,
                      offset: Offset(2, 2),
                      blurRadius: 2,
                      inset: true,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        species,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontFamily: VH.bodyFontFamily,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    PetAvatar(
                      image: pet.imagePath,
                      photoBase64: pet.photoBase64,
                      species: pet.species,
                      size: 32,
                      listSilhouette: true,
                      silhouetteColor: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookingChoiceSurface extends StatelessWidget {
  const _BookingChoiceSurface({
    required this.surfaceKey,
    required this.radius,
    required this.gradient,
    required this.onTap,
    required this.child,
  });

  final Key surfaceKey;
  final BorderRadius radius;
  final Gradient gradient;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: Ink(
      key: surfaceKey,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: radius,
        boxShadow: VH.controlShadow,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        overlayColor: WidgetStateProperty.resolveWith(VH.interactionOverlay),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: VetColors.brown.withValues(alpha: .23)),
          ),
          child: child,
        ),
      ),
    ),
  );
}

typedef _PlanOption = ({
  String id,
  String label,
  double gap,
  double left,
  double width,
});

class ConvenioScreen extends StatelessWidget {
  const ConvenioScreen({super.key, this.service});

  static const _planTitleStyle = TextStyle(
    fontFamily: VH.bodyFontFamily,
    fontWeight: FontWeight.bold,
    fontSize: 25,
    color: Colors.white,
  );
  static const _options = <_PlanOption>[
    (id: 'PetLove', label: 'PetLove', gap: 116, left: 31, width: 254),
    (id: 'DogLife', label: 'Doglife', gap: 60, left: 32, width: 254),
    (id: 'WeVets', label: 'WeVets', gap: 60, left: 32, width: 254),
    (id: 'Particular', label: 'Particular', gap: 63, left: 29, width: 255),
  ];

  /// Service received from the completed selection flow or an explicit caller.
  final String? service;

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final values = args is Map ? args : const {};
    final pet = values['petId'] is String
        ? VetRepository.petById(values['petId'] as String)
        : VetRepository.selectedPet;
    if (pet == null) return const PetsPage();
    final routeService = service ?? values['service'];
    final selectedService = routeService is String ? routeService.trim() : '';
    final media = MediaQuery.of(context);
    final navigationHeight = media.padding.bottom;
    const headerHeight = 157.0;
    final referenceGaps = _options.fold(0.0, (total, plan) => total + plan.gap);
    final compactLargeTextPlans =
        media.size.height <= 640 && media.textScaler.scale(20) >= 36;
    final allowPlanTitleWrap = media.textScaler.scale(25) > 25.5;
    final planVerticalPadding = compactLargeTextPlans ? 5.0 : 10.0;
    final effectivePlanTitleStyle = Theme.of(
      context,
    ).textTheme.bodyMedium?.merge(_planTitleStyle);
    double planCardHeight(_PlanOption plan) {
      final labelLayout = TextPainter(
        text: TextSpan(text: plan.label, style: effectivePlanTitleStyle),
        textDirection: Directionality.of(context),
        textScaler: media.textScaler,
      );
      final labelWidth = plan.width - plan.left - 12;
      double measuredTextHeight;
      if (allowPlanTitleWrap) {
        labelLayout.layout(maxWidth: labelWidth);
        measuredTextHeight = labelLayout.height;
      } else {
        labelLayout.layout();
        final fitScale = math.min(1.0, labelWidth / labelLayout.width);
        measuredTextHeight = labelLayout.height * fitScale;
      }
      final height = math.max(
        59.0,
        measuredTextHeight + planVerticalPadding * 2,
      );
      labelLayout.dispose();
      return height;
    }

    final plansHeight = _options.fold(
      0.0,
      (total, plan) => total + planCardHeight(plan),
    );
    final availableGaps =
        media.size.height -
        media.padding.top -
        media.viewInsets.bottom -
        navigationHeight -
        headerHeight -
        plansHeight;
    final mobileSpacingScale = (availableGaps / referenceGaps)
        .clamp(0.0, 1.0)
        .toDouble();
    return VHPage(
      tab: '/convenio',
      showBottomNav: false,
      children: [
        VetResponsiveLayout(
          breakpoint: VH.compactBreakpoint,
          mobile: _BookingChoiceHeader(title: 'Convênio', pet: pet),
          desktop: const VHHeader('Convênio'),
        ),
        VetResponsiveLayout(
          breakpoint: VH.compactBreakpoint,
          mobile: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 390),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final plan in _options) ...[
                    SizedBox(height: plan.gap * mobileSpacingScale),
                    _figmaPlan(
                      context,
                      pet.id,
                      selectedService,
                      plan,
                      verticalPadding: planVerticalPadding,
                    ),
                  ],
                ],
              ),
            ),
          ),
          desktop: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              key: const ValueKey('plans-desktop-layout'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      PetSummary(pet: pet),
                      const SizedBox(height: 12),
                      Text(
                        selectedService.isEmpty
                            ? 'Nenhum serviço selecionado'
                            : 'Serviço: $selectedService',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 32),
                Expanded(
                  child: Column(
                    children: _plans(context, pet.id, selectedService),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Pílula do Figma colada à borda esquerda, gradiente rosa→fundo e
  /// setas duplas fora da pílula. Mesma rota/argumentos de [_plans].
  Widget _figmaPlan(
    BuildContext context,
    String petId,
    String service,
    _PlanOption plan, {
    required double verticalPadding,
  }) {
    void open() => _openPlan(context, petId, service, plan.id);
    final allowPlanTitleWrap =
        MediaQuery.textScalerOf(context).scale(25) > 25.5;
    final radius = switch (plan.id) {
      'PetLove' => const BorderRadius.only(
        topRight: Radius.circular(800),
        bottomRight: Radius.circular(400),
      ),
      'Particular' => const BorderRadius.only(
        topRight: Radius.circular(400),
        bottomRight: Radius.circular(800),
      ),
      _ => const BorderRadius.horizontal(right: Radius.circular(25)),
    };
    final (begin, end) = switch (plan.id) {
      'PetLove' => (const Alignment(-1, -.995), const Alignment(1, .995)),
      'Particular' => (const Alignment(-1, .995), const Alignment(1, -.995)),
      _ => (Alignment.centerLeft, Alignment.centerRight),
    };
    return Row(
      children: [
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints.tightFor(width: plan.width),
            child: _BookingChoiceSurface(
              surfaceKey: ValueKey('convenio-plan-pill-${plan.id}'),
              radius: radius,
              gradient: LinearGradient(
                begin: begin,
                end: end,
                colors: const [VH.secondary, VH.background],
              ),
              onTap: open,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 59),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    plan.left,
                    verticalPadding,
                    12,
                    verticalPadding,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: allowPlanTitleWrap
                        ? Text(plan.label, style: _planTitleStyle)
                        : FittedBox(
                            alignment: Alignment.centerLeft,
                            fit: BoxFit.scaleDown,
                            child: Text(plan.label, style: _planTitleStyle),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 9.5),
        SizedBox(
          width: 48,
          height: 59,
          child: ExcludeFocus(
            child: ExcludeSemantics(
              child: IconButton(
                tooltip: plan.label,
                padding: EdgeInsets.zero,
                onPressed: open,
                icon: const VetChevron(strokeWidth: 2.5),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _openPlan(
    BuildContext context,
    String petId,
    String service,
    String plan,
  ) {
    if (service.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text(
              'Selecione pelo menos um serviço antes de continuar.',
            ),
            action: SnackBarAction(
              label: 'Selecionar serviços',
              onPressed: () => Navigator.pushReplacementNamed(
                context,
                '/servicos',
                arguments: {'petId': petId},
              ),
            ),
          ),
        );
      return;
    }
    Navigator.pushNamed(
      context,
      '/nova-consulta',
      arguments: {'petId': petId, 'service': service, 'plan': plan},
    );
  }

  List<Widget> _plans(BuildContext context, String petId, String service) => [
    for (final plan in _options)
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: VetChoicePill(
          label: plan.id,
          icon: plan.id == 'WeVets'
              ? const Icon(Icons.local_hospital_outlined, color: Colors.white)
              : VetPictogram(plan.id),
          onTap: () => _openPlan(context, petId, service, plan.id),
        ),
      ),
  ];
}
