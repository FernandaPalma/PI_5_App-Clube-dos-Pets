import 'dart:typed_data';

import '../../domain/entities/pets_entities.dart';
import '../../domain/failures/pets_failures.dart';
import '../../domain/repositories/pets_repository.dart';
import '../datasources/auth_datasource.dart';
import '../datasources/pets_datasource.dart';
import '../models/pets_models.dart';

/// Implementa o contrato do domínio sobre qualquer [AuthDataSource]/[PetsDataSource]
/// (local hoje, Supabase amanhã): converte Model <-> Entity e traduz erros
/// inesperados em [StorageFailure].
class PetsRepositoryImpl implements PetsRepository {
  PetsRepositoryImpl(
      {required AuthDataSource auth, required PetsDataSource pets})
      : _auth = auth,
        _pets = pets;

  final AuthDataSource _auth;
  final PetsDataSource _pets;

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PetsFailure {
      rethrow;
    } catch (e) {
      throw StorageFailure('Falha ao acessar os dados: $e');
    }
  }

  @override
  Future<Usuario?> usuarioAtual() =>
      _guard(() async => (await _auth.usuarioAtual())?.toEntity());

  @override
  Future<Usuario> cadastrar(
    String nome,
    String email,
    String senha, {
    TipoConta tipo = TipoConta.tutor,
  }) =>
      _guard(() async => (await _auth.cadastrar(
              nome: nome, email: email, senha: senha, tipo: tipo))
          .toEntity());

  @override
  Future<Usuario> alterarTipoConta(TipoConta tipo) =>
      _guard(() async => (await _auth.alterarTipoConta(tipo)).toEntity());

  @override
  Future<Usuario> login(String email, String senha) => _guard(
      () async => (await _auth.login(email: email, senha: senha)).toEntity());

  @override
  Future<void> sair() => _guard(_auth.sair);

  @override
  Future<Usuario> atualizarNome(String nome) =>
      _guard(() async => (await _auth.atualizarNome(nome)).toEntity());

  @override
  Future<Usuario> atualizarFoto(Uint8List bytes, String mimeType) => _guard(
      () async => (await _auth.atualizarFoto(bytes: bytes, mimeType: mimeType))
          .toEntity());

  @override
  Future<Usuario> removerFoto() =>
      _guard(() async => (await _auth.removerFoto()).toEntity());

  @override
  Future<void> alterarSenha(String senhaAtual, String novaSenha) => _guard(
      () => _auth.alterarSenha(senhaAtual: senhaAtual, novaSenha: novaSenha));

  @override
  Future<List<Lugar>> lugares() => _guard(
      () async => (await _pets.lugares()).map((m) => m.toEntity()).toList());

  @override
  Future<List<Avaliacao>> avaliacoes() => _guard(
      () async => (await _pets.avaliacoes()).map((m) => m.toEntity()).toList());

  @override
  Future<List<String>> favoritos(String userId) =>
      _guard(() => _pets.favoritos(userId));

  @override
  Future<void> toggleFavorito(String userId, String lugarId) =>
      _guard(() => _pets.toggleFavorito(userId, lugarId));

  @override
  Future<void> addLugar(Lugar lugar) =>
      _guard(() => _pets.addLugar(LugarModel.fromEntity(lugar)));

  @override
  Future<void> avaliar(Avaliacao avaliacao) =>
      _guard(() => _pets.avaliar(AvaliacaoModel.fromEntity(avaliacao)));

  @override
  Future<String> enviarImagemLugar({
    required String estabelecimentoId,
    required Uint8List bytes,
    required String nomeArquivo,
  }) =>
      _guard(() => _pets.enviarImagemLugar(
            estabelecimentoId: estabelecimentoId,
            bytes: bytes,
            nomeArquivo: nomeArquivo,
          ));
}
