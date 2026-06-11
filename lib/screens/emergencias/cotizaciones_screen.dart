import 'package:flutter/material.dart';
import 'package:auto_sos/models/emergencias/cotizacion_model.dart';
import 'package:auto_sos/services/cuentas/storage_service.dart';
import 'package:auto_sos/services/emergencias/cotizacion_service.dart';
import 'package:auto_sos/widgets/emergencias/cotizacion_card.dart';

class CotizacionesScreen extends StatefulWidget {
  final int incidenteId;

  const CotizacionesScreen({super.key, required this.incidenteId});

  @override
  State<CotizacionesScreen> createState() => _CotizacionesScreenState();
}

class _CotizacionesScreenState extends State<CotizacionesScreen> {
  final _cotizacionService = CotizacionService();
  final _storageService = StorageService();

  List<Cotizacion> _cotizaciones = [];
  bool _cargando = true;
  int? _procesandoId;
  bool _ofertaAceptada = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _cargando = true);
    try {
      final token = await _storageService.getToken();
      if (token == null) return;
      final lista = await _cotizacionService.listarPorIncidente(
        widget.incidenteId,
        token,
      );
      if (mounted) setState(() => _cotizaciones = lista);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar ofertas: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _aceptar(Cotizacion cotizacion) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Aceptar oferta'),
        content: Text(
          '¿Confirmas aceptar esta oferta por Bs. ${cotizacion.costoTotal.toStringAsFixed(2)}?\n\nLas demás ofertas serán canceladas automáticamente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Aceptar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    setState(() => _procesandoId = cotizacion.id);
    try {
      final token = await _storageService.getToken();
      if (token == null) return;
      await _cotizacionService.aceptar(cotizacion.id, token);
      if (!mounted) return;
      setState(() => _ofertaAceptada = true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al aceptar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _procesandoId = null);
    }
  }

  Future<void> _rechazar(Cotizacion cotizacion) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rechazar oferta'),
        content: const Text('¿Estás seguro de rechazar esta oferta?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Rechazar'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    setState(() => _procesandoId = cotizacion.id);
    try {
      final token = await _storageService.getToken();
      if (token == null) return;
      await _cotizacionService.rechazar(cotizacion.id, token);
      if (mounted) await _cargar();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al rechazar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _procesandoId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ofertas de Talleres'),
        centerTitle: true,
        backgroundColor: Colors.purple.shade600,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _cargando ? null : _cargar,
          ),
        ],
      ),
      body: _ofertaAceptada
          ? _construirEsperando()
          : _cargando
              ? const Center(child: CircularProgressIndicator())
              : _cotizaciones.isEmpty
                  ? _construirVacio()
                  : RefreshIndicator(
                  onRefresh: _cargar,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _cotizaciones.length,
                    itemBuilder: (_, i) {
                      final c = _cotizaciones[i];
                      return CotizacionCard(
                        cotizacion: c,
                        procesando: _procesandoId == c.id,
                        onAceptar: () => _aceptar(c),
                        onRechazar: () => _rechazar(c),
                      );
                    },
                  ),
                ),
    );
  }

  Widget _construirEsperando() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.green.shade300, width: 2),
              ),
              child: Icon(Icons.check_circle_outline,
                  size: 52, color: Colors.green.shade600),
            ),
            const SizedBox(height: 24),
            const Text(
              '¡Oferta aceptada!',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'El taller está preparando tu orden.\nRecibirás una notificación cuando esté en camino hacia tu ubicación.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: Colors.grey[600], height: 1.5),
            ),
            const SizedBox(height: 32),
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(
              'Esperando al taller...',
              style: TextStyle(fontSize: 13, color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirVacio() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.hourglass_empty, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 24),
            const Text(
              'Aún no hay ofertas',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Los talleres cercanos están revisando tu solicitud. Vuelve a consultar en unos momentos.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _cargar,
              icon: const Icon(Icons.refresh),
              label: const Text('Actualizar'),
            ),
          ],
        ),
      ),
    );
  }
}
