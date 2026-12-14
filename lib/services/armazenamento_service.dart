import 'package:permission_handler/permission_handler.dart';

import 'dispositivo_service.dart';

class ArmazenamentoService {
  ArmazenamentoService({this.dispositivo = const DispositivoService()});

  final DispositivoService dispositivo;

  // O Android 13 trocou a permissão de armazenamento por uma só de áudio.
  // A que não vale naquela versão nunca pode ser concedida.
  late final Future<Permission> _permissao = dispositivo.versaoAndroid().then(
    (versao) => versao >= 33 ? Permission.audio : Permission.storage,
  );

  Future<bool> solicitarPermissao() async =>
      (await (await _permissao).request()).isGranted;

  Future<bool> verificarPermissao() async => (await _permissao).isGranted;

  // Android 13+: sem esta permissão a notificação de música não aparece
  Future<void> solicitarNotificacoes() async {
    if (await Permission.notification.isGranted) return;
    await Permission.notification.request();
  }
}
