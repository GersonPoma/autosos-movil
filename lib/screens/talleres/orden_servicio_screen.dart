import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart' show StripeException;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:auto_sos/models/talleres/orden_servicio_model.dart';
import 'package:auto_sos/services/cuentas/storage_service.dart';
import 'package:auto_sos/services/pagos/stripe_service.dart';
import 'package:auto_sos/services/talleres/orden_service.dart';
import 'package:auto_sos/services/talleres/tracking_service.dart';
import 'package:auto_sos/widgets/talleres/orden_estado_chip.dart';

class OrdenServicioScreen extends StatefulWidget {
  final int incidenteId;

  const OrdenServicioScreen({super.key, required this.incidenteId});

  @override
  State<OrdenServicioScreen> createState() => _OrdenServicioScreenState();
}

class _OrdenServicioScreenState extends State<OrdenServicioScreen> {
  final OrdenService _ordenService = OrdenService();
  final StorageService _storageService = StorageService();
  final StripeService _stripeService = StripeService();
  final TrackingService _trackingService = TrackingService(StorageService());
  StreamSubscription? _wsSub;
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};
  LatLng? _posicionTaller;
  String _estadoActual = 'En camino';

  OrdenServicio? _orden;
  bool _cargando = true;
  bool _pagando = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _cargar();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _cargar());
    _conectarWS();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _wsSub?.cancel();
    _trackingService.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    final token = await _storageService.getToken();
    if (token == null) return;
    try {
      final orden = await _ordenService.obtenerPorIncidente(
        widget.incidenteId,
        token,
      );
      if (mounted) {
        setState(() {
          _orden = orden;
          _cargando = false;
          if (orden != null) _estadoActual = orden.estado;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _cargando = false);
    }
  }

  String _formatearTiempo(String tiempo) {
    final partes = tiempo.split(':');
    if (partes.length == 3) {
      final horas = int.tryParse(partes[0]) ?? 0;
      final minutos = int.tryParse(partes[1]) ?? 0;
      if (horas > 0) return '$horas h $minutos min';
      if (minutos > 0) return '$minutos min';
      return 'Menos de 1 min';
    }
    return tiempo;
  }

  Future<void> _conectarWS() async {
    debugPrint('[WS] Intentando conectar incidente ${widget.incidenteId}');
    await _trackingService.conectar(widget.incidenteId);
    debugPrint('[WS] Suscrito a eventos');
    _wsSub = _trackingService.eventos.listen((e) {
      debugPrint('[WS] Evento recibido: $e');
      _manejarEvento(e);
    });
  }

  void _manejarEvento(Map<String, dynamic> evento) {
    final tipo = evento['evento'] as String? ?? '';
    final data = evento['data'] as Map<String, dynamic>? ?? {};

    switch (tipo) {
      case 'ubicacion_taller':
        final lat = (data['lat'] as num).toDouble();
        final lon = (data['lon'] as num).toDouble();
        _actualizarPinTaller(LatLng(lat, lon));

      case 'estado_orden_cambiado':
        final nuevoEstado = data['estado'] as String? ?? '';
        if (mounted && nuevoEstado.isNotEmpty) {
          setState(() => _estadoActual = nuevoEstado);
          _mostrarSnack(_mensajeEstado(nuevoEstado));
        }

      case 'transaccion_creada':
        _cargar();
        _mostrarSnack('El taller generó tu orden de pago');

      case 'incidente_cancelado':
        _mostrarSnack('El incidente fue cancelado');
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) Navigator.of(context).pop();
        });
    }
  }

  void _actualizarPinTaller(LatLng pos) {
    if (!mounted) return;
    setState(() {
      _posicionTaller = pos;
      _markers.removeWhere((m) => m.markerId == const MarkerId('taller'));
      _markers.add(Marker(
        markerId: const MarkerId('taller'),
        position: pos,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        infoWindow: const InfoWindow(title: 'Taller en camino'),
      ));
    });
    _mapController?.animateCamera(CameraUpdate.newLatLng(pos));
  }

  String _mensajeEstado(String estado) => switch (estado) {
        'En camino' => 'El técnico está en camino',
        'Diagnosticando' => 'El técnico llegó y está diagnosticando',
        'Reparando' => 'Reparación en proceso',
        'Finalizado' => '¡Servicio finalizado!',
        _ => 'Estado actualizado',
      };

  void _mostrarSnack(String mensaje) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), duration: const Duration(seconds: 4)),
    );
  }

  Widget _construirProgresoEstado() {
    const estados = ['En camino', 'Diagnosticando', 'Reparando', 'Finalizado'];
    const labels = ['En camino', 'Diagnosticando', 'Reparando', 'Finalizado'];
    final actual = estados.indexOf(_estadoActual).clamp(0, 3);

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        children: List.generate(estados.length, (i) {
          final completado = i <= actual;
          final esActual = i == actual;
          return Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    if (i > 0)
                      Expanded(
                        child: Container(
                          height: 2,
                          color: i <= actual ? Colors.blue : Colors.grey[300],
                        ),
                      ),
                    CircleAvatar(
                      radius: 14,
                      backgroundColor:
                          completado ? Colors.blue : Colors.grey[300],
                      child: Icon(
                        completado ? Icons.check : Icons.circle_outlined,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                    if (i < estados.length - 1)
                      Expanded(
                        child: Container(
                          height: 2,
                          color: i < actual ? Colors.blue : Colors.grey[300],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight:
                        esActual ? FontWeight.bold : FontWeight.normal,
                    color: completado ? Colors.blue.shade700 : Colors.grey,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Future<void> _pagar(int transaccionId) async {
    final token = await _storageService.getToken();
    if (token == null || !mounted) return;

    setState(() => _pagando = true);
    try {
      await _stripeService.procesarPago(
        transaccionId: transaccionId,
        token: token,
      );

      if (!mounted) return;
      _timer?.cancel();
      await _storageService.clearUltimaEmergenciaId();

      if (!mounted) return;
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => _DialogoCalificacion(
          ordenId: _orden!.id,
          ordenService: _ordenService,
          storageService: _storageService,
        ),
      );

      if (mounted) Navigator.of(context).pop();
    } on StripeException catch (e) {
      if (!mounted) return;
      final msg = e.error.localizedMessage ?? 'Pago cancelado.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.orange),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al procesar el pago: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _pagando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tu Orden de Servicio'),
        centerTitle: true,
        backgroundColor: Colors.blue.shade600,
        foregroundColor: Colors.white,
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _orden == null
              ? _construirSinOrden()
              : _construirConOrden(),
    );
  }

  Widget _construirSinOrden() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.hourglass_top, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 24),
            const Text(
              'Tu solicitud está siendo procesada...',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Un taller aceptará tu emergencia en breve.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 32),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }

  Widget _construirConOrden() {
    final orden = _orden!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Mapa
          Container(
            height: 220,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: const CameraPosition(
                    target: LatLng(-17.3835, -66.1568),
                    zoom: 13,
                  ),
                  markers: _markers,
                  onMapCreated: (c) => _mapController = c,
                  myLocationEnabled: false,
                  zoomControlsEnabled: false,
                ),
                if (_posicionTaller == null)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black38,
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(color: Colors.white),
                          SizedBox(height: 10),
                          Text(
                            'Esperando ubicación del taller...',
                            style: TextStyle(color: Colors.white, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Progreso de estados
          _construirProgresoEstado(),

          const SizedBox(height: 16),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade400, Colors.blue.shade700],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              children: [
                Icon(Icons.car_repair, size: 56, color: Colors.white),
                SizedBox(height: 12),
                Text(
                  '¡Taller en camino!',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          const Text(
            'Estado actual',
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          OrdenEstadoChip(estado: _estadoActual),

          const SizedBox(height: 24),

          _construirTarjeta(
            icono: Icons.access_time,
            titulo: 'Tiempo estimado de llegada',
            valor: _formatearTiempo(orden.tiempoEstimadoLlegada),
            color: Colors.blue,
          ),

          const SizedBox(height: 12),

          _construirTarjeta(
            icono: Icons.confirmation_number,
            titulo: 'Número de orden',
            valor: '#${orden.id}',
            color: Colors.grey,
          ),

          if (orden.tieneTransaccion) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _pagando ? null : () => _pagar(orden.transaccionId!),
                icon: const Icon(Icons.payment),
                label: const Text('Pagar'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],

          const SizedBox(height: 24),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.wifi, size: 14, color: Colors.green[400]),
              const SizedBox(width: 4),
              Text(
                'Actualizando en tiempo real',
                style: TextStyle(fontSize: 12, color: Colors.green[400]),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _construirTarjeta({
    required IconData icono,
    required String titulo,
    required String valor,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icono, color: color, size: 28),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
              Text(
                valor,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DialogoCalificacion extends StatefulWidget {
  final int ordenId;
  final OrdenService ordenService;
  final StorageService storageService;

  const _DialogoCalificacion({
    required this.ordenId,
    required this.ordenService,
    required this.storageService,
  });

  @override
  State<_DialogoCalificacion> createState() => _DialogoCalificacionState();
}

class _DialogoCalificacionState extends State<_DialogoCalificacion> {
  double? _estrellas;
  final _comentarioController = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _comentarioController.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    setState(() => _enviando = true);
    final token = await widget.storageService.getToken();
    if (token != null) {
      final comentario = _comentarioController.text.trim();
      await widget.ordenService.calificar(
        widget.ordenId,
        _estrellas,
        comentario.isEmpty ? null : comentario,
        token,
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Column(
        children: [
          Icon(Icons.check_circle_outline, color: Colors.green, size: 52),
          SizedBox(height: 8),
          Text(
            '¡Pago exitoso!',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 4),
          Text(
            '¿Cómo fue tu experiencia?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.normal,
              color: Colors.grey,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(5, (i) {
                  return GestureDetector(
                    onTap: () =>
                        setState(() => _estrellas = (i + 1).toDouble()),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(
                        i < (_estrellas ?? 0)
                            ? Icons.star
                            : Icons.star_border,
                        color: Colors.amber,
                        size: 40,
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _comentarioController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Comentario (opcional)',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.all(12),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _enviando ? null : () => Navigator.of(context).pop(),
          child: const Text('Omitir'),
        ),
        ElevatedButton(
          onPressed: (_enviando || _estrellas == null) ? null : _enviar,
          child: _enviando
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Calificar'),
        ),
      ],
    );
  }
}
