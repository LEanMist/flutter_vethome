import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_vethome/models/agendamento.dart';
import 'package:flutter_vethome/repositories/agendamento_repository.dart';
import 'package:flutter_vethome/repositories/pet_repository.dart';
import 'package:flutter_vethome/repositories/usuario_repository.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:flutter_vethome/widgets/cartao_historico_agendamento.dart';
import 'package:google_fonts/google_fonts.dart';

class HistoricoAgendamentoPage extends StatefulWidget {
  const HistoricoAgendamentoPage({
    super.key,
    this.usuarioId,
    this.usuarioRepository,
    this.agendamentoRepository,
    this.petRepository,
  });

  final String? usuarioId;
  final UsuarioRepository? usuarioRepository;
  final AgendamentoRepository? agendamentoRepository;
  final PetRepository? petRepository;

  @override
  State<HistoricoAgendamentoPage> createState() =>
      _HistoricoAgendamentoPageState();
}

class _HistoricoAgendamentoPageState extends State<HistoricoAgendamentoPage> {
  late final Future<List<_ItemHistorico>> _historico = _carregarHistorico();

  Future<List<_ItemHistorico>> _carregarHistorico() async {
    final usuarios =
        widget.usuarioRepository ?? InMemoryUsuarioRepository.instance;
    final disponiveis = usuarios.findAll();
    final id =
        widget.usuarioId ?? (disponiveis.isEmpty ? null : disponiveis.first.id);
    if (id == null || usuarios.findById(id) == null) {
      throw StateError('Não foi possível carregar os dados do usuário.');
    }
    final repository =
        widget.agendamentoRepository ?? InMemoryAgendamentoRepository.instance;
    final pets = widget.petRepository ?? InMemoryPetRepository.instance;
    await pets.atualizar();
    final agendamentos = await repository.findByUsuarioId(id);
    final nomesPets = {
      for (final pet in pets.findByUsuarioId(id)) pet.id: pet.nome,
    };
    String nomePet(String petId) {
      final arquivado = pets.findArchivedById(petId);
      return nomesPets[petId] ??
          (arquivado?.usuarioId == id ? arquivado!.nome : 'Pet não encontrado');
    }

    return [
      for (final agendamento in agendamentos.reversed)
        _ItemHistorico(
          agendamento: agendamento,
          pet: nomePet(agendamento.petId),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: VetCores.rosaFundo,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final compacto =
              constraints.maxWidth < 500 || constraints.maxHeight < 700;
          final double alturaCabecalho = compacto ? 120 : 160;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: const SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.light,
              statusBarBrightness: Brightness.dark,
            ),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  height: alturaCabecalho,
                  decoration: const BoxDecoration(
                    color: VetCores.rosaEscuro,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(20),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 30),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                        width: double.infinity,
                        height: 60,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 50,
                              ),
                              child: Text(
                                'Histórico',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.comfortaa(
                                  color: VetCores.branco,
                                  fontSize: compacto ? 30 : 35,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Positioned(
                              left: 8,
                              child: IconButton(
                                tooltip: 'Voltar',
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(Icons.arrow_back_rounded),
                                color: VetCores.branco,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: compacto ? 10 : 24),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: insets.left,
                      right: insets.right,
                      bottom: insets.bottom,
                    ),
                    child: FutureBuilder<List<_ItemHistorico>>(
                      future: _historico,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: VetCores.marrom,
                            ),
                          );
                        }
                        if (snapshot.hasError) {
                          return _mensagem(
                            'Não foi possível carregar o histórico de agendamentos.',
                          );
                        }
                        final historico = snapshot.requireData;
                        if (historico.isEmpty) {
                          return _mensagem('Nenhum agendamento encontrado.');
                        }
                        return ScrollConfiguration(
                          behavior: ScrollConfiguration.of(
                            context,
                          ).copyWith(overscroll: false),
                          child: ListView.separated(
                            physics: const ClampingScrollPhysics(),
                            padding: const EdgeInsets.all(20),
                            itemCount: historico.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 14),
                            itemBuilder: (context, index) =>
                                _cartao(historico[index], compacto),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _mensagem(String texto) => Center(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Text(
        texto,
        textAlign: TextAlign.center,
        style: GoogleFonts.comfortaa(color: VetCores.marrom),
      ),
    ),
  );

  Widget _cartao(_ItemHistorico item, bool compacto) =>
      CartaoHistoricoAgendamento(
        agendamento: item.agendamento,
        pet: item.pet,
        compacto: compacto,
      );
}

class _ItemHistorico {
  const _ItemHistorico({required this.agendamento, required this.pet});

  final Agendamento agendamento;
  final String pet;
}
