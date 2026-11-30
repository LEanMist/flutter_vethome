import 'package:flutter/material.dart';
import 'package:flutter_vethome/models/pet.dart';
import 'package:flutter_vethome/services/perfil_foto_service.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:flutter_vethome/widgets/bordas_circulares.dart';
import 'package:flutter_vethome/widgets/circulo_estilizado.dart';
import 'package:flutter_vethome/widgets/peso_pet.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_vethome/widgets/botao_estilizado.dart';

class Deletar extends StatefulWidget {
  const Deletar({super.key, required this.pet, required this.onDeletar});

  final Pet pet;
  final Future<void> Function() onDeletar;

  @override
  State<Deletar> createState() => _DeletarState();
}

class _DeletarState extends State<Deletar> {
  bool _excluindo = false;
  String? _erro;

  Future<void> _deletar() async {
    if (_excluindo) return;
    setState(() {
      _excluindo = true;
      _erro = null;
    });
    try {
      await widget.onDeletar();
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _excluindo = false;
        _erro = error is StateError
            ? error.message
            : 'Não foi possível excluir o pet: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pet = widget.pet;
    final data = pet.dataNascimento;
    final nascimento =
        '${data.day.toString().padLeft(2, '0')}/'
        '${data.month.toString().padLeft(2, '0')}/${data.year}';
    final foto = pet.fotoPerfilPath;
    return PopScope(
      canPop: !_excluindo,
      child: Dialog(
        backgroundColor: VetCores.rosaFundo,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
                Container(
                  width: double.infinity,
                  color: VetCores.rosaEscuro,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  child: Text(
                    pet.nome,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.comfortaa(
                      color: VetCores.branco,
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SizedBox(height: 15),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final tamanho = constraints.maxWidth.clamp(
                              0.0,
                              140.0,
                            );
                            return Center(
                              child: DashedCircle(
                                size: tamanho,
                                color: VetCores.marrom50,
                                strokeWidth: 3,
                                linhas: 16,
                                child: Padding(
                                  padding: const EdgeInsets.all(11),
                                  child: CirculoEstilizado(
                                    tamanho: tamanho,
                                    child: foto != null
                                        ? exibirFotoPerfil(foto)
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
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: VetCores.rosaEscuro,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _linha('Tipo:', pet.tipo == PetType.gato ? 'Gato' : 'Cachorro'),
                              _linha('Gênero:', pet.genero == PetGenero.macho ? 'Macho' : 'Fêmea'),
                              _linha('Peso:', '${formatarPesoPet(pet.peso)} kg'),
                              _linha('Nascimento:', nascimento),
                              _linha('Raça:', pet.raca, ultima: true),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (_erro != null)
                  Center(
                    child: Text(
                      textAlign: TextAlign.center,
                      _erro!,
                      style: const TextStyle(color: VetCores.vermelhoEscuro),
                    ),
                  ),
                  const SizedBox(height: 10),
                 Center(
                  child: Text (
                    'Deseja excluir este pet?',
                    style: GoogleFonts.montserratAlternates(
                      color: VetCores.marrom,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: BotaoEstilizado(
                        texto: 'Cancelar',
                        largura: 120,
                        altura: 45,
                        tamanhoFonte: 14,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 40),
                    Flexible(
                      child: SizedBox(
                        width: 110,
                        height: 45,
                        child: ElevatedButton(
                          onPressed: _excluindo ? null : _deletar,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: VetCores.vermelhoEscuro,
                            foregroundColor: const Color.fromARGB(255, 4, 4, 4),
                          ),
                          child: Text(
                            'Deletar',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.comfortaa(
                              color: VetCores.branco,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 25),
              ],
            ),
          ),
        ),
      );
  }
  Widget _linha(String titulo, String valor, {bool ultima = false}) => Padding(
    padding: EdgeInsets.only(bottom: ultima ? 3 : 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        SizedBox(
          width: 90,
          child: Text(
            titulo,
            style: GoogleFonts.comfortaa(
              color: VetCores.branco,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            valor,
            style: GoogleFonts.comfortaa(
              color: VetCores.branco,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    ),
  );
}
