import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_vethome/models/usuario.dart';
import 'package:flutter_vethome/models/veterinaria.dart';
import 'package:flutter_vethome/services/perfil_foto_service.dart';
import 'package:flutter_vethome/repositories/usuario_repository.dart';
import 'package:flutter_vethome/repositories/veterinaria_repository.dart';
import 'package:flutter_vethome/widgets/etiqueta_perfil.dart';
import 'package:flutter_vethome/widgets/opcao.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PerfilPage extends StatefulWidget {
  const PerfilPage({
    super.key,
    this.usuarioRepository,
    this.usuarioId,
    this.veterinariaRepository,
    this.veterinariaId,
    this.storageClient,
  }) : assert((veterinariaRepository == null) == (veterinariaId == null));

  final UsuarioRepository? usuarioRepository;
  final String? usuarioId;
  final VeterinariaRepository? veterinariaRepository;
  final String? veterinariaId;
  final SupabaseClient? storageClient;

  @override
  State<PerfilPage> createState() => _PerfilPage();
}

class _PerfilPage extends State<PerfilPage> {
  String? _fotoPerfilPath;

  UsuarioRepository get _repository =>
      widget.usuarioRepository ?? InMemoryUsuarioRepository.instance;

  Usuario? get _usuarioAtual {
    if (widget.veterinariaRepository != null) return null;
    final id = widget.usuarioId;
    if (id != null) return _repository.findById(id);
    final usuarios = _repository.findAll();
    return usuarios.isEmpty ? null : usuarios.first;
  }

  Veterinaria? get _veterinariaAtual =>
      widget.veterinariaId == null
          ? null
          : widget.veterinariaRepository!.findById(widget.veterinariaId!);

  Future<void> _selecionarFoto() async {
    try {
      final picked = await selecionarFotoPerfil(context);
      if (picked == null || !mounted) return;

      final usuario = _usuarioAtual;
      final veterinaria = _veterinariaAtual;
      if (widget.veterinariaRepository != null && veterinaria == null) {
        throw StateError('Não foi possível encontrar a veterinária.');
      }
      final caminho = await armazenarFotoPerfil(
        picked,
        veterinaria?.id ?? usuario?.id ?? usuario?.email ?? 'perfil',
        client: widget.storageClient,
      );
      if (!mounted) return;

      if (usuario != null) {
        await _repository.salvarPersistido(usuario.copyWith(fotoPerfilPath: caminho));
      } else if (veterinaria != null) {
        await widget.veterinariaRepository!.salvarPersistido(veterinaria.copyWith(fotoPerfilPath: caminho));
      }
      if (!mounted) return;
      setState(() => _fotoPerfilPath = caminho);
      if (widget.storageClient != null) {
        try {
          await removerFotoAnterior(
            veterinaria?.fotoPerfilPath ?? usuario?.fotoPerfilPath,
            widget.storageClient!,
          );
        } catch (_) {
          if (mounted) _mostrarMensagem('Foto salva, mas não foi possível remover a anterior.');
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Não foi possível selecionar ou salvar a foto: $error',
            ),
          ),
        );
      }
    }
  }

  void _mostrarMensagem(String mensagem) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Future<void> _salvarUsuario(Usuario usuario) async {
    try {
      await _repository.salvarPersistido(usuario);
      if (mounted) setState(() {});
    } catch (error) {
      if (mounted) {
        _mostrarMensagem('Não foi possível atualizar os dados: $error');
      }
    }
  }

  Future<void> _editarNome() async {
    final usuario = _usuarioAtual;
    final veterinaria = _veterinariaAtual;
    if (usuario == null && veterinaria == null) {
      _mostrarMensagem('Cadastre um usuário antes de editar o perfil.');
      return;
    }

    var nomeEditado = veterinaria?.nome ?? usuario!.nome;
    final novoNome = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: VetCores.rosaCard,
        title: Text(
          'Mudar Nome de Perfil',
          style: GoogleFonts.comfortaa(
            color: VetCores.marrom,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: TextFormField(
          initialValue: nomeEditado,
          textCapitalization: TextCapitalization.words,
          style: GoogleFonts.comfortaa(
            color: VetCores.marrom,
            fontWeight: FontWeight.bold,
          ),
          onChanged: (value) => nomeEditado = value,
          decoration: InputDecoration(
            labelText: 'Nome:',
            labelStyle: GoogleFonts.comfortaa(
              color: VetCores.marrom,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            style: TextButton.styleFrom(
              foregroundColor: VetCores.marrom,
            ),
            child: Text(
              'Cancelar',
              style: GoogleFonts.comfortaa(
                color: VetCores.marrom,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, nomeEditado),
            style: FilledButton.styleFrom(
              backgroundColor: VetCores.marrom,
              foregroundColor: VetCores.branco,
            ),
            child: Text(
              'Confirmar',
              style: GoogleFonts.comfortaa(
                color: VetCores.branco,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (!mounted || novoNome == null) return;
    final nome = novoNome.trim();
    if (nome.length < 2) {
      _mostrarMensagem('Informe um nome com pelo menos 2 caracteres.');
      return;
    }

    if (veterinaria != null) {
      try {
        await widget.veterinariaRepository!.salvarPersistido(veterinaria.copyWith(nome: nome));
        if (mounted) setState(() {});
      } catch (error) {
        if (mounted) _mostrarMensagem('Não foi possível atualizar os dados: $error');
      }
    } else {
      await _salvarUsuario(usuario!.copyWith(nome: nome));
    }
  }

  Future<void> _editarDataNascimento() async {
    final usuario = _usuarioAtual;
    final veterinaria = _veterinariaAtual;
    if (usuario == null && veterinaria == null) {
      _mostrarMensagem('Cadastre um usuário antes de editar o perfil.');
      return;
    }

    final hoje = DateTime.now();
    final data = await showDatePicker(
      context: context,
      initialDate: veterinaria?.dataNascimento ?? usuario?.dataNascimento ?? DateTime(hoje.year - 18),
      firstDate: DateTime(1900),
      lastDate: hoje,
    );

    if (!mounted || data == null) return;
    if (veterinaria != null) {
      try {
        await widget.veterinariaRepository!.salvarPersistido(veterinaria.copyWith(dataNascimento: data));
        if (mounted) setState(() {});
      } catch (error) {
        if (mounted) _mostrarMensagem('Não foi possível atualizar os dados: $error');
      }
    } else {
      await _salvarUsuario(usuario!.copyWith(dataNascimento: data));
    }
  }

  @override
  Widget build(BuildContext context) {
    final usuario = _usuarioAtual;
    final veterinaria = _veterinariaAtual;
    final fotoPerfilPath = veterinaria?.fotoPerfilPath ?? usuario?.fotoPerfilPath ?? _fotoPerfilPath;
    final dataNascimento = veterinaria?.dataNascimento ?? usuario?.dataNascimento;
    final dataNascimentoFormatada = dataNascimento == null
        ? 'Data de nascimento não cadastrada'
        : '${dataNascimento.day.toString().padLeft(2, '0')}/'
              '${dataNascimento.month.toString().padLeft(2, '0')}/'
              '${dataNascimento.year}';

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool compacto =
            constraints.maxWidth < 500 || constraints.maxHeight < 700;
        final double alturaCabecalho = compacto ? 140 : 160;
        final double alturaIconeNascimento = compacto ? 25 : 30;
        final double tamanhoFonte = compacto ? 18 : 30;
        return SizedBox.expand(
          child: SingleChildScrollView(
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Stack(
                    alignment: Alignment.topCenter,
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: double.infinity,
                        height: alturaCabecalho,
                        decoration: BoxDecoration(
                          color: VetCores.rosaEscuro,
                          borderRadius: BorderRadius.vertical(
                            bottom: Radius.circular(20),
                          ),
                        ),
                        alignment: Alignment.topCenter,
                        padding: const EdgeInsets.only(top: 30),
                        child: Text(
                          'Perfil',
                          style: GoogleFonts.comfortaa(
                            color: VetCores.branco,
                            fontSize: compacto ? 30 : 35,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(
                          top: EtiquetaPerfil.offsetTop,
                        ),
                        child: EtiquetaPerfil(
                          nome: veterinaria?.nome ?? usuario?.nome ?? 'Nome não cadastrado',
                          fotoPerfilPath: fotoPerfilPath,
                          compacto: compacto,
                          onSelecionarFoto: _selecionarFoto,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: compacto ? 20 : 30),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.cake_outlined,
                      size: alturaIconeNascimento,
                      color: VetCores.marrom,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        dataNascimentoFormatada,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.comfortaa(
                          color: VetCores.marrom,
                          fontSize: tamanhoFonte,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: compacto ? 60 : 100),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Opcao(
                        texto: 'Mudar foto de perfil',
                        compacto: compacto,
                        onTap: _selecionarFoto,
                      ),
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: VetCores.marrom25,
                      ),
                      Opcao(
                        texto: 'Mudar Nome de Perfil',
                        compacto: compacto,
                        onTap: _editarNome,
                      ),
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: VetCores.marrom25,
                      ),
                      Opcao(
                        texto: 'Mudar Data de Nascimento',
                        compacto: compacto,
                        onTap: _editarDataNascimento,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }
}
