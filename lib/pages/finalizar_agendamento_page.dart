import 'package:flutter/material.dart';
import 'package:flutter_vethome/models/agendamento.dart';
import 'package:flutter_vethome/models/pet.dart';
import 'package:flutter_vethome/models/usuario.dart';
import 'package:flutter_vethome/repositories/agendamento_repository.dart';
import 'package:flutter_vethome/repositories/usuario_repository.dart';
import 'package:flutter_vethome/services/cep_lookup_service.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:flutter_vethome/widgets/calendario.dart';
import 'package:flutter_vethome/widgets/barra_rolagem.dart';
import 'package:flutter_vethome/widgets/botao_estilizado.dart';
import 'package:flutter_vethome/widgets/endereco.dart';
import 'package:flutter_vethome/widgets/foto_pet.dart';
import 'package:flutter_vethome/widgets/seletor_horario.dart';
import 'package:google_fonts/google_fonts.dart';

class FinalizarAgendamentoPage extends StatefulWidget {
	const FinalizarAgendamentoPage({
		super.key,
		required this.rascunho,
		required this.petNome,
		required this.petTipo,
		this.petFotoPerfilPath,
		required this.convenio,
		this.usuarioRepository,
		this.agendamentoRepository,
		this.cepLookupService,
	});

	final AgendamentoRascunho rascunho;
	final String petNome;
	final PetType petTipo;
	final String? petFotoPerfilPath;
	final ConvenioAgendamento convenio;
	final UsuarioRepository? usuarioRepository;
	final AgendamentoRepository? agendamentoRepository;
	final CepLookupService? cepLookupService;

	@override
	State<FinalizarAgendamentoPage> createState() =>
			_FinalizarAgendamentoPageState();
}

class _FinalizarAgendamentoPageState extends State<FinalizarAgendamentoPage> {
	late final UsuarioRepository _usuarioRepository;
	late final AgendamentoRepository _agendamentoRepository;
	late DateTime _data;
	late String _horario;
	final _descricaoController = TextEditingController();
	final _scrollController = ScrollController();
	Usuario? _usuario;
	String? _enderecoSelecionadoId;
	bool _salvando = false;

	@override
	void initState() {
		super.initState();
		_usuarioRepository =
				widget.usuarioRepository ?? InMemoryUsuarioRepository.instance;
		_agendamentoRepository =
				widget.agendamentoRepository ?? InMemoryAgendamentoRepository.instance;
		_usuario = _usuarioRepository.findById(widget.rascunho.usuarioId);
		_data = widget.rascunho.data;
		_horario = widget.rascunho.horario;
		if (_usuario?.temEnderecoPrincipal == true) {
			_enderecoSelecionadoId = 'principal';
		} else if (_usuario?.enderecosAdicionais.isNotEmpty == true) {
			_enderecoSelecionadoId = 'adicional-0';
		}
	}

	@override
	void dispose() {
		_descricaoController.dispose();
		_scrollController.dispose();
		super.dispose();
	}

	List<_EnderecoOpcao> get _enderecos {
		final usuario = _usuario;
		if (usuario == null) return const [];

		final principal = [
			usuario.endereco,
			usuario.numero,
			if (usuario.complemento.trim().isNotEmpty) usuario.complemento,
			usuario.cidade,
			'CEP ${usuario.cep}',
		].where((parte) => parte.trim().isNotEmpty).join(', ');

		return [
			if (usuario.temEnderecoPrincipal) _EnderecoOpcao(
				id: 'principal',
				nome: usuario.nomeEnderecoPrincipal,
				descricao: principal,
			),
			for (var index = 0; index < usuario.enderecosAdicionais.length; index++)
				_EnderecoOpcao(
					id: 'adicional-$index',
					nome: usuario.enderecosAdicionais[index].nome,
					descricao: usuario.enderecosAdicionais[index].enderecoCompleto,
				),
		];
	}

	String _nomeConvenio(ConvenioAgendamento convenio) => switch (convenio) {
		ConvenioAgendamento.petlove => 'PetLove',
		ConvenioAgendamento.doglife => 'Doglife',
		ConvenioAgendamento.particular => 'Particular',
	};

	String _formatarData(DateTime data) =>
			'${data.day.toString().padLeft(2, '0')}/'
			'${data.month.toString().padLeft(2, '0')}/${data.year}';

	Future<String?> _escolherHorario(DateTime data) async {
		return selecionarHorarioAgendamento(
			context,
			data: data,
			repository: _agendamentoRepository,
		);
	}

	Future<void> _selecionarData() async {
		final data = await selecionarDataAgendamento(context, dataInicial: _data);
		if (!mounted || data == null) return;

		final horario = await _escolherHorario(data);
		if (!mounted || horario == null) return;

		setState(() {
			_data = DateUtils.dateOnly(data);
			_horario = horario;
		});
	}

	Future<void> _selecionarHorario() async {
		final horario = await _escolherHorario(_data);
		if (!mounted || horario == null) return;
		setState(() => _horario = horario);
	}

	Future<void> _adicionarEndereco() async {
		final usuario = _usuario;
		if (usuario == null) {
			_mostrarMensagem('Não foi possível carregar os dados do usuário.');
			return;
		}

		final endereco = await showDialog<EnderecoUsuario>(
			context: context,
			builder: (context) => NovoEndereco(
				cepLookupService: widget.cepLookupService,
			),
		);
		if (!mounted || endereco == null) return;

		final usuarioAtual = _usuarioRepository.findById(widget.rascunho.usuarioId);
		if (usuarioAtual == null) {
			_mostrarMensagem('Não foi possível carregar os dados do usuário.');
			return;
		}
		final temPrincipal = usuarioAtual.temEnderecoPrincipal;
		final enderecos = [...usuarioAtual.enderecosAdicionais, if (temPrincipal) endereco];
		final atualizado = temPrincipal
				? usuarioAtual.copyWith(enderecosAdicionais: enderecos)
				: usuarioAtual.copyWith(
						nomeEnderecoPrincipal: endereco.nome,
						cep: endereco.cep,
						endereco: endereco.logradouro,
						numero: endereco.numero,
						complemento: endereco.complemento,
						cidade: endereco.cidade,
					);
		try {
			await _usuarioRepository.salvarPersistido(atualizado);
			if (!mounted) return;
			final usuarioSalvo = atualizado.id == null
					? atualizado
					: _usuarioRepository.findById(atualizado.id!) ?? atualizado;
			setState(() {
				_usuario = usuarioSalvo;
				_enderecoSelecionadoId = temPrincipal
						? 'adicional-${enderecos.length - 1}'
						: 'principal';
			});
		} catch (error) {
			if (mounted) _mostrarMensagem('Não foi possível salvar o endereço: $error');
		}
	}

	Future<void> _salvarAgendamento() async {
		if (_salvando) return;
		final enderecos = _enderecos;
		final enderecoSelecionado = enderecos
				.where((endereco) => endereco.id == _enderecoSelecionadoId)
				.firstOrNull;
		if (enderecoSelecionado == null || enderecoSelecionado.descricao.isEmpty) {
			_mostrarMensagem('Selecione um endereço para o atendimento.');
			return;
		}

		final rascunho = AgendamentoRascunho(
			usuarioId: widget.rascunho.usuarioId,
			petId: widget.rascunho.petId,
			data: _data,
			horario: _horario,
			servicos: widget.rascunho.servicos,
		);
		final agendamento = rascunho.finalizar(
			convenio: widget.convenio,
			endereco: enderecoSelecionado.descricao,
			descricao: _descricaoController.text.trim(),
		);
		if (agendamento.errors.isNotEmpty) {
			_mostrarMensagem(agendamento.errors.first);
			return;
		}
		if (horarioJaPassou(agendamento.data, agendamento.horario)) {
			_mostrarMensagem('Este horário já passou. Escolha outro horário.');
			return;
		}

		setState(() => _salvando = true);
		try {
			var permitiaCancelamento = podeCancelarAgendamento(agendamento.data, agendamento.horario);
			while (true) {
				final limite = limiteCancelamentoAgendamento(agendamento.data, agendamento.horario);
				final horarioLimite =
						'${limite.hour.toString().padLeft(2, '0')}:${limite.minute.toString().padLeft(2, '0')}';
				final confirmar = await showDialog<bool>(
					context: context,
					builder: (context) => AlertDialog(
            backgroundColor: VetCores.rosaCard2,
						title: Text(
              'Confirmar agendamento',
              style: GoogleFonts.comfortaa(
                color: VetCores.marrom,
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
						content: Text(
							permitiaCancelamento
									? 'Você pode cancelar este agendamento antes de ${_formatarData(limite)} às $horarioLimite. Deseja continuar?'
									: 'Este agendamento não poderá ser cancelado após finalizar. Tem certeza?',
                  style: GoogleFonts.comfortaa(
                    color: VetCores.marrom,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
						),
            actions: [
              BotaoEstilizado(
                onPressed: () => Navigator.pop(context, false), 
                texto: 'Voltar',
                largura: 110,
                altura: 30,
                tamanhoFonte: 13,
              ),
              SizedBox(width: 8),
              SizedBox(
                width: 120,
                height: 30,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: VetCores.marrom,
                    foregroundColor: VetCores.branco,
                  ),
                  child: Text(
                    'Confirmar',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.comfortaa(
                      color: VetCores.branco,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
					),
				);
				if (!mounted || confirmar != true) return;
				if (horarioJaPassou(agendamento.data, agendamento.horario)) {
					_mostrarMensagem('Este horário já passou. Escolha outro horário.');
					return;
				}
				if (permitiaCancelamento &&
						!podeCancelarAgendamento(agendamento.data, agendamento.horario)) {
					permitiaCancelamento = false;
					continue;
				}
				break;
			}
			final salvo = await _agendamentoRepository.save(agendamento);
			if (mounted) Navigator.of(context).pop(salvo);
		} on HorarioOcupadoException catch (error) {
			if (mounted) _mostrarMensagem(error.toString());
		} on HorarioPassadoException catch (error) {
			if (mounted) _mostrarMensagem(error.toString());
		} catch (error) {
			if (mounted) _mostrarMensagem('Não foi possível salvar: $error');
		} finally {
			if (mounted) setState(() => _salvando = false);
		}
	}

	void _mostrarMensagem(String mensagem) {
		ScaffoldMessenger.of(
			context,
		).showSnackBar(SnackBar(content: Text(mensagem)));
	}

	Widget _campoResumo({
		required IconData icone,
		required String titulo,
		required String valor,
		Widget? imagem,
		VoidCallback? onTap,
	}) {
		return Padding(
			padding: const EdgeInsets.only(bottom: 10),
			child: Material(
				color: VetCores.rosaEscuro.withValues(alpha: 0.18),
				borderRadius: BorderRadius.circular(12),
				child: InkWell(
					key: ValueKey('resumo-$titulo'),
					onTap: onTap,
					borderRadius: BorderRadius.circular(12),
					child: Padding(
						padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
						child: Row(
							children: [
								imagem ?? Icon(
                  icone, 
                  color: VetCores.marrom,
                  size: 25,
                ),
								const SizedBox(width: 12),
								Expanded(
									child: Column(
										crossAxisAlignment: CrossAxisAlignment.start,
										children: [
											Text(
												titulo,
												style: GoogleFonts.montserratAlternates(
													color: VetCores.marrom,
													fontSize: 13,
                          fontWeight: FontWeight.w500,
												),
											),
											const SizedBox(height: 3),
											Text(
												valor,
												maxLines: 2,
												overflow: TextOverflow.ellipsis,
												style: GoogleFonts.montserratAlternates(
													color: VetCores.marrom,
													fontWeight: FontWeight.bold,
												),
											),
										],
									),
								),
								if (onTap != null)
									const Icon(Icons.chevron_right_rounded, color: VetCores.marrom),
							],
						),
					),
				),
			),
		);
	}

	@override
	Widget build(BuildContext context) {
		final servicos = widget.rascunho.servicos.map((servico) => servico.nome);
		return Scaffold(
			backgroundColor: VetCores.rosaFundo,
			body: LayoutBuilder(
				builder: (context, constraints) {
					final bool compacto =
							constraints.maxWidth < 500 || constraints.maxHeight < 700;
              final double alturaCabecalho = compacto ? 120 : 160;
					return Column(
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
                                'Finalizar',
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
              Expanded(
                child: BarraRolagem(
                  controller: _scrollController,
                  child: ListView(
                  controller: _scrollController,
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                  children: [
                    Text(
                      'Revisar agendamento',
                      style: GoogleFonts.montserratAlternates(
                        color: VetCores.marrom,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _campoResumo(
                      icone: Icons.pets,
                      titulo: 'Pet',
                      valor: widget.petNome,
                      imagem: FotoPet(
                        tipo: widget.petTipo,
                        fotoPerfilPath: widget.petFotoPerfilPath,
                        tamanho: 56,
                      ),
                    ),
                    _campoResumo(
                      icone: Icons.medical_services_outlined,
                      titulo: 'Serviços',
                      valor: servicos.join(', '),
                    ),
                    _campoResumo(
                      icone: Icons.health_and_safety_outlined,
                      titulo: 'Convênio',
                      valor: _nomeConvenio(widget.convenio),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _campoResumo(
                            icone: Icons.calendar_month_outlined,
                            titulo: 'Data',
                            valor: _formatarData(_data),
                            onTap: _selecionarData,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _campoResumo(
                            icone: Icons.access_time_rounded,
                            titulo: 'Horário',
                            valor: _horario,
                            onTap: _selecionarHorario,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Endereço do atendimento',
                      style: GoogleFonts.montserratAlternates(
                        color: VetCores.marrom,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_enderecos.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        'Nenhum endereço cadastrado. Adicione um para continuar.',
                        style: GoogleFonts.montserratAlternates(
                          color: VetCores.marrom,
                        ),
                      ),
                    ),
                    for (final endereco in _enderecos)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: _enderecoSelecionadoId == endereco.id
                            ? VetCores.rosaEscuro.withValues(alpha: 0.24)
                            : VetCores.rosaCard,
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          key: ValueKey('endereco-${endereco.id}'),
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => setState(
                            () => _enderecoSelecionadoId = endereco.id,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Icon(
                                  _enderecoSelecionadoId == endereco.id
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_unchecked,
                                  color: VetCores.marrom,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        endereco.nome,
                                        style: GoogleFonts.montserratAlternates(
                                          color: VetCores.marrom,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        endereco.descricao,
                                        style: GoogleFonts.montserratAlternates(
                                          color: VetCores.marrom,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        key: const ValueKey('adicionar-endereco'),
                        onPressed: _adicionarEndereco,
                        icon: const Icon(
                          Icons.add_location_alt_outlined,
                          color: VetCores.marrom,
                          size: 20,
                        ),
                        label: Text(
                          'Adicionar mais endereço',
                          style: GoogleFonts.montserratAlternates(
                            color: VetCores.marrom,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: VetCores.branco,
                          side: const BorderSide(
                            color: VetCores.marrom,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Adicionar uma descrição',
                      style: GoogleFonts.montserratAlternates(
                        color: VetCores.marrom,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      key: const ValueKey('descricao-agendamento'),
                      controller: _descricaoController,
                      minLines: 3,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Adicione informações importantes',
                        filled: true,
                        fillColor: VetCores.rosaEscuro.withValues(alpha: 0.35),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ],
                  ),
                ),
              ),
            ],
					);
				},
			),
			bottomNavigationBar: SafeArea(
				top: false,
				child: Padding(
					padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
					child: SizedBox(
						height: 52,
						child: ElevatedButton(
							key: const ValueKey('salvar-agendamento'),
							onPressed: _salvando ? null : _salvarAgendamento,
							style: ElevatedButton.styleFrom(
								backgroundColor: VetCores.marrom,
								foregroundColor: VetCores.branco,
								shape: RoundedRectangleBorder(
									borderRadius: BorderRadius.circular(28),
								),
							),
							child: Text(
								_salvando ? 'Salvando...' : 'Salvar agendamento',
								style: GoogleFonts.comfortaa(
									fontSize: 16,
									fontWeight: FontWeight.bold,
								),
							),
						),
					),
				),
			),
		);
	}
}

class _EnderecoOpcao {
	const _EnderecoOpcao({
		required this.id,
		required this.nome,
		required this.descricao,
	});

	final String id;
	final String nome;
	final String descricao;
}