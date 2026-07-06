import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

enum _Estado { sinAudio, grabando, conAudio }

class GrabadorWidget extends StatefulWidget {
  final void Function(String path) onAudioListo;
  final VoidCallback onAudioBorrado;

  const GrabadorWidget({
    super.key,
    required this.onAudioListo,
    required this.onAudioBorrado,
  });

  @override
  State<GrabadorWidget> createState() => _GrabadorWidgetState();
}

class _GrabadorWidgetState extends State<GrabadorWidget> {
  final _recorder = AudioRecorder();
  final _player = AudioPlayer();

  _Estado _estado = _Estado.sinAudio;
  String? _audioPath;
  Duration _duracion = Duration.zero;
  bool _reproduciendo = false;
  bool _pulso = true;
  Timer? _timerGrabacion;
  Timer? _timerPulso;

  @override
  void initState() {
    super.initState();
    _player.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _reproduciendo = state == PlayerState.playing);
    });
  }

  @override
  void dispose() {
    _timerGrabacion?.cancel();
    _timerPulso?.cancel();
    _recorder.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<void> _iniciarGrabacion() async {
    final hasPermission = await _recorder.hasPermission();
    if (!hasPermission) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permiso de micrófono denegado')),
        );
      }
      return;
    }

    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/reporte_${DateTime.now().millisecondsSinceEpoch}.m4a';

    await _recorder.start(const RecordConfig(), path: path);

    _duracion = Duration.zero;
    _timerGrabacion = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _duracion += const Duration(seconds: 1));
    });
    _timerPulso = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted) setState(() => _pulso = !_pulso);
    });

    setState(() {
      _estado = _Estado.grabando;
      _audioPath = path;
    });
  }

  Future<void> _detenerGrabacion() async {
    _timerGrabacion?.cancel();
    _timerPulso?.cancel();
    final path = await _recorder.stop();
    final finalPath = path ?? _audioPath;
    setState(() {
      _estado = _Estado.conAudio;
      if (finalPath != null) _audioPath = finalPath;
    });
    if (_audioPath != null) widget.onAudioListo(_audioPath!);
  }

  Future<void> _toggleReproduccion() async {
    if (_reproduciendo) {
      await _player.pause();
    } else {
      await _player.play(DeviceFileSource(_audioPath!));
    }
  }

  void _borrar() {
    _timerGrabacion?.cancel();
    _timerPulso?.cancel();
    _player.stop();
    if (_audioPath != null) {
      try {
        File(_audioPath!).deleteSync();
      } catch (_) {}
    }
    setState(() {
      _estado = _Estado.sinAudio;
      _audioPath = null;
      _duracion = Duration.zero;
      _reproduciendo = false;
    });
    widget.onAudioBorrado();
  }

  String _formatDuracion(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return switch (_estado) {
      _Estado.sinAudio => _construirSinAudio(),
      _Estado.grabando => _construirGrabando(),
      _Estado.conAudio => _construirConAudio(),
    };
  }

  Widget _construirSinAudio() {
    return Column(
      children: [
        GestureDetector(
          onTap: _iniciarGrabacion,
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: Colors.red.shade600,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.red.withValues(alpha: 0.4),
                  blurRadius: 20,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: const Icon(Icons.mic, color: Colors.white, size: 48),
          ),
        ),
        const SizedBox(height: 12),
        const Text('Toca para grabar', style: TextStyle(color: Colors.grey)),
      ],
    );
  }

  Widget _construirGrabando() {
    return Column(
      children: [
        AnimatedOpacity(
          opacity: _pulso ? 1.0 : 0.4,
          duration: const Duration(milliseconds: 450),
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: Colors.red.shade700,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.mic, color: Colors.white, size: 48),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _formatDuracion(_duracion),
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.red,
          ),
        ),
        const SizedBox(height: 4),
        const Text('Grabando...', style: TextStyle(color: Colors.grey)),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _detenerGrabacion,
          icon: const Icon(Icons.stop),
          label: const Text('Detener'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _construirConAudio() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              _reproduciendo ? Icons.pause_circle : Icons.play_circle,
              color: Colors.blue,
              size: 42,
            ),
            onPressed: _toggleReproduccion,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Audio listo',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  _formatDuracion(_duracion),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            tooltip: 'Borrar y grabar de nuevo',
            onPressed: _borrar,
          ),
        ],
      ),
    );
  }
}
