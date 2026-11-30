import 'package:flutter/material.dart';
import 'package:flutter_inset_shadow/flutter_inset_shadow.dart' as inset_shadow;

import '../core/utils/formatters.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/utils/pet_images.dart';
import '../core/utils/pet_photo.dart';
import '../core/utils/vet_nav.dart';
import '../data/vet_repository.dart';
import '../models/pet_model.dart';
import '../models/vet_models.dart';
import '../pages/editar_pet_page.dart';
import '../theme/vet_colors.dart';
import '../widgets/vet/vet_card.dart';
import '../widgets/vet/vet_page_scaffold.dart';
import '../widgets/pets/pet_avatar.dart';
import '../widgets/pet_photo_button.dart';
import '../widgets/demo_badge.dart';

class DetalhesPetPage extends StatefulWidget {
  const DetalhesPetPage({required this.pet, super.key});

  final PetModel pet;

  @override
  State<DetalhesPetPage> createState() => _DetalhesPetPageState();
}

class _PetInformationPage extends StatefulWidget {
  const _PetInformationPage({required this.pet, required this.onEdit});

  final PetModel pet;
  final Future<void> Function() onEdit;

  @override
  State<_PetInformationPage> createState() => _PetInformationPageState();
}

class _PetInformationPageState extends State<_PetInformationPage> {
  bool _deleting = false;

  Future<void> _delete(PetModel pet) async {
    if (_deleting) return;
    setState(() => _deleting = true);
    try {
      final deleted = await confirmAndDeletePet(context, pet);
      if (mounted && deleted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Future<void> _edit() async {
    await widget.onEdit();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final pet = VetRepository.petById(widget.pet.id) ?? widget.pet;
    final history = VetRepository.consultas(pet.id);
    Widget datum(String label, String value, IconData icon) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 3),
          Container(
            decoration: BoxDecoration(
              color: VetColors.rose.withValues(alpha: .22),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: VetColors.rose, width: 2),
                    color: VetColors.pink,
                  ),
                  child: Icon(icon, color: VetColors.brown, size: 20),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    value,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
            ),
          ),
        ],
      ),
    );
    final sex = switch (pet.sex?.trim().toLowerCase()) {
      'm' || 'macho' => 'Macho',
      'f' || 'fêmea' || 'femea' => 'Fêmea',
      null || '' => 'Não informado',
      _ => pet.sex!,
    };
    return PopScope(
      canPop: !_deleting,
      child: VetPageScaffold(
        title: 'Detalhes',
        pet: pet,
        footer: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 332),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: _petSecondaryAction,
                    onPressed: _deleting ? null : _edit,
                    child: const Text('Editar Pet'),
                  ),
                ),
                const SizedBox(width: 44),
                Expanded(
                  child: ElevatedButton(
                    style: _petSecondaryAction,
                    onPressed: _deleting ? null : () => _delete(pet),
                    child: const Text('Excluir Pet'),
                  ),
                ),
              ],
            ),
          ),
        ),
        footerReserveHeight: 64,
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 310),
              child: VetCard(
                flat: true,
                color: VetColors.roseOverlay25,
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: datum('Gênero/Sexo', sex, Icons.transgender),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: datum(
                            'Peso',
                            pet.weightKg == null
                                ? 'Não informado'
                                : fmtPeso(pet.weightKg!),
                            Icons.monitor_weight_outlined,
                          ),
                        ),
                      ],
                    ),
                    datum(
                      'Data de nascimento',
                      pet.birthDate == null
                          ? 'Não informada'
                          : fmtData(pet.birthDate!),
                      Icons.cake_outlined,
                    ),
                    datum(
                      'Raça',
                      pet.breed?.trim().isNotEmpty == true
                          ? pet.breed!
                          : 'Não informada',
                      Icons.pets,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const VetSectionTitle('Histórico de atendimentos'),
          if (history.any((item) => item.isDemonstration)) const DemoBadge(),
          if (history.isEmpty) const Text('Nenhum atendimento registrado.'),
          for (final item in history)
            VetCard(
              flat: true,
              color: VetColors.roseOverlay25,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fmtData(item.data),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(item.tipo),
                  if (item.isDemonstration)
                    Text(
                      '${item.veterinario} · Exemplo',
                      style: const TextStyle(fontSize: 12),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DetalhesPetPageState extends State<DetalhesPetPage> {
  late PetModel pet = widget.pet;
  Future<void> _photo() async {
    try {
      final value = await PetPhoto.choose(context);
      if (!mounted || value == null) return;
      final saved = await VetRepository.updatePetPhoto(pet.id, value);
      if (!mounted) return;
      setState(() => pet = VetRepository.petById(pet.id) ?? pet);
      if (!saved) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Foto atualizada nesta sessão. Não foi possível salvar localmente.',
            ),
          ),
        );
      }
    } on PersistenceBlockedException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Armazenamento local bloqueado. A foto não foi alterada.',
            ),
          ),
        );
      }
    } on PersistenceClearingException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Armazenamento local está sendo apagado. A foto não foi alterada.',
            ),
          ),
        );
      }
    } on FormatException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível abrir a imagem.')),
        );
      }
    }
  }

  Future<void> _edit() async {
    final result = await showDialog<PetModel>(
      context: context,
      builder: (_) => EditarPetPage(pet: pet, modal: true),
    );
    if (mounted && result != null) setState(() => pet = result);
  }

  @override
  Widget build(BuildContext context) {
    pet = VetRepository.petById(pet.id) ?? pet;
    final next = proximoAgendamento(VetRepository.realAppointments(pet.id));
    final hasPhoto =
        pet.photoBase64 != null || PetImages.hasImage(pet.imagePath);
    final summary = Center(
      child: Container(
        width: 220,
        padding: const EdgeInsets.fromLTRB(9, 15, 9, 12),
        decoration: BoxDecoration(
          color: VetColors.pinkOverlay50,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(28),
            bottom: Radius.circular(110),
          ),
          border: Border.all(color: VetColors.rose, width: 5),
        ),
        child: Column(
          children: [
            Text(
              pet.name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontFamily: 'Comfortaa',
                fontWeight: FontWeight.bold,
                color: VetColors.brown,
              ),
            ),
            const SizedBox(height: 29),
            Stack(
              alignment: Alignment.bottomRight,
              children: [
                SizedBox.square(
                  dimension: 192,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: SvgPicture.asset(
                          'assets/imagens/figma/pet-photo-ring.svg',
                          excludeFromSemantics: true,
                        ),
                      ),
                      if (hasPhoto)
                        PetAvatar(
                          image: pet.imagePath,
                          photoBase64: pet.photoBase64,
                          species: pet.species,
                          size: 156,
                        )
                      else
                        SizedBox.square(
                          dimension: 165,
                          child: DecoratedBox(
                            decoration: inset_shadow.BoxDecoration(
                              shape: BoxShape.circle,
                              color: VetColors.pink,
                              border: Border.all(color: VetColors.pink),
                              boxShadow: const [
                                inset_shadow.BoxShadow(
                                  inset: true,
                                  blurRadius: 5,
                                  offset: Offset(2, 3),
                                  color: VetColors.shadowDark,
                                ),
                              ],
                            ),
                            child: IconButton(
                              tooltip: 'Alterar foto do pet',
                              onPressed: _photo,
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                foregroundColor: VetColors.brown,
                              ),
                              icon: SvgPicture.asset(
                                'assets/imagens/figma/pet-add-photo.svg',
                                width: 75,
                                height: 75,
                                excludeFromSemantics: true,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (hasPhoto) PetPhotoButton(onPressed: _photo),
              ],
            ),
          ],
        ),
      ),
    );
    final actions = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 328),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _openDetails,
                    style: _petSecondaryAction,
                    child: const Text('Detalhes'),
                  ),
                ),
                const SizedBox(width: 44),
                Expanded(
                  child: ElevatedButton(
                    style: _petSecondaryAction,
                    onPressed: () => Navigator.pushNamed(
                      context,
                      '/vacinacao',
                      arguments: {'petId': pet.id},
                    ),
                    child: const Text('Vacinação'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9),
          child: _appointment(next),
        ),
      ],
    );
    return VetPageScaffold(
      title: 'Pet',
      pet: pet,
      contentMaxWidth: 1120,
      headerOverlap: 53,
      headerAlignTop: true,
      footerReserveHeight: 70,
      footer: Center(
        child: ElevatedButton(
          onPressed: () {
            VetRepository.selectedPetId = pet.id;
            Navigator.pushNamed(context, '/servicos');
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: VetColors.brown,
            foregroundColor: Colors.white,
            minimumSize: const Size(143, 54),
            visualDensity: VisualDensity.standard,
          ),
          child: const Text('Nova Consulta'),
        ),
      ),
      edgeToEdgeContentOnMobile: true,
      children: [
        VetResponsiveLayout(
          mobile: Column(
            children: [summary, const SizedBox(height: 19), actions],
          ),
          desktop: Row(
            key: const ValueKey('pet-details-desktop-layout'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: summary),
              const SizedBox(width: 28),
              Expanded(child: actions),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _openDetails() async {
    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _PetInformationPage(pet: pet, onEdit: _edit),
      ),
    );
    if (!mounted) return;
    if (deleted == true) {
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      } else {
        Navigator.pushReplacementNamed(context, '/pets');
      }
    } else {
      setState(() => pet = VetRepository.petById(pet.id) ?? pet);
    }
  }

  Widget _appointment(Agendamento? next) => VetCard(
    flat: true,
    onTap: next == null
        ? null
        : () => vetNavigate(context, 3, initialDate: next.data),
    color: VetColors.rose.withValues(alpha: .2),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 70),
      child: Row(
        children: [
          const Icon(Icons.calendar_month, color: VetColors.brown),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Próximo agendamento',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(next == null ? 'Nenhum agendamento futuro' : next.tipo),
                if (next != null)
                  Text('${fmtDiaMes(next.data)} · ${fmtHora(next.data)}'),
              ],
            ),
          ),
          if (next != null) const Icon(Icons.chevron_right),
        ],
      ),
    ),
  );
}

final _petSecondaryAction = ElevatedButton.styleFrom(
  backgroundColor: VetColors.pink,
  foregroundColor: VetColors.brown,
  side: const BorderSide(color: Colors.white),
  minimumSize: const Size.fromHeight(54),
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
  elevation: 2,
  visualDensity: VisualDensity.standard,
  shape: const StadiumBorder(),
);
