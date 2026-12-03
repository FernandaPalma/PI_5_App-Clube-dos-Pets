import 'dart:typed_data';

import 'package:clube_dos_pets_offline/features/pets/domain/entities/pets_entities.dart';
import 'package:clube_dos_pets_offline/features/pets/domain/usecases/pets_usecases.dart';
import 'package:clube_dos_pets_offline/services/location_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

class PetsState {
  final bool loading;
  final String? erro;
  final Usuario? usuario;
  final List<Lugar> lugares;
  final List<Avaliacao> avaliacoes;
  final List<String> favoritos;

  // Estado da geolocalização
  final bool isLoadingLocation;
  final Position? currentPosition;
  final String? errorMessage;

  const PetsState({
    this.loading = false,
    this.erro,
    this.usuario,
    this.lugares = const [],
    this.avaliacoes = const [],
    this.favoritos = const [],
    this.isLoadingLocation = false,
    this.currentPosition,
    this.errorMessage,
  });

  double nota(String lugarId) {
    final notasLugar = avaliacoes.where((a) => a.lugarId == lugarId).toList();
    if (notasLugar.isEmpty) return 0.0;
    final soma = notasLugar.fold<double>(0.0, (acc, item) => acc + item.nota);
    return soma / notasLugar.length;
  }

  PetsState copyWith({
    bool? loading,
    String? erro,
    bool clearErro = false,
    Usuario? usuario,
    bool clearUsuario = false,
    List<Lugar>? lugares,
    List<Avaliacao>? avaliacoes,
    List<String>? favoritos,
    bool? isLoadingLocation,
    Position? currentPosition,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return PetsState(
      loading: loading ?? this.loading,
      erro: clearErro ? null : (erro ?? this.erro),
      usuario: clearUsuario ? null : (usuario ?? this.usuario),
      lugares: lugares ?? this.lugares,
      avaliacoes: avaliacoes ?? this.avaliacoes,
      favoritos: favoritos ?? this.favoritos,
      isLoadingLocation: isLoadingLocation ?? this.isLoadingLocation,
      currentPosition: currentPosition ?? this.currentPosition,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class PetsController extends StateNotifier<PetsState> {
  PetsController({
    required this.carregarPets,
    required this.cadastrarUsuario,
    required this.entrar,
    required this.sairUseCase,
    required this.alternarFavorito,
    required this.cadastrarEstabelecimento,
    required this.enviarImagemLugarUseCase,
    required this.avaliarLugar,
    required this.atualizarNomePerfil,
    required this.atualizarFotoPerfil,
    required this.removerFotoPerfil,
    required this.alterarSenhaUseCase,
    required this.alterarTipoContaUseCase,
  }) : super(const PetsState());

  final CarregarPets carregarPets;
  final CadastrarUsuario cadastrarUsuario;
  final Entrar entrar;
  final Sair sairUseCase;
  final AlternarFavorito alternarFavorito;
  final CadastrarLugar cadastrarEstabelecimento;
  final EnviarImagemLugar enviarImagemLugarUseCase;
  final AvaliarLugar avaliarLugar;
  final AtualizarNomePerfil atualizarNomePerfil;
  final AtualizarFotoPerfil atualizarFotoPerfil;
  final RemoverFotoPerfil removerFotoPerfil;
  final AlterarSenha alterarSenhaUseCase;
  final AlterarTipoConta alterarTipoContaUseCase;

  Future<void> carregar() async {
    state = state.copyWith(loading: true, clearErro: true);
    try {
      final resultado = await carregarPets();
      state = state.copyWith(
        loading: false,
        usuario: resultado.usuario,
        clearUsuario: resultado.usuario == null,
        lugares: resultado.lugares,
        avaliacoes: resultado.avaliacoes,
        favoritos: resultado.favoritos,
        clearErro: true,
      );
    } catch (e) {
      state = state.copyWith(
        loading: false,
        erro: 'Não foi possível carregar os dados: $e',
      );
    }
  }

  /// Recarrega os dados (pull to refresh). Em caso de falha mantém a tela atual e propaga o erro.
  Future<void> atualizar() async {
    final r = await carregarPets();
    state = state.copyWith(
      loading: false,
      usuario: r.usuario,
      clearUsuario: r.usuario == null,
      lugares: r.lugares,
      avaliacoes: r.avaliacoes,
      favoritos: r.favoritos,
      clearErro: true,
    );
  }

  Future<void> cadastrar(
    String nome,
    String email,
    String senha, {
    TipoConta tipo = TipoConta.tutor,
  }) async {
    await cadastrarUsuario(nome, email, senha, tipo: tipo);
    await carregar();
  }

  Future<void> alterarTipoConta(TipoConta tipo) async {
    await alterarTipoContaUseCase(state.usuario, tipo);
    await carregar();
  }

  Future<void> login(String email, String senha) async {
    await entrar(email, senha);
    await carregar();
  }

  Future<void> sair() async {
    await sairUseCase();
    await carregar();
  }

  Future<void> atualizarNome(String nome) async {
    await atualizarNomePerfil(state.usuario, nome);
    await carregar();
  }

  Future<void> atualizarFoto(Uint8List bytes, String mimeType) async {
    await atualizarFotoPerfil(state.usuario, bytes, mimeType);
    await carregar();
  }

  Future<void> removerFoto() async {
    await removerFotoPerfil(state.usuario);
    await carregar();
  }

  Future<void> alterarSenha(String senhaAtual, String novaSenha) async {
    await alterarSenhaUseCase(state.usuario, senhaAtual, novaSenha);
  }

  Future<void> favorito(String lugarId) async {
    await alternarFavorito(state.usuario, lugarId);
    await carregar();
  }

  Future<void> cadastrarLugar({
    required String nome,
    required String categoria,
    required String cidade,
    required String descricao,
    required String endereco,
    required String telefone,
  }) async {
    await cadastrarEstabelecimento(
      usuario: state.usuario,
      nome: nome,
      categoria: categoria,
      cidade: cidade,
      descricao: descricao,
      endereco: endereco,
      telefone: telefone,
    );
    await carregar();
  }

  Future<String> enviarImagemLugar(
      String estabelecimentoId, Uint8List bytes, String nomeArquivo) async {
    final url = await enviarImagemLugarUseCase(
      estabelecimentoId: estabelecimentoId,
      bytes: bytes,
      nomeArquivo: nomeArquivo,
    );
    await carregar();
    return url;
  }

  Future<void> avaliar(String id, int nota, String comentario) async {
    await avaliarLugar(
      usuario: state.usuario,
      lugarId: id,
      nota: nota,
      comentario: comentario,
    );
    await carregar();
  }

  /// Obtém a localização atual utilizando o LocationService.
  Future<void> determinePosition() async {
    state = state.copyWith(isLoadingLocation: true, clearErrorMessage: true);

    try {
      final position = await LocationService.obterLocalizacaoAtual();
      state = state.copyWith(
        isLoadingLocation: false,
        currentPosition: position,
        clearErrorMessage: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoadingLocation: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }
}
