import 'package:flutter/material.dart';
import 'package:auto_sos/models/emergencias/cotizacion_model.dart';

class CotizacionCard extends StatelessWidget {
  final Cotizacion cotizacion;
  final bool procesando;
  final VoidCallback? onAceptar;
  final VoidCallback? onRechazar;

  const CotizacionCard({
    super.key,
    required this.cotizacion,
    required this.procesando,
    this.onAceptar,
    this.onRechazar,
  });

  Color get _estadoColor {
    switch (cotizacion.estadoCotizacion) {
      case 'Aceptada':
        return Colors.green;
      case 'Rechazada':
        return Colors.red;
      case 'Expirada':
        return Colors.grey;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Encabezado: ID y estado
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Oferta #${cotizacion.id}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _estadoColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _estadoColor),
                  ),
                  child: Text(
                    cotizacion.estadoCotizacion,
                    style: TextStyle(
                      color: _estadoColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            const Divider(height: 20),

            // Tipo de atención y distancia
            Row(
              children: [
                _InfoChip(
                  icono: cotizacion.tipoAtencion == 'En lugar'
                      ? Icons.location_on
                      : Icons.garage,
                  texto: cotizacion.tipoAtencion,
                  color: Colors.blue,
                ),
                const SizedBox(width: 8),
                _InfoChip(
                  icono: Icons.straighten,
                  texto: '${cotizacion.distanciaKm.toStringAsFixed(1)} km',
                  color: Colors.teal,
                ),
                const SizedBox(width: 8),
                _InfoChip(
                  icono: Icons.access_time,
                  texto: cotizacion.tiempoEstimadoTexto,
                  color: Colors.indigo,
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Servicios incluidos
            if (cotizacion.detalles.isNotEmpty) ...[
              const Text(
                'Servicios incluidos:',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 6),
              ...cotizacion.detalles.map(
                (d) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${d.cantidad}x ${d.servicioNombre ?? 'Servicio #${d.servicieTallerId}'}',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      Text(
                        'Bs. ${d.subtotal.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 16),
            ],

            // Costo total
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Bs. ${cotizacion.costoTotal.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ],
            ),

            // Botones (solo si está pendiente)
            if (cotizacion.esPendiente) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: procesando ? null : onRechazar,
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Rechazar'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: procesando ? null : onAceptar,
                      icon: procesando
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check, size: 18),
                      label: const Text('Aceptar'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icono;
  final String texto;
  final Color color;

  const _InfoChip({
    required this.icono,
    required this.texto,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            texto,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
