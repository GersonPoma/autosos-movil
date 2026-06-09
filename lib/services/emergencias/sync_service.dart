import 'dart:async';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:auto_sos/models/emergencias/emergencia_offline.dart';
import 'package:auto_sos/services/emergencias/incidente_service.dart';
import 'package:auto_sos/services/emergencias/evidencia_service.dart';
import 'package:auto_sos/services/emergencias/offline_queue_service.dart';
import 'package:auto_sos/services/ia/procesamiento_ia_service.dart';

class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  final _queue = OfflineQueueService();
  final _incidenteService = IncidenteService();
  final _evidenciaService = EvidenciaService();
  final _iaService = ProcesamientoIaService();

  StreamSubscription<List<ConnectivityResult>>? _sub;
  bool _sincronizando = false;

  // Emite la cantidad de emergencias que se acaban de sincronizar
  final _eventosController = StreamController<int>.broadcast();
  Stream<int> get pendientesSincronizados => _eventosController.stream;

  void inicializar() {
    // Intenta sincronizar al arranque (pueden quedar pendientes de sesiones anteriores)
    Future.delayed(const Duration(seconds: 3), sincronizarPendientes);

    _sub = Connectivity().onConnectivityChanged.listen((results) {
      if (results.any((r) => r != ConnectivityResult.none)) {
        sincronizarPendientes();
      }
    });
  }

  Future<void> sincronizarPendientes() async {
    if (_sincronizando) return;
    _sincronizando = true;
    int enviados = 0;
    try {
      final pendientes = await _queue.obtenerPendientes();
      for (final em in pendientes) {
        if (await _sincronizarUna(em)) enviados++;
      }
    } finally {
      _sincronizando = false;
      if (enviados > 0) _eventosController.add(enviados);
    }
  }

  Future<bool> _sincronizarUna(EmergenciaOffline em) async {
    try {
      // Paso 1: crear incidente (idempotente — si ya fue creado, se saltea)
      int incidenteId = em.incidenteId ?? 0;
      if (incidenteId == 0) {
        final incidente = await _incidenteService.enviarEmergenciaActual(
          latitud: em.latitud,
          longitud: em.longitud,
          usuarioId: em.usuarioId,
          token: em.token,
        );
        if (incidente.id == null) throw Exception('No se obtuvo ID del incidente');
        incidenteId = incidente.id!;
        await _queue.actualizarIncidenteId(em.id!, incidenteId);
      }

      // Paso 2: subir evidencias
      final urlsFotos = <String>[];
      for (final path in em.fotosPaths) {
        final file = File(path);
        if (!await file.exists()) continue;
        final ev = await _evidenciaService.subirYRegistrar(
          archivo: file,
          tipo: 'Foto',
          incidenteId: incidenteId,
          token: em.token,
        );
        if (ev.url != null) urlsFotos.add(ev.url!);
      }

      String? urlAudio;
      final audioFile = File(em.audioPath);
      if (await audioFile.exists()) {
        final ev = await _evidenciaService.subirYRegistrar(
          archivo: audioFile,
          tipo: 'Audio',
          incidenteId: incidenteId,
          token: em.token,
        );
        urlAudio = ev.url;
      }

      // Paso 3: procesamiento IA (best-effort, no bloquea el registro)
      if (urlsFotos.isNotEmpty && urlAudio != null) {
        try {
          await _iaService.procesarEvidencia(
            incidenteId: incidenteId,
            urlAudio: urlAudio,
            urlsFotos: urlsFotos,
            token: em.token,
          );
        } catch (e) {
          debugPrint('[Sync] IA falló (emergencia igual registrada): $e');
        }
      }

      await _queue.marcarSincronizada(em.id!);
      _limpiarArchivos(em);
      return true;
    } catch (e) {
      debugPrint('[Sync] Error sincronizando emergencia ${em.id}: $e');
      await _queue.marcarError(em.id!, e.toString());
      return false;
    }
  }

  void _limpiarArchivos(EmergenciaOffline em) {
    for (final path in em.fotosPaths) {
      try {
        File(path).deleteSync();
      } catch (_) {}
    }
    try {
      File(em.audioPath).deleteSync();
    } catch (_) {}
  }

  Future<int> contarPendientes() => _queue.contarPendientes();

  void dispose() {
    _sub?.cancel();
    _eventosController.close();
  }
}
