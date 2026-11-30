import 'package:flutter/material.dart';
import 'package:flutter_inset_shadow/flutter_inset_shadow.dart' as inset;
import 'package:flutter_vethome/models/agendamento.dart';
import 'package:flutter_vethome/models/pet.dart';
import 'package:flutter_vethome/models/usuario.dart';
import 'package:flutter_vethome/services/perfil_foto_service.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:flutter_vethome/widgets/barra_rolagem.dart';
import 'package:flutter_vethome/widgets/bordas_circulares.dart';
import 'package:flutter_vethome/widgets/circulo_estilizado.dart';
import 'package:flutter_vethome/widgets/campo_cadastro.dart';
import 'package:flutter_vethome/widgets/peso_pet.dart';
import 'package:google_fonts/google_fonts.dart';

class DetalhesAgendamentoVeterinariaPage extends StatefulWidget {
  const DetalhesAgendamentoVeterinariaPage({
    super.key,
    required this.agendamento,
    required this.usuario,
    required this.pet,
  });

  final Agendamento agendamento;
  final Usuario? usuario;
  final Pet? pet;

  @override
  State<DetalhesAgendamentoVeterinariaPage> createState() =>
      _DetalhesAgendamentoVeterinariaPageState();
}

class _DetalhesAgendamentoVeterinariaPageState
    extends State<DetalhesAgendamentoVeterinariaPage> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  String _data(DateTime data) =>
      '${data.day.toString().padLeft(2, '0')}/'
      '${data.month.toString().padLeft(2, '0')}/${data.year}';

  String _pesoFormatado(double peso) =>
      '${formatarPesoPet(peso)} kg';

  @override
  Widget build(BuildContext context) {
    final pet = widget.pet;
    final agendamento = widget.agendamento;
    final convenio = switch (agendamento.convenio) {
      ConvenioAgendamento.petlove => 'PetLove',
      ConvenioAgendamento.doglife => 'Doglife',
      ConvenioAgendamento.particular => 'Particular',
    };
    return Scaffold(
      backgroundColor: VetCores.rosaFundo,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            height: 120,
            decoration: const BoxDecoration(
              color: VetCores.rosaEscuro,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 56),
                  child: Text(
                    widget.usuario?.nome ?? 'Usuário não encontrado',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.comfortaa(
                      color: VetCores.branco, fontSize: 28, fontWeight: FontWeight.bold,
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
                )),
              ],
            ),
          ),
          SizedBox(height: 10),
          Expanded(
            child: BarraRolagem(
              controller: _scrollController,
              child: ListView(
                controller: _scrollController,
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            if (pet != null)
                              DashedCircle(
                                size: 130,
                                color: VetCores.marrom50,
                                strokeWidth: 3,
                                linhas: 16,
                                child: Padding(
                                  padding: const EdgeInsets.all(11),
                                  child: CirculoEstilizado(
                                    tamanho: 108,
                                    child: pet.fotoPerfilPath != null
                                        ? exibirFotoPerfil(pet.fotoPerfilPath!)
                                        : ColoredBox(
                                            color: VetCores.rosaFundo,
                                            child: Padding(
                                              padding: const EdgeInsets.all(20),
                                              child: Image.asset(
                                                pet.tipo == PetType.gato
                                                    ? 'assets/imagens/GatoPreto.png'
                                                    : 'assets/imagens/CachorroPreto.png',
                                                fit: BoxFit.contain,
                                              ),
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 8),
                            Text(pet?.nome ?? 'Pet não encontrado',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.comfortaa(color: VetCores.marrom, fontSize: 18, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: VetCores.rosaEscuro,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            children: [
                              Text('Serviços:', textAlign: TextAlign.center, style: GoogleFonts.comfortaa(
                                color: VetCores.branco, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 6),
                              Text(
                                agendamento.servicos.isEmpty
                                    ? 'Não informado'
                                    : agendamento.servicos.map((s) => s.nome).join(', '),
                                textAlign: TextAlign.start,
                                style: GoogleFonts.comfortaa(color: VetCores.branco),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (pet != null)
                    LayoutBuilder(
                      builder: (context, constraints) => Padding(
                        padding: EdgeInsets.fromLTRB(
                          constraints.maxWidth < 320 ? 0 : 20,
                          14,
                          constraints.maxWidth < 320 ? 0 : 20,
                          14,
                        ),
                        child: _cartaoDados(pet),
                      ),
                    ),
                  const SizedBox(height: 16),
                  _campoAgendamento('Data e horário', '${_data(agendamento.data)} - ${agendamento.horario}',
                      Icons.calendar_month_outlined),
                  _campoAgendamento('Convênio', convenio, Icons.health_and_safety_outlined),
                  _campoAgendamento('Endereço', agendamento.endereco.trim().isEmpty
                      ? 'Não informado' : agendamento.endereco, Icons.location_on_outlined),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: VetCores.rosaEscuro,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Descrição:',
                          style: GoogleFonts.comfortaa(
                            color: VetCores.branco,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          agendamento.descricao.trim().isEmpty
                              ? 'Não informada'
                              : agendamento.descricao,
                          style: GoogleFonts.comfortaa(
                            color: VetCores.branco,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cartaoDados(Pet pet) {
    final genero = pet.genero == PetGenero.macho ? 'Macho' : 'Fêmea';
    return Center(
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxWidth: 500),
        padding: const EdgeInsets.all(14),
        decoration: inset.BoxDecoration(
          color: VetCores.rosaEscuro25,
          borderRadius: BorderRadius.circular(20),
        ),
        child: LayoutBuilder(builder: (context, constraints) {
          final estreito = constraints.maxWidth < 270;
          return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: _campoPet(
                    'Gênero/Sexo',
                    genero,
                    Icons.wc_rounded,
                    estreito: estreito,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _campoPet(
                    'Peso',
                    _pesoFormatado(pet.peso),
                    Icons.monitor_weight_outlined,
                    estreito: estreito,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _campoPet(
              'Data de Nascimento',
              _data(pet.dataNascimento),
              Icons.cake_outlined,
              alinhamentoTexto: TextAlign.center,
            ),
            const SizedBox(height: 8),
            _campoPet('Raça', pet.raca, Icons.pets_rounded, alinhamentoTexto: TextAlign.center),
          ],
        );
        }),
      )
    );
  }

  Widget _campoPet(String titulo, String valor, IconData icone, {TextAlign alinhamentoTexto = TextAlign.start, bool estreito = false}) {
    return CampoCadastro(
      titulo: titulo,
      icone: icone,
      altura: estreito ? 40 : 50,
      largura: double.infinity,
      tamanhoIcone: estreito ? 28 : 50,
      tamanhoIconeInterno: estreito ? 20 : 25,
      corIcone: VetCores.marrom75,
      corTexto: VetCores.branco,
      corCampo: VetCores.rosaEscuro50,
      alinhamentoTexto: alinhamentoTexto,
      fonteLabel: 12,
      tamanhoFonteValor: estreito ? 10 : 15,
      valorExibicao: valor,
    );
  }

  Widget _campoAgendamento(String titulo, String valor, IconData icone) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: GoogleFonts.montserratAlternates(
              color: VetCores.marrom,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: VetCores.rosaEscuro50,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icone, color: VetCores.marrom75, size: 25),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    valor,
                    style: GoogleFonts.comfortaa(
                      color: VetCores.branco,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
