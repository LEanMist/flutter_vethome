import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'perfil_foto_service_stub.dart'
    if (dart.library.io) 'perfil_foto_service_io.dart'
    if (dart.library.html) 'perfil_foto_service_web.dart'
    as platform;

const _prefixoFotoSupabase = 'supabase://';
const _bucketFotos = 'vethome-fotos';

Future<String> armazenarFotoPerfil(
  XFile imagem,
  String usuarioId, {
  SupabaseClient? client,
}) => client == null
    ? platform.armazenarFotoPerfil(imagem, usuarioId)
    : _armazenarNoSupabase(imagem, client, usuarioId, 'perfil');

Future<String> armazenarFotoPet(
  XFile imagem,
  String petId, {
  SupabaseClient? client,
}) {
  if (client == null) return platform.armazenarFotoPet(imagem, petId);
  final usuarioId = client.auth.currentUser?.id;
  if (usuarioId == null) throw StateError('É necessário entrar na conta.');
  return _armazenarNoSupabase(imagem, client, usuarioId, 'pets/$petId');
}

Future<String> _armazenarNoSupabase(
  XFile imagem,
  SupabaseClient client,
  String usuarioId,
  String pasta,
) async {
  if (client.auth.currentUser?.id != usuarioId) {
    throw StateError('Não é possível enviar esta foto.');
  }
  final bytes = await imagem.readAsBytes();
  if (bytes.length > 5242880) {
    throw ArgumentError('A foto deve ter no máximo 5 MB.');
  }
  final jpeg = bytes.length >= 3 &&
      bytes[0] == 0xff && bytes[1] == 0xd8 && bytes[2] == 0xff;
  final png = bytes.length >= 8 &&
      bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4e &&
      bytes[3] == 0x47 && bytes[4] == 0x0d && bytes[5] == 0x0a &&
      bytes[6] == 0x1a && bytes[7] == 0x0a;
  final webp = bytes.length >= 12 &&
      bytes[0] == 0x52 && bytes[1] == 0x49 && bytes[2] == 0x46 &&
      bytes[3] == 0x46 && bytes[8] == 0x57 && bytes[9] == 0x45 &&
      bytes[10] == 0x42 && bytes[11] == 0x50;
  if (!jpeg && !png && !webp) {
    throw ArgumentError('Selecione uma foto JPEG, PNG ou WebP.');
  }
  final extensao = jpeg ? 'jpg' : png ? 'png' : 'webp';
  final mime = jpeg ? 'image/jpeg' : png ? 'image/png' : 'image/webp';
  final caminho = '$usuarioId/$pasta/${DateTime.now().microsecondsSinceEpoch}.$extensao';
  await client.storage.from(_bucketFotos).uploadBinary(
    caminho,
    bytes,
    fileOptions: FileOptions(contentType: mime),
  );
  return '$_prefixoFotoSupabase$caminho';
}

Future<void> removerFotoAnterior(String? caminho, SupabaseClient client) async {
  if (caminho == null || !caminho.startsWith(_prefixoFotoSupabase)) return;
  await client.storage.from(_bucketFotos).remove([
    caminho.substring(_prefixoFotoSupabase.length),
  ]);
}

Widget exibirFotoPerfil(String caminho) => caminho.startsWith(_prefixoFotoSupabase)
    ? _FotoSupabase(caminho: caminho.substring(_prefixoFotoSupabase.length))
    : platform.exibirFotoPerfil(caminho);

class _FotoSupabase extends StatefulWidget {
  const _FotoSupabase({required this.caminho});

  final String caminho;

  @override
  State<_FotoSupabase> createState() => _FotoSupabaseState();
}

class _FotoSupabaseState extends State<_FotoSupabase> {
  late Future<String> _url;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void didUpdateWidget(covariant _FotoSupabase oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.caminho != widget.caminho) _carregar();
  }

  void _carregar() {
    _url = Supabase.instance.client.storage
        .from(_bucketFotos).createSignedUrl(widget.caminho, 3600);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
    future: _url,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Tooltip(
          message: 'Não foi possível carregar a foto.',
          child: Icon(Icons.broken_image_outlined),
        );
      }
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      return Image.network(
        snapshot.requireData,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Tooltip(
          message: 'Não foi possível carregar a foto.',
          child: Icon(Icons.broken_image_outlined),
        ),
      );
    },
  );
}

Future<XFile?> selecionarFotoPerfil(BuildContext context) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: VetCores.rosaFundo,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera, color: VetCores.marrom),
            title: const Text('Tirar foto'),
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library, color: VetCores.marrom),
            title: const Text('Escolher da galeria'),
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
  if (source == null || !context.mounted) return null;
  return ImagePicker().pickImage(
    source: source,
    maxWidth: 800,
    imageQuality: 85,
  );
}
