import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_vethome/models/pet.dart';
import 'package:flutter_vethome/pages/carregamento.dart';
import 'package:flutter_vethome/repositories/pet_repository.dart';
import 'package:flutter_vethome/widgets/botao_cadastrar.dart';
import 'package:flutter_vethome/widgets/campo_cadastro.dart';
import 'package:flutter_vethome/widgets/peso_pet.dart';

class CadastroPetPage extends StatefulWidget {
  const CadastroPetPage({
    super.key,
    required this.destinoBuilder,
    required this.usuarioId,
    this.petRepository,
  });

  final WidgetBuilder destinoBuilder;
  final String usuarioId;
  final PetRepository? petRepository;

  @override
  State<CadastroPetPage> createState() => _CadastroPetPage();
}

class _CadastroPetPage extends State<CadastroPetPage> {
  PetRepository get repository =>
      widget.petRepository ?? InMemoryPetRepository.instance;
  final nomeController = TextEditingController();
  final tipoController = TextEditingController();
  final generoController = TextEditingController();
  final racaController = TextEditingController();
  final pesoController = TextEditingController();
  final dataController = TextEditingController();

  PetType? _tipo;
  PetGenero? _genero;
  DateTime? _dataNascimento;
  bool _salvando = false;
  final Map<String, String> _errors = <String, String>{};

  @override
  void dispose() {
    nomeController.dispose();
    tipoController.dispose();
    generoController.dispose();
    racaController.dispose();
    pesoController.dispose();
    dataController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF68442E),
        content: Text(message),
      ),
    );
  }

  String _nomeTipo(PetType tipo) => switch (tipo) {
    PetType.cachorro => 'Cachorro',
    PetType.gato => 'Gato',
    PetType.outro => 'Outro',
  };

  String _nomeGenero(PetGenero genero) => switch (genero) {
    PetGenero.macho => 'Macho',
    PetGenero.femea => 'Fêmea',
  };

  Future<void> _selecionarTipo() async {
    final tipo = await showModalBottomSheet<PetType>(
      context: context,
      backgroundColor: const Color(0xFFFAD3D5),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Selecione o tipo de animal',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            for (final opcao in [PetType.cachorro, PetType.gato])
              ListTile(
                title: Text(_nomeTipo(opcao)),
                trailing: _tipo == opcao
                    ? const Icon(Icons.check, color: Color(0xFF68442E))
                    : null,
                onTap: () => Navigator.pop(context, opcao),
              ),
          ],
        ),
      ),
    );

    if (tipo != null) {
      setState(() {
        _tipo = tipo;
        tipoController.text = _nomeTipo(tipo);
        _errors.remove('Selecione um tipo de animal válido.');
      });
    }
  }

  Future<void> _selecionarGenero() async {
    final genero = await showModalBottomSheet<PetGenero>(
      context: context,
      backgroundColor: const Color(0xFFFAD3D5),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Selecione o gênero do pet',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            for (final opcao in PetGenero.values)
              ListTile(
                title: Text(_nomeGenero(opcao)),
                trailing: _genero == opcao
                    ? const Icon(Icons.check, color: Color(0xFF68442E))
                    : null,
                onTap: () => Navigator.pop(context, opcao),
              ),
          ],
        ),
      ),
    );

    if (genero != null) {
      setState(() {
        _genero = genero;
        generoController.text = _nomeGenero(genero);
      });
    }
  }

  Future<void> _cadastrar() async {
    if (_salvando) return;
    final peso = interpretarPesoPet(pesoController.text);
    if (peso == null) {
      const erro = 'Peso deve ser maior que zero.';
      setState(() => _errors[erro] = erro);
      _showError(erro);
      return;
    }
    if (_genero == null || _dataNascimento == null) {
      _showError(
        _genero == null
            ? 'Selecione o gênero do pet.'
            : 'Selecione a data de nascimento do pet.',
      );
      return;
    }
    final pet = Pet(
      usuarioId: widget.usuarioId,
      tipo: _tipo ?? PetType.outro,
      nome: nomeController.text.trim(),
      genero: _genero!,
      peso: peso,
      dataNascimento: _dataNascimento!,
      raca: racaController.text.trim(),
    );

    final errors = pet.errors;
    if (errors.isNotEmpty) {
      setState(() {
        _errors
          ..clear()
          ..addAll({for (final error in errors) error: error});
      });
      _showError(errors.first);
      return;
    }

    try {
      _salvando = true;
      await repository.salvarPersistido(pet);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => Carregamento(
            titulo: 'Pet cadastrado!',
            mensagem: '${pet.nome}\n foi cadastrado com sucesso.',
            destinoBuilder: widget.destinoBuilder,
          ),
        ),
      );
    } on ArgumentError catch (error) {
      if (mounted) _showError(error.message.toString());
    } catch (_) {
      if (mounted) _showError('Não foi possível cadastrar o pet. Tente novamente.');
    } finally {
      _salvando = false;
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        _dataNascimento = picked;
        dataController.text = '${picked.day}/${picked.month}/${picked.year}';
        _errors.remove('Data de nascimento não pode ser futura.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAD3D5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAD3D5),
        foregroundColor: const Color(0xFF68442E),
        title: Text(
          'Cadastro Pet',
          style: GoogleFonts.comfortaa(
            color: const Color(0xFF68442E),
            fontWeight: FontWeight.bold,
            fontSize: 30,
          ),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compacto =
                constraints.maxWidth < 500 || constraints.maxHeight < 700;
            final double espacamentoInicial = compacto ? 20 : 40;
            final double espacamentoCampos = compacto ? 14 : 10;
            final double alturaCampos = compacto ? 55 : 57;
            final double larguraCampos = compacto ? 400 : 500;
            final double tamanhoIcone = compacto ? 57 : 58;
            final double tamanhoIconeInterno = compacto ? 30 : 35;
            final double fonteLabel = compacto ? 16 : 17;
            final double larguraBotao = compacto ? 180 : 180;
            final double alturaBotao = compacto ? 70 : 62;
            final double fonteBotao = compacto ? 18 : 18;

            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: compacto ? 16 : 24,
                vertical: 20,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(height: espacamentoInicial),

                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: compacto ? 10 : 16,
                          vertical: compacto ? 16 : 22,
                        ),

                        decoration: BoxDecoration(
                          color: const Color.fromRGBO(255, 255, 255, 0.2),
                          borderRadius: BorderRadius.circular(35),
                          border: Border.all(
                            color: const Color(
                              0xFFC08081,
                            ).withValues(alpha: 0.75),
                            width: 2.5,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CampoCadastro(
                              titulo: 'Tipo de animal',
                              icone: Icons.pets,
                              altura: alturaCampos,
                              largura: larguraCampos,
                              tamanhoIcone: tamanhoIcone,
                              tamanhoIconeInterno: tamanhoIconeInterno,
                              fonteLabel: fonteLabel,
                              controller: tipoController,
                              linhaUnica: true,
                              errorText:
                                  _errors['Selecione um tipo de animal válido.'],
                              keyboardType: TextInputType.none,
                              onTap: _selecionarTipo,
                            ),

                            SizedBox(height: espacamentoCampos),
                            CampoCadastro(
                              titulo: 'Nome do animal',
                              icone: Icons.pets,
                              altura: alturaCampos,
                              largura: larguraCampos,
                              tamanhoIcone: tamanhoIcone,
                              tamanhoIconeInterno: tamanhoIconeInterno,
                              fonteLabel: fonteLabel,
                              controller: nomeController,
                              linhaUnica: true,
                              errorText:
                                  _errors['Nome do animal é obrigatório.'],
                              onChanged: (_) => _errors.remove(
                                'Nome do animal é obrigatório.',
                              ),
                            ),

                            SizedBox(height: espacamentoCampos),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: CampoCadastro(
                                    titulo: 'Gênero/Sexo',
                                    icone: Icons.pets,
                                    altura: alturaCampos,
                                    largura: double.infinity,
                                    tamanhoIcone: tamanhoIcone,
                                    tamanhoIconeInterno: tamanhoIconeInterno,
                                    fonteLabel: fonteLabel,
                                    controller: generoController,
                                    linhaUnica: true,
                                    keyboardType: TextInputType.none,
                                    onTap: _selecionarGenero,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: CampoCadastro(
                                    titulo: 'Peso Kg',
                                    icone: Icons.monitor_weight,
                                    altura: alturaCampos,
                                    largura: double.infinity,
                                    tamanhoIcone: tamanhoIcone,
                                    tamanhoIconeInterno: tamanhoIconeInterno,
                                    fonteLabel: fonteLabel,
                                    controller: pesoController,
                                    linhaUnica: true,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    inputFormatters: [formatadorPesoPet],
                                    errorText:
                                        _errors['Peso deve ser maior que zero.'],
                                    onChanged: (_) => _errors.remove(
                                      'Peso deve ser maior que zero.',
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            SizedBox(height: espacamentoCampos),
                            CampoCadastro(
                              titulo: 'Data de nascimento',
                              icone: Icons.cake,
                              altura: alturaCampos,
                              largura: larguraCampos,
                              tamanhoIcone: tamanhoIcone,
                              tamanhoIconeInterno: tamanhoIconeInterno,
                              fonteLabel: fonteLabel,
                              controller: dataController,
                              linhaUnica: true,
                              errorText:
                                  _errors['Data de nascimento não pode ser futura.'],
                              onChanged: (_) => _errors.remove(
                                'Data de nascimento não pode ser futura.',
                              ),
                              onTap: () {
                                _selectDate(context);
                              },
                            ),

                            SizedBox(height: espacamentoCampos),
                            CampoCadastro(
                              titulo: 'Raça',
                              icone: Icons.category,
                              altura: alturaCampos,
                              largura: larguraCampos,
                              tamanhoIcone: tamanhoIcone,
                              tamanhoIconeInterno: tamanhoIconeInterno,
                              fonteLabel: fonteLabel,
                              controller: racaController,
                              linhaUnica: true,
                              errorText: _errors['Raça é obrigatória.'],
                              onChanged: (_) =>
                                  _errors.remove('Raça é obrigatória.'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 30),

                      BotaoCadastro(
                        texto: 'Cadastrar',
                        largura: larguraBotao,
                        altura: alturaBotao,
                        fonte: fonteBotao,
                        onPressed: _cadastrar,
                      ),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
