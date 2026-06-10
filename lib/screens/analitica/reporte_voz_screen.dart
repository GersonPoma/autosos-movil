import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../models/analitica/reporte_voz_model.dart';
import '../../services/analitica/cloudinary_analitica_service.dart';
import '../../services/analitica/reporte_voz_service.dart';
import '../../widgets/analitica/grabador_widget.dart';
import '../../widgets/analitica/datos_reporte_widget.dart';

class ReporteVozScreen extends StatefulWidget {
  final String token;
  const ReporteVozScreen({super.key, required this.token});

  @override
  State<ReporteVozScreen> createState() => _ReporteVozScreenState();
}

class _ReporteVozScreenState extends State<ReporteVozScreen> {
  final _cloudinary = CloudinaryAnaliticaService();
  final _servicio = ReporteVozService();

  String? _audioPath;
  bool _enviando = false;
  String _mensajeEnvio = '';
  ReporteVozRespuesta? _resultado;
  bool _descargando = false;

  Future<void> _enviar() async {
    if (_audioPath == null) return;
    setState(() {
      _enviando = true;
      _mensajeEnvio = 'Subiendo audio...';
    });
    try {
      final urlAudio = await _cloudinary.subirAudio(File(_audioPath!));
      if (urlAudio == null) throw Exception('No se pudo subir el audio a Cloudinary');

      if (mounted) setState(() => _mensajeEnvio = 'Analizando tu consulta...');

      final resultado = await _servicio.analizar(
        urlAudio: urlAudio,
        token: widget.token,
      );
      if (mounted) setState(() => _resultado = resultado);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _descargar(String formato) async {
    if (_resultado == null) return;
    setState(() => _descargando = true);
    try {
      final Uint8List bytes = await _servicio.descargar(
        titulo: 'Reporte Cliente',
        transcripcion: _resultado!.transcripcion,
        datos: _resultado!.datos.toJson(),
        formato: formato,
        fechaInicio: _resultado!.fechaInicio,
        fechaFin: _resultado!.fechaFin,
        token: widget.token,
      );
      final dir = await getApplicationDocumentsDirectory();
      final ext = formato == 'pdf' ? 'pdf' : 'xlsx';
      final ts = DateTime.now().millisecondsSinceEpoch;
      final file = File('${dir.path}/reporte_autosos_$ts.$ext');
      await file.writeAsBytes(bytes);
      await OpenFilex.open(file.path);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al descargar: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _descargando = false);
    }
  }

  void _reiniciar() {
    setState(() {
      _audioPath = null;
      _resultado = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reporte por Voz'),
        centerTitle: true,
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        actions: [
          if (_resultado != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Nuevo reporte',
              onPressed: _reiniciar,
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: _enviando
              ? _construirCargando()
              : _resultado != null
                  ? _construirResultado()
                  : _construirGrabador(),
        ),
      ),
    );
  }

  Widget _construirCargando() {
    return SizedBox(
      height: 320,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 20),
            Text(
              _mensajeEnvio,
              style: const TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirGrabador() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.indigo.shade400, Colors.indigo.shade700],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Column(
            children: [
              Icon(Icons.mic, color: Colors.white, size: 32),
              SizedBox(height: 8),
              Text(
                'Reporte por Voz',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Pregunta sobre tus emergencias,\ngastos o talleres usando tu voz',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: 48),
        GrabadorWidget(
          onAudioListo: (path) => setState(() => _audioPath = path),
          onAudioBorrado: () => setState(() => _audioPath = null),
        ),
        const SizedBox(height: 36),
        if (_audioPath != null)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _enviar,
              icon: const Icon(Icons.send),
              label: const Text('Enviar consulta'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                textStyle: const TextStyle(fontSize: 16),
              ),
            ),
          ),
      ],
    );
  }

  Widget _construirResultado() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DatosReporteWidget(reporte: _resultado!),
        const SizedBox(height: 28),
        const Text(
          'Descargar reporte',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _descargando ? null : () => _descargar('pdf'),
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('PDF'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade600,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _descargando ? null : () => _descargar('excel'),
                icon: const Icon(Icons.table_chart),
                label: const Text('Excel'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade600,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
        if (_descargando) ...[
          const SizedBox(height: 16),
          const Center(child: CircularProgressIndicator()),
        ],
      ],
    );
  }
}
