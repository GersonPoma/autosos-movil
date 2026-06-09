import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:auto_sos/core/config.dart';
import 'package:auto_sos/services/cuentas/storage_service.dart';

class TrackingService {
  WebSocket? _socket;
  final _ctrl = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get eventos => _ctrl.stream;
  int _intentos = 0;
  static const _maxIntentos = 3;
  final StorageService _storageService;

  TrackingService(this._storageService);

  Future<void> conectar(int incidenteId) async {
    final token = await _storageService.getToken();
    if (token == null) return;

    final wsBase = ApiConfig.baseUrl
        .replaceFirst('https://', 'wss://')
        .replaceFirst('http://', 'ws://');
    final wsUrl = '$wsBase/ws/incidente/$incidenteId?token=$token';

    debugPrint('[WS] URL: $wsUrl');
    try {
      _socket = await WebSocket.connect(wsUrl);
      debugPrint('[WS] Conectado OK');
      _intentos = 0;
      _socket!.listen(
        (data) {
          try {
            _ctrl.add(jsonDecode(data as String) as Map<String, dynamic>);
          } catch (_) {}
        },
        onDone: () {
          if (_intentos < _maxIntentos) {
            _intentos++;
            debugPrint('WS caído. Reintento $_intentos/$_maxIntentos...');
            Future.delayed(
              const Duration(seconds: 3),
              () => conectar(incidenteId),
            );
          }
        },
        onError: (e) => debugPrint('WS error: $e'),
        cancelOnError: false,
      );
    } catch (e) {
      debugPrint('WS no pudo conectar: $e');
      if (_intentos < _maxIntentos) {
        _intentos++;
        Future.delayed(
          const Duration(seconds: 3),
          () => conectar(incidenteId),
        );
      }
    }
  }

  void desconectar() {
    _intentos = _maxIntentos;
    _socket?.close();
    _socket = null;
  }

  void dispose() {
    desconectar();
    _ctrl.close();
  }
}
