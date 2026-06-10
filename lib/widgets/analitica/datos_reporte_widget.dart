import 'package:flutter/material.dart';
import '../../models/analitica/reporte_voz_model.dart';

class DatosReporteWidget extends StatelessWidget {
  final ReporteVozRespuesta reporte;
  const DatosReporteWidget({super.key, required this.reporte});

  @override
  Widget build(BuildContext context) {
    final datos = reporte.datos;
    final cards = <Widget>[];

    if (datos.totalIncidentes != null) {
      cards.add(_MetricaCard(
        icono: Icons.report,
        titulo: 'Total incidentes',
        valor: '${datos.totalIncidentes}',
        color: Colors.blue,
      ));
    }
    if (datos.incidentesActivos != null) {
      cards.add(_MetricaCard(
        icono: Icons.warning_amber,
        titulo: 'Incidentes activos',
        valor: '${datos.incidentesActivos}',
        color: Colors.orange,
      ));
    }
    if (datos.totalGastado != null) {
      cards.add(_MetricaCard(
        icono: Icons.payments,
        titulo: 'Total gastado',
        valor: 'Bs. ${datos.totalGastado!.toStringAsFixed(2)}',
        color: Colors.red,
      ));
    }
    if (datos.gastoPeriodo != null) {
      cards.add(_MetricaCard(
        icono: Icons.show_chart,
        titulo: 'Gasto en período',
        valor: 'Bs. ${datos.gastoPeriodo!.toStringAsFixed(2)}',
        color: Colors.teal,
      ));
    }
    if (datos.tallerMasUsado != null) {
      cards.add(_MetricaCard(
        icono: Icons.build,
        titulo: 'Taller más usado',
        valor: '${datos.tallerMasUsado!.nombre}\n${datos.tallerMasUsado!.veces} veces',
        color: Colors.purple,
      ));
    }
    if (datos.vehiculo != null) {
      cards.add(_MetricaCard(
        icono: Icons.directions_car,
        titulo: 'Vehículo',
        valor: '${datos.vehiculo!.placa}\n${datos.vehiculo!.modelo}',
        color: Colors.indigo,
      ));
    }
    if (datos.ultimoIncidente != null) {
      cards.add(_MetricaCard(
        icono: Icons.history,
        titulo: 'Último incidente',
        valor: '${datos.ultimoIncidente!.fecha}\n${datos.ultimoIncidente!.estado}',
        color: Colors.brown,
      ));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.blue.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.record_voice_over,
                      color: Colors.blue.shade700, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Tu consulta',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade700),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '"${reporte.transcripcion}"',
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 8),
              Text(
                'Período: ${reporte.fechaInicio} → ${reporte.fechaFin}',
                style: TextStyle(fontSize: 12, color: Colors.blue.shade600),
              ),
            ],
          ),
        ),
        if (cards.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'Resultados',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.35,
            children: cards,
          ),
        ],
        if (datos.incidentesPorCategoria != null &&
            datos.incidentesPorCategoria!.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'Por categoría',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          ...datos.incidentesPorCategoria!.entries.map((e) => _BarraCategoria(
                categoria: e.key,
                cantidad: e.value,
                maximo: datos.incidentesPorCategoria!.values
                    .fold(0, (a, b) => a > b ? a : b),
              )),
        ],
      ],
    );
  }
}

class _MetricaCard extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String valor;
  final Color color;

  const _MetricaCard({
    required this.icono,
    required this.titulo,
    required this.valor,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icono, color: color, size: 22),
          const SizedBox(height: 6),
          Text(
            titulo,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 2),
          Text(
            valor,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _BarraCategoria extends StatelessWidget {
  final String categoria;
  final int cantidad;
  final int maximo;

  const _BarraCategoria({
    required this.categoria,
    required this.cantidad,
    required this.maximo,
  });

  @override
  Widget build(BuildContext context) {
    final pct = maximo > 0 ? cantidad / maximo : 0.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              categoria,
              style: const TextStyle(fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 14,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(Colors.blue.shade400),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$cantidad',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
