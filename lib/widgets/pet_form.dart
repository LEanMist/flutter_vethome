import 'dart:async';
import 'package:flutter/material.dart';
import '../core/utils/form_fields.dart';
import '../core/utils/pet_photo.dart';
import '../data/vet_repository.dart';
import '../models/pet_model.dart';
import '../theme.dart';
import '../theme/vet_colors.dart';
import '../widgets.dart';
import 'auth/registration_actions_footer.dart';
import '../widgets/figma_action_target.dart';
import 'pets/pet_avatar.dart';
import 'pet_photo_button.dart';

class PetFormValue {
  const PetFormValue(
    this.name,
    this.species,
    this.sex,
    this.weight,
    this.birth,
    this.breed,
    this.photo,
    this.neutered,
  );
  final String name, species, sex, breed;
  final double weight;
  final DateTime birth;
  final String? photo;
  final bool? neutered;
}

/// The same compact form for registration and editing, including modal editing.
class PetForm extends StatefulWidget {
  const PetForm({
    super.key,
    required this.title,
    required this.onSaved,
    this.pet,
    this.onSkip,
    this.onDelete,
    this.onCancel,
    this.modal = false,
  });
  final String title;
  final PetModel? pet;
  final FutureOr<void> Function(PetFormValue) onSaved;
  final FutureOr<void> Function()? onSkip, onDelete;
  final VoidCallback? onCancel;
  final bool modal;
  @override
  State<PetForm> createState() => _PetFormState();
}

class _PetFormState extends State<PetForm> {
  final key = GlobalKey<FormState>();
  final _nameFocusNode = FocusNode(debugLabel: 'Nome do pet');
  final _speciesFocusNode = FocusNode(debugLabel: 'Espécie');
  final _sexFocusNode = FocusNode(debugLabel: 'Sexo');
  final _weightFocusNode = FocusNode(debugLabel: 'Peso');
  final _birthFocusNode = FocusNode(debugLabel: 'Data de nascimento');
  final _breedFocusNode = FocusNode(debugLabel: 'Raça');
  late final name = TextEditingController(text: widget.pet?.name ?? '');
  late final species = TextEditingController(text: widget.pet?.species ?? '');
  late final sex = TextEditingController(text: widget.pet?.sex ?? '');
  late final _figmaSex = TextEditingController(text: _shortSexLabel(sex.text));
  late final weight = TextEditingController(
    text: _weightInputValue(widget.pet?.weightKg),
  );
  late final birth = TextEditingController(
    text: widget.pet?.birthDate == null
        ? ''
        : '${widget.pet!.birthDate!.day.toString().padLeft(2, '0')}/${widget.pet!.birthDate!.month.toString().padLeft(2, '0')}/${widget.pet!.birthDate!.year}',
  );
  late final breed = TextEditingController(text: widget.pet?.breed ?? '');
  late final neutered = TextEditingController(
    text: widget.pet?.neutered == null
        ? ''
        : widget.pet!.neutered!
        ? 'Castrado'
        : 'Não castrado',
  );
  late String? photo = widget.pet?.photoBase64;
  bool busy = false;
  bool validationFailed = false;
  double? _previousModalHeight;
  String _previousSpecies = '';

  @override
  void initState() {
    super.initState();
    _previousSpecies = species.text;
  }

  String _weightInputValue(double? value) {
    if (value == null) return '';
    return value == value.truncateToDouble()
        ? value.toInt().toString()
        : value.toString();
  }

  String _sexLabel(String value) => switch (value) {
    'M' => 'Macho',
    'F' => 'Fêmea',
    _ => value,
  };

  String _shortSexLabel(String value) => switch (value) {
    'Macho' => 'M',
    'Fêmea' => 'F',
    _ => value,
  };

  @override
  void dispose() {
    for (final c in [
      name,
      species,
      sex,
      _figmaSex,
      weight,
      birth,
      breed,
      neutered,
    ]) {
      c.dispose();
    }
    for (final focusNode in [
      _nameFocusNode,
      _speciesFocusNode,
      _sexFocusNode,
      _weightFocusNode,
      _birthFocusNode,
      _breedFocusNode,
    ]) {
      focusNode.dispose();
    }
    super.dispose();
  }

  Future<void> choosePhoto() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final value = await PetPhoto.choose(context);
      if (mounted && value != null) setState(() => photo = value);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is FormatException
                  ? e.message
                  : 'Não foi possível abrir a imagem.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String? requiredValue(String? v) =>
      v == null || v.trim().isEmpty ? 'Obrigatório' : null;

  String? _validatePetName(String? value) {
    final error = requiredValue(value);
    if (error != null) return error;
    return VetRepository.petNameExists(value!, except: widget.pet?.name)
        ? 'Já existe um pet com esse nome'
        : null;
  }

  String? _validateWeight(String? value) =>
      parsePetWeight(value ?? '') == null ? 'Peso inválido (kg)' : null;

  String? _validateBirth(String? value) =>
      parseBirthDate(value ?? '') == null ? 'Data inválida' : null;

  bool get _isFigmaEditModal {
    if (widget.pet == null || !widget.modal) return false;
    return MediaQuery.sizeOf(context).width >= 334 &&
        MediaQuery.textScalerOf(context).scale(14) <= 15.4;
  }

  FocusNode? _firstInvalidFocusNode() {
    final editing = widget.pet != null;
    final registration = widget.onSkip != null && !editing;
    final figmaEditModal = _isFigmaEditModal;
    final candidates = [
      if (registration) _speciesFocusNode,
      _nameFocusNode,
      if (!registration && !figmaEditModal) _speciesFocusNode,
      _sexFocusNode,
      _weightFocusNode,
      _birthFocusNode,
      _breedFocusNode,
      if (figmaEditModal) _speciesFocusNode,
    ];

    for (final focusNode in candidates) {
      final String? error;
      if (identical(focusNode, _nameFocusNode)) {
        error = _validatePetName(name.text);
      } else if (identical(focusNode, _speciesFocusNode)) {
        error = requiredValue(species.text);
      } else if (identical(focusNode, _sexFocusNode)) {
        error = requiredValue(sex.text);
      } else if (identical(focusNode, _weightFocusNode)) {
        error = _validateWeight(weight.text);
      } else if (identical(focusNode, _birthFocusNode)) {
        error = _validateBirth(birth.text);
      } else if (identical(focusNode, _breedFocusNode)) {
        error = requiredValue(breed.text);
      } else {
        error = null;
      }
      if (error != null) return focusNode;
    }
    return null;
  }

  void _focusFirstInvalidField() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _firstInvalidFocusNode()?.requestFocus();
    });
  }

  Widget field(
    String label,
    IconData icon,
    TextEditingController c, {
    FocusNode? focusNode,
    List<String>? choices,
    String Function(String)? choiceDisplayLabel,
    String? Function(String)? semanticsValue,
    String? suffixText,
    List<String> suggestions = const [],
    String? Function(String?)? validator,
    ValueChanged<String>? onChanged,
    bool figmaStyle = false,
    bool figmaRegistrationStyle = false,
    bool registration = false,
    double figmaLabelBottomPadding = 1,
    double figmaLabelHorizontalPadding = 5,
    double? figmaContentPaddingLeft,
    double? figmaContentPaddingRight,
    double? figmaPrefixWidth,
    TextAlign figmaTextAlign = TextAlign.start,
  }) {
    final size = MediaQuery.sizeOf(context);
    final useFigmaStyle = figmaRegistrationStyle || figmaStyle;
    final registrationWeight = registration && identical(c, weight);
    final alignPairLabels =
        registration &&
        size.width >= 300 &&
        MediaQuery.textScalerOf(context).scale(14) <= 18.2 &&
        (registrationWeight || identical(c, sex));
    return VHField(
      label,
      icon,
      compact: true,
      textAlign: figmaTextAlign,
      figmaContentPaddingLeft: figmaContentPaddingLeft,
      figmaContentPaddingRight: figmaContentPaddingRight,
      figmaPrefixWidth: figmaPrefixWidth,
      figmaForm: useFigmaStyle,
      showChoiceIndicator: !figmaStyle,
      labelAbove: registration || useFigmaStyle || size.width >= 900,
      showErrorBelowSurface: figmaRegistrationStyle,
      circularPrefix: registration,
      fullHeightPrefix:
          figmaRegistrationStyle ||
          (figmaStyle && (identical(c, name) || identical(c, breed))),
      labelHorizontalPadding: useFigmaStyle || registration
          ? figmaStyle
                ? figmaLabelHorizontalPadding
                : 5
          : null,
      labelBottomPadding: figmaRegistrationStyle
          ? 0
          : figmaStyle
          ? figmaLabelBottomPadding
          : null,
      labelFitSingleLine: useFigmaStyle || alignPairLabels,
      fitSingleLine: figmaStyle && label == 'Raça',
      wrapText: registration && (identical(c, name) || identical(c, breed)),
      controller: c,
      focusNode: focusNode,
      value: label == 'Castração' ? 'Não informado' : null,
      inputFormatters: registrationWeight ? const [] : null,
      keyboardType: registrationWeight
          ? const TextInputType.numberWithOptions(decimal: true)
          : null,
      choices: choices,
      choiceDisplayLabel: choiceDisplayLabel,
      semanticsValue: semanticsValue,
      suffixText: suffixText,
      persistentSuffix: registrationWeight,
      suggestions: suggestions,
      onChanged: onChanged,
      validator: validator ?? requiredValue,
    );
  }

  Future<void> save() async {
    if (busy) return;
    if (widget.modal && widget.pet != null && species.text.trim().isEmpty) {
      setState(() {
        validationFailed = true;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        key.currentState?.validate();
        _firstInvalidFocusNode()?.requestFocus();
      });
      return;
    }
    if (!key.currentState!.validate()) {
      setState(() => validationFailed = true);
      _focusFirstInvalidField();
      return;
    }
    await _runAction(() async {
      try {
        await widget.onSaved(
          PetFormValue(
            name.text.trim(),
            species.text,
            sex.text,
            parsePetWeight(weight.text)!,
            parseBirthDate(birth.text)!,
            breed.text.trim(),
            photo,
            neutered.text.isEmpty ? null : neutered.text == 'Castrado',
          ),
        );
      } on FormatException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    });
  }

  Future<void> _runAction(FutureOr<void> Function()? action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action?.call();
    } on PersistenceClearingException {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Os dados locais estão sendo limpos. Nenhuma alteração foi feita.',
            ),
          ),
        );
    } on PersistenceBlockedException {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'O armazenamento local está protegido. Nenhuma alteração foi feita.',
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final small = MediaQuery.sizeOf(context).height < 720;
      final editing = widget.pet != null;
      final petRegistration = widget.onSkip != null && !editing;
      final shortWideRegistration =
          petRegistration &&
          constraints.maxWidth >= 560 &&
          MediaQuery.sizeOf(context).height <= 420;
      final desktop =
          !widget.modal &&
          (constraints.maxWidth >= 700 || shortWideRegistration);
      final registration = petRegistration && !desktop;
      final figmaRegistration =
          registration &&
          !small &&
          constraints.maxWidth >= 322 &&
          constraints.maxWidth < 600 &&
          MediaQuery.textScalerOf(context).scale(14) <= 15.4;
      final figmaEditModal = _isFigmaEditModal;
      if (editing && widget.modal) {
        final previousHeight = _previousModalHeight;
        _previousModalHeight = constraints.maxHeight;
        if (previousHeight != null && constraints.maxHeight < previousHeight) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final focused = FocusScope.of(context).focusedChild?.context;
            if (focused != null && focused.mounted) {
              Scrollable.ensureVisible(
                focused,
                alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
              );
            }
          });
        }
      }
      final textScale = MediaQuery.textScalerOf(context).scale(18) / 18;
      final pinRegistrationActions =
          petRegistration &&
          constraints.maxHeight >= 190 &&
          constraints.maxHeight <
              (desktop ? 520 : 730) +
                  (validationFailed ? 150 : 0) +
                  (textScale - 1).clamp(0, 3) * 140;
      final saveButton = ElevatedButton(
        onPressed: busy ? null : save,
        style: figmaEditModal
            ? ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF68442E),
                foregroundColor: Colors.white,
                minimumSize: Size.zero,
                padding: EdgeInsets.zero,
                elevation: 3,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontFamily: 'Comfortaa',
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              )
            : petRegistration
            ? VH.continueButtonStyle
            : ElevatedButton.styleFrom(
                backgroundColor: editing ? VH.primary : VetColors.rose,
                foregroundColor: editing
                    ? Colors.white
                    : VetColors.calendarTextOnRose,
                minimumSize: const Size.fromHeight(48),
              ),
        child: Text(
          petRegistration
              ? 'Continuar'
              : editing
              ? widget.modal
                    ? 'Salvar'
                    : 'Salvar alterações'
              : 'Cadastrar',
        ),
      );
      final registrationActions = petRegistration
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 181 + (textScale - 1).clamp(0, 3).toDouble() * 80,
                  height: constraints.maxHeight < 320 || shortWideRegistration
                      ? 54
                      : 65,
                  child: saveButton,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: busy ? null : () => _runAction(widget.onSkip),
                  child: const Text('Pular'),
                ),
              ],
            )
          : null;
      final standardContent = Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          figmaRegistration
              ? 36
              : registration
              ? 5
              : 7,
          16,
          registration || pinRegistrationActions ? 0 : 7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.title,
              textAlign: TextAlign.center,
              maxLines: figmaRegistration ? 1 : null,
              softWrap: !figmaRegistration,
              style: TextStyle(
                fontFamily: 'Comfortaa',
                fontWeight: FontWeight.bold,
                fontSize: small
                    ? 22
                    : registration
                    ? 30
                    : 26,
                color: VetColors.brown,
              ),
            ),
            SizedBox(height: figmaRegistration ? 36 : 6),
            if (!petRegistration) ...[
              Center(
                child: SizedBox(
                  width: small ? 80 : 96,
                  height: small ? 72 : 90,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Align(
                        alignment: Alignment.center,
                        child: PetAvatar(
                          image: widget.pet?.imagePath ?? '',
                          species: species.text.isEmpty
                              ? 'Cachorro'
                              : species.text,
                          photoBase64: photo,
                          size: small ? 60 : 76,
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: PetPhotoButton(
                          onPressed: choosePhoto,
                          busy: busy,
                          visualOffset: const Offset(6, 6),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            SizedBox(
              key: figmaRegistration
                  ? const ValueKey('pet-registration-slot')
                  : null,
              child: Center(
                child: Transform.translate(
                  offset: figmaRegistration ? const Offset(-1, 0) : Offset.zero,
                  child: SizedBox(
                    width: registration ? 290 : double.infinity,
                    child: Container(
                      key: registration
                          ? const ValueKey('pet-registration-panel')
                          : null,
                      constraints: BoxConstraints(
                        minHeight: figmaRegistration && !validationFailed
                            ? 480
                            : 0,
                      ),
                      padding: registration && !small
                          ? const EdgeInsets.fromLTRB(12, 11, 13, 12)
                          : EdgeInsets.symmetric(
                              horizontal: registration ? 12 : 12,
                              vertical: 12,
                            ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(
                          alpha: registration ? .2 : .16,
                        ),
                        borderRadius: BorderRadius.circular(
                          registration ? 30 : 28,
                        ),
                        border: Border.all(
                          color: registration
                              ? VetColors.rose
                              : VetColors.rose.withValues(alpha: .7),
                          width: registration ? 3 : 2,
                        ),
                      ),
                      child: Form(
                        key: key,
                        autovalidateMode: petRegistration && validationFailed
                            ? AutovalidateMode.onUserInteraction
                            : AutovalidateMode.disabled,
                        child: desktop
                            ? LayoutBuilder(
                                builder: (context, fieldConstraints) {
                                  final width =
                                      (fieldConstraints.maxWidth - 12) / 2;
                                  return Wrap(
                                    key: const ValueKey(
                                      'pet-form-desktop-grid',
                                    ),
                                    spacing: 12,
                                    runSpacing: shortWideRegistration ? 6 : 10,
                                    children: [
                                      for (final item in _formFields(
                                        editing,
                                        registration: petRegistration,
                                      ))
                                        SizedBox(width: width, child: item),
                                    ],
                                  );
                                },
                              )
                            : Column(
                                key: const ValueKey('pet-form-mobile-grid'),
                                children: _mobileFields(
                                  editing,
                                  registration: registration,
                                  figmaRegistration: figmaRegistration,
                                  stackSexAndWeight:
                                      registration &&
                                      (constraints.maxWidth < 310 ||
                                          textScale > 1.3),
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (petRegistration && !pinRegistrationActions) ...[
              SizedBox(height: registration ? 44 : 12),
              Center(child: registrationActions),
            ],
            if (!petRegistration) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  if (widget.onCancel != null) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: busy ? null : widget.onCancel,
                        child: const Text('Cancelar'),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(child: saveButton),
                ],
              ),
            ],
            if (!petRegistration && widget.onSkip != null)
              TextButton(
                onPressed: busy ? null : () => _runAction(widget.onSkip),
                child: const Text('Pular'),
              ),
            if (widget.onDelete != null)
              TextButton.icon(
                onPressed: busy ? null : () => _runAction(widget.onDelete),
                icon: const Icon(Icons.delete_outline),
                label: Text(widget.modal ? 'Excluir' : 'Excluir pet'),
              ),
          ],
        ),
      );
      final content = figmaEditModal
          ? _buildFigmaEditModal(
              fields: _formFields(editing, figmaEdit: true),
              saveButton: saveButton,
            )
          : standardContent;
      return PopScope(
        canPop: !busy,
        child: pinRegistrationActions
            ? Column(
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(
                        bottom: RegistrationActionsFooter.contentSpacing,
                      ),
                      child: content,
                    ),
                  ),
                  RegistrationActionsFooter(
                    child: Center(child: registrationActions),
                  ),
                ],
              )
            : petRegistration && !figmaRegistration
            ? Align(
                alignment: Alignment.topCenter,
                child: SingleChildScrollView(child: content),
              )
            : widget.modal ||
                  small ||
                  constraints.maxHeight < 560 ||
                  validationFailed ||
                  MediaQuery.viewInsetsOf(context).bottom > 0
            ? SingleChildScrollView(
                key: widget.modal
                    ? const ValueKey('edit-pet-form-scroll')
                    : null,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.manual,
                child: content,
              )
            : Align(alignment: Alignment.topCenter, child: content),
      );
    },
  );

  Widget _buildFigmaEditModal({
    required List<Widget> fields,
    required Widget saveButton,
  }) {
    final cancelButton = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            offset: Offset(2, 2),
            blurRadius: 5,
          ),
        ],
      ),
      child: SizedBox(
        width: 98,
        height: 34,
        child: OutlinedButton(
          onPressed: busy ? null : widget.onCancel,
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF68442E),
            backgroundColor: const Color(0xFFFFF4F3),
            minimumSize: Size.zero,
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: const StadiumBorder(),
            side: const BorderSide(color: Colors.white),
            textStyle: const TextStyle(
              fontFamily: 'Comfortaa',
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
          child: const Text('Cancelar'),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(25, 31, 26, 0),
      child: Form(
        key: key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              container: true,
              header: true,
              label: widget.title,
              child: const SizedBox.shrink(),
            ),
            fields[0],
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 122, child: fields[2]),
                const SizedBox(width: 13),
                Expanded(flex: 124, child: fields[3]),
              ],
            ),
            const SizedBox(height: 17),
            fields[5],
            const SizedBox(height: 16),
            fields[6],
            const SizedBox(height: 22),
            SizedBox(
              height: 70,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 2,
                    right: 0,
                    top: 0,
                    height: 48,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        FigmaActionTarget(
                          key: const ValueKey('pet-edit-cancel-target'),
                          width: 98,
                          label: 'Cancelar',
                          onPressed: busy ? null : widget.onCancel,
                          child: cancelButton,
                        ),
                        FigmaActionTarget(
                          key: const ValueKey('pet-edit-save-target'),
                          width: 90,
                          label: 'Salvar',
                          onPressed: busy ? null : save,
                          child: SizedBox(
                            width: 90,
                            height: 34,
                            child: saveButton,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  PetAvatar(
                    image: widget.pet?.imagePath ?? '',
                    species: species.text.isEmpty ? 'Cachorro' : species.text,
                    photoBase64: photo,
                    size: 60,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Foto do pet',
                      style: TextStyle(color: Color(0xFF68442E)),
                    ),
                  ),
                  PetPhotoButton(onPressed: choosePhoto, busy: busy),
                ],
              ),
              const SizedBox(height: 8),
              fields[1],
              const SizedBox(height: 8),
              fields[4],
              if (widget.onDelete != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: busy ? null : () => _runAction(widget.onDelete),
                    icon: const Icon(Icons.delete_outline),
                    label: Text(widget.modal ? 'Excluir' : 'Excluir pet'),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _formFields(
    bool editing, {
    bool registration = false,
    bool figmaRegistration = false,
    bool figmaEdit = false,
  }) {
    final registrationNameLabel = switch (species.text) {
      'Cachorro' => 'Nome do Cachorro(a)',
      'Gato' => 'Nome do Gato(a)',
      _ => 'Nome do Pet',
    };
    final nameField = field(
      figmaEdit
          ? registrationNameLabel
          : editing
          ? 'Nome do pet'
          : registration
          ? registrationNameLabel
          : 'Nome do Pet',
      registration ? Icons.badge_outlined : Icons.person_outline,
      name,
      focusNode: _nameFocusNode,
      figmaStyle: figmaEdit,
      figmaRegistrationStyle: figmaRegistration,
      registration: registration,
      figmaContentPaddingRight: figmaRegistration
          ? 38
          : (figmaEdit ? 30 : null),
      figmaTextAlign: figmaEdit || figmaRegistration
          ? TextAlign.center
          : TextAlign.start,
      figmaLabelBottomPadding: 0,
      validator: _validatePetName,
    );
    final speciesField = field(
      editing ? 'Espécie' : 'Tipo de Animal',
      Icons.pets_outlined,
      species,
      focusNode: _speciesFocusNode,
      figmaRegistrationStyle: figmaRegistration,
      registration: registration,
      choices: const ['Cachorro', 'Gato'],
      figmaTextAlign: figmaRegistration ? TextAlign.center : TextAlign.start,
      onChanged: (value) {
        if (value == _previousSpecies) return;
        _previousSpecies = value;
        setState(breed.clear);
      },
    );
    final figmaSexField = figmaEdit || figmaRegistration;
    final sexField = field(
      editing && !figmaEdit ? 'Sexo' : 'Gênero/Sexo',
      registration ? Icons.wc_outlined : Icons.wc,
      figmaSexField ? _figmaSex : sex,
      focusNode: _sexFocusNode,
      choices: figmaSexField ? const ['M', 'F'] : const ['Macho', 'Fêmea'],
      choiceDisplayLabel: figmaSexField ? _sexLabel : null,
      semanticsValue: figmaSexField ? _sexLabel : null,
      onChanged: (value) {
        if (figmaSexField) {
          sex.text = _sexLabel(value);
        } else {
          _figmaSex.text = _shortSexLabel(value);
        }
      },
      figmaStyle: figmaEdit,
      figmaRegistrationStyle: figmaRegistration,
      registration: registration,
      figmaContentPaddingLeft: figmaEdit ? 18 : null,
      figmaLabelBottomPadding: 0,
    );
    final weightField = field(
      editing && !figmaEdit ? 'Peso (kg)' : 'Peso',
      registration ? Icons.monitor_weight_outlined : Icons.scale_outlined,
      weight,
      focusNode: _weightFocusNode,
      figmaStyle: figmaEdit,
      figmaRegistrationStyle: figmaRegistration,
      registration: registration,
      figmaLabelHorizontalPadding: 7,
      figmaContentPaddingLeft: figmaRegistration ? 2 : (figmaEdit ? 15 : null),
      figmaContentPaddingRight: figmaRegistration ? 0 : null,
      figmaLabelBottomPadding: 0,
      suffixText: figmaEdit || registration ? 'kg' : null,
      validator: _validateWeight,
    );
    final neuteredField = field(
      'Castração',
      Icons.health_and_safety_outlined,
      neutered,
      choices: const ['Castrado', 'Não castrado'],
      validator: (_) => null,
    );
    final birthField = field(
      editing && !figmaEdit ? 'Nascimento (DD/MM/AAAA)' : 'Data de Nascimento',
      Icons.cake_outlined,
      birth,
      focusNode: _birthFocusNode,
      figmaStyle: figmaEdit,
      figmaRegistrationStyle: figmaRegistration,
      registration: registration,
      figmaContentPaddingRight: figmaEdit ? 30 : null,
      figmaPrefixWidth: figmaRegistration ? 96 : null,
      figmaTextAlign: figmaEdit ? TextAlign.center : TextAlign.start,
      validator: _validateBirth,
    );
    final breedField = field(
      'Raça',
      registration ? Icons.category_outlined : Icons.pets,
      breed,
      focusNode: _breedFocusNode,
      suggestions: breedsFor(species.text),
      figmaStyle: figmaEdit,
      figmaRegistrationStyle: figmaRegistration,
      registration: registration,
      figmaContentPaddingLeft: figmaEdit ? 18 : null,
      figmaPrefixWidth: figmaRegistration ? 72 : null,
    );
    return [
      if (registration) speciesField,
      nameField,
      if (!registration) speciesField,
      sexField,
      weightField,
      if (!registration) neuteredField,
      birthField,
      breedField,
    ];
  }

  List<Widget> _mobileFields(
    bool editing, {
    required bool registration,
    required bool figmaRegistration,
    required bool stackSexAndWeight,
  }) {
    final fields = _formFields(
      editing,
      registration: registration,
      figmaRegistration: figmaRegistration,
    );
    final children = <Widget>[];
    for (var i = 0; i < fields.length; i++) {
      if (i == 2 && !stackSexAndWeight) {
        children.add(
          Row(
            key: const ValueKey('pet-sex-weight'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: figmaRegistration ? 122 : 1, child: fields[2]),
              SizedBox(width: figmaRegistration ? 13 : 10),
              Expanded(flex: figmaRegistration ? 124 : 1, child: fields[3]),
            ],
          ),
        );
        i = 3;
      } else {
        children.add(fields[i]);
      }
      if (i < fields.length - 1) {
        children.add(SizedBox(height: figmaRegistration ? 16.8 : 8));
      }
    }
    return children;
  }
}
