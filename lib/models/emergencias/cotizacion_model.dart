class DetalleCotizacion {
  final int id;
  final int servicieTallerId;
  final String? servicioNombre;
  final int cantidad;
  final double precioUnitario;
  final double subtotal;

  DetalleCotizacion({
    required this.id,
    required this.servicieTallerId,
    this.servicioNombre,
    required this.cantidad,
    required this.precioUnitario,
    required this.subtotal,
  });

  factory DetalleCotizacion.fromJson(Map<String, dynamic> json) {
    return DetalleCotizacion(
      id: json['id'] as int,
      servicieTallerId: json['servicio_taller_id'] as int,
      servicioNombre: json['servicio_nombre'] as String?,
      cantidad: json['cantidad'] as int,
      precioUnitario: (json['precio_unitario'] as num).toDouble(),
      subtotal: (json['subtotal'] as num).toDouble(),
    );
  }
}

class Cotizacion {
  final int id;
  final String estadoCotizacion;
  final String tipoAtencion;
  final double distanciaKm;
  final int tiempoEstimadoLlegadaSegundos;
  final double costoTotal;
  final String fechaEmision;
  final String fechaValidez;
  final int asignacionCandidatoId;
  final List<DetalleCotizacion> detalles;

  Cotizacion({
    required this.id,
    required this.estadoCotizacion,
    required this.tipoAtencion,
    required this.distanciaKm,
    required this.tiempoEstimadoLlegadaSegundos,
    required this.costoTotal,
    required this.fechaEmision,
    required this.fechaValidez,
    required this.asignacionCandidatoId,
    required this.detalles,
  });

  bool get esPendiente => estadoCotizacion == 'Pendiente';

  String get tiempoEstimadoTexto {
    final minutos = tiempoEstimadoLlegadaSegundos ~/ 60;
    if (minutos < 60) return '$minutos min';
    final horas = minutos ~/ 60;
    final mins = minutos % 60;
    return mins > 0 ? '$horas h $mins min' : '$horas h';
  }

  factory Cotizacion.fromJson(Map<String, dynamic> json) {
    return Cotizacion(
      id: json['id'] as int,
      estadoCotizacion: json['estado_cotizacion'] as String,
      tipoAtencion: json['tipo_atencion'] as String,
      distanciaKm: (json['distancia_km'] as num).toDouble(),
      tiempoEstimadoLlegadaSegundos: json['tiempo_estimado_llegada'] as int,
      costoTotal: (json['costo_total'] as num).toDouble(),
      fechaEmision: json['fecha_emision'] as String,
      fechaValidez: json['fecha_validez'] as String,
      asignacionCandidatoId: json['asignacion_candidato_id'] as int,
      detalles: (json['detalles'] as List<dynamic>? ?? [])
          .map((d) => DetalleCotizacion.fromJson(d as Map<String, dynamic>))
          .toList(),
    );
  }
}
