import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class ImageKitUploadService {
  ImageKitUploadService(this.supabase);

  final SupabaseClient supabase;

  static const _publicKey = String.fromEnvironment('IMAGEKIT_PUBLIC_KEY');

  Future<String> enviarImagem({
    required String estabelecimentoId,
    required Uint8List bytes,
    required String nomeArquivo,
  }) async {
    if (_publicKey.isEmpty) {
      throw StateError('Chave pública do ImageKit não configurada.');
    }

    if (bytes.isEmpty || bytes.lengthInBytes > 5 * 1024 * 1024) {
      throw StateError('A imagem deve ter até 5 MB.');
    }

    final autorizacao = await supabase.functions.invoke(
      'imagekit-auth',
      body: {'estabelecimentoId': estabelecimentoId},
    );

    final dados = Map<String, dynamic>.from(
      autorizacao.data as Map,
    );

    final requisicao = http.MultipartRequest(
      'POST',
      Uri.parse('https://upload.imagekit.io/api/v1/files/upload'),
    );

    requisicao.fields.addAll({
      'publicKey': _publicKey,
      'token': dados['token'].toString(),
      'expire': dados['expire'].toString(),
      'signature': dados['signature'].toString(),
      'fileName': nomeArquivo,
      'folder': '/estabelecimentos/$estabelecimentoId',
      'useUniqueFileName': 'true',
    });

    requisicao.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: nomeArquivo,
      ),
    );

    final resposta = await http.Response.fromStream(
      await requisicao.send(),
    );

    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      throw StateError('Falha no upload: ${resposta.statusCode}');
    }

    final imagem = jsonDecode(resposta.body) as Map<String, dynamic>;

    final url = imagem['url'] as String?;
    final fileId = imagem['fileId'] as String?;

    if (url == null || fileId == null) {
      throw StateError('Resposta incompleta do ImageKit.');
    }

    final atualizados = await supabase
        .from('estabelecimentos')
        .update({
          'imagem_url': url,
          'imagekit_file_id': fileId,
        })
        .eq('id', estabelecimentoId)
        .select('id');

    if (atualizados.isEmpty) {
      throw StateError(
        'Imagem enviada, mas o estabelecimento não foi atualizado.',
      );
    }

    return url;
  }
}
