import 'dart:async';
import 'package:flutter/material.dart';

import '../../main.dart' show navigatorKey;
import '../core/services/fcm_service.dart';
import '../services/cuentas/storage_service.dart';
import '../services/emergencias/incidente_service.dart';
import '../services/emergencias/offline_queue_service.dart';
import '../services/emergencias/sync_service.dart';
import 'analitica/reporte_voz_screen.dart';
import 'emergencias/cotizaciones_screen.dart';
import 'emergencias/enviar_ubicacion_screen.dart';
import 'emergencias/historial_incidentes_screen.dart';
import 'talleres/orden_servicio_screen.dart';

class HomeClienteScreen extends StatefulWidget {
  const HomeClienteScreen({super.key});

  @override
  State<HomeClienteScreen> createState() => _HomeClienteScreenState();
}

class _HomeClienteScreenState extends State<HomeClienteScreen> {
  final _storageService = StorageService();
  String? _rol;
  int _pendientesOffline = 0;
  StreamSubscription<int>? _syncSub;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _cargarPendientes();
    _inicializarFcm();
    _syncSub = SyncService().pendientesSincronizados.listen((enviados) {
      _cargarPendientes();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enviados == 1
                  ? '1 emergencia offline enviada exitosamente.'
                  : '$enviados emergencias offline enviadas exitosamente.',
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _syncSub?.cancel();
    super.dispose();
  }

  Future<void> _cargarPendientes() async {
    final count = await OfflineQueueService().contarPendientes();
    if (mounted) setState(() => _pendientesOffline = count);
  }

  Future<void> _inicializarFcm() async {
    final token = await _storageService.getToken();
    final usuarioId = await _storageService.getIdUsuario();
    if (token == null || usuarioId == null) return;
    await FcmService().inicializar(
      usuarioId: usuarioId,
      token: token,
      navigatorKey: navigatorKey,
    );
  }

  Future<void> _loadUserData() async {
    final rol = await _storageService.getRol();
    if (mounted) setState(() => _rol = rol);
  }

  Future<void> _irAEmergencia() async {
    final token = await _storageService.getToken();
    final usuarioId = await _storageService.getIdUsuario();
    if (!mounted) return;
    if (token == null || usuarioId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesión no válida')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EnviarUbicacionScreen(
          usuarioId: usuarioId,
          token: token,
        ),
      ),
    );
  }

  Future<void> _irAOrdenServicio() async {
    final token = await _storageService.getToken();
    final usuarioId = await _storageService.getIdUsuario();
    if (!mounted) return;
    if (token == null || usuarioId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesión no válida')),
      );
      return;
    }
    final incidente = await IncidenteService().obtenerActivoPorUsuario(
      usuarioId: usuarioId,
      token: token,
    );
    if (!mounted) return;
    if (incidente == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No tienes una emergencia activa.')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrdenServicioScreen(incidenteId: incidente.id!),
      ),
    );
  }

  Future<void> _irAOfertas() async {
    final incidenteId = await _storageService.getUltimaEmergenciaId();
    if (!mounted) return;
    if (incidenteId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No tienes una emergencia activa.')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CotizacionesScreen(incidenteId: incidenteId),
      ),
    );
  }

  Future<void> _irAHistorial() async {
    final token = await _storageService.getToken();
    final usuarioId = await _storageService.getIdUsuario();
    if (!mounted) return;
    if (token == null || usuarioId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesión no válida')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => HistorialIncidentesScreen(
          usuarioId: usuarioId,
          token: token,
        ),
      ),
    );
  }

  Future<void> _irAReporteVoz() async {
    final token = await _storageService.getToken();
    if (!mounted) return;
    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesión no válida')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReporteVozScreen(token: token),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AutoSOS - Cliente'),
        backgroundColor: Colors.blue,
        elevation: 0,
        actions: [
          PopupMenuButton(
            itemBuilder: (ctx) => [
              PopupMenuItem(
                child: const Text('Perfil'),
                onTap: () {},
              ),
              PopupMenuItem(
                child: const Text('Cerrar Sesión'),
                onTap: () async {
                  final navigator = Navigator.of(context);
                  await _storageService.clearSession();
                  navigator.pushReplacementNamed('/login');
                },
              ),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header bienvenida
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blue.shade400, Colors.blue.shade700],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Bienvenido',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Rol: ${_rol?.toUpperCase() ?? "Cargando..."}',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              const Text(
                'Opciones Disponibles',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 20),

              // Grid de opciones
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                children: [
                  _buildOptionCard(
                    icon: Icons.directions_car,
                    label: 'Mi Vehículo',
                    color: Colors.blue,
                    onTap: () => Navigator.of(context).pushNamed(
                      '/gestionar_vehiculo',
                    ),
                  ),
                  _buildOptionCard(
                    icon: Icons.emergency,
                    label: 'Reportar\nEmergencia',
                    color: Colors.red,
                    onTap: _irAEmergencia,
                    badge: _pendientesOffline,
                  ),
                  _buildOptionCard(
                    icon: Icons.build_circle,
                    label: 'Orden de\nServicio',
                    color: Colors.green,
                    onTap: _irAOrdenServicio,
                  ),
                  _buildOptionCard(
                    icon: Icons.history,
                    label: 'Historial',
                    color: Colors.orange,
                    onTap: _irAHistorial,
                  ),
                  _buildOptionCard(
                    icon: Icons.graphic_eq,
                    label: 'Reporte\npor Voz',
                    color: Colors.indigo,
                    onTap: _irAReporteVoz,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Botón Ofertas de Talleres
              _buildOfertasBanner(),

              const SizedBox(height: 24),

              // Sección SOS
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  border: Border.all(color: Colors.red, width: 2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    const Text(
                      'En Caso de Emergencia',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('¡SOS Enviado!'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      },
                      icon: const Icon(Icons.phone),
                      label: const Text('Llamada SOS'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 50),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOfertasBanner() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _irAOfertas,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.purple.shade400, Colors.purple.shade700],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.local_offer,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ofertas de Talleres',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Ver y aceptar cotizaciones recibidas',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.white70,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOptionCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    int badge = 0,
  }) {
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: color.withValues(alpha: 0.3), width: 2),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onTap,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 48, color: color),
                    const SizedBox(height: 12),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (badge > 0)
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$badge',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
