class OrdenServicio {
  final int id;
  final String fechaHora;
  final int tiempoEstimadoLlegadaSegundos;
  final String tiempoEstimadoLlegada;
  final String estado;
  final int? cotizacionId;
  final bool tieneTransaccion;
  final int? transaccionId;
  final String? fechaHoraLlegada;
  final String? fechaHoraFin;
  final double? estrellas;
  final String? comentario;

  OrdenServicio({
    required this.id,
    required this.fechaHora,
    required this.tiempoEstimadoLlegadaSegundos,
    required this.tiempoEstimadoLlegada,
    required this.estado,
    this.cotizacionId,
    required this.tieneTransaccion,
    this.transaccionId,
    this.fechaHoraLlegada,
    this.fechaHoraFin,
    this.estrellas,
    this.comentario,
  });

  factory OrdenServicio.fromJson(Map<String, dynamic> json) {
    return OrdenServicio(
      id: json['id'] as int,
      fechaHora: json['fecha_hora'] as String,
      tiempoEstimadoLlegadaSegundos:
          json['tiempo_estimado_llegada_segundos'] as int,
      tiempoEstimadoLlegada: json['tiempo_estimado_llegada'] as String,
      estado: json['estado'] as String,
      cotizacionId: json['cotizacion_id'] as int?,
      tieneTransaccion: json['tiene_transaccion'] as bool? ?? false,
      transaccionId: json['transaccion_id'] as int?,
      fechaHoraLlegada: json['fecha_hora_llegada'] as String?,
      fechaHoraFin: json['fecha_hora_fin'] as String?,
      estrellas: (json['estrellas'] as num?)?.toDouble(),
      comentario: json['comentario'] as String?,
    );
  }
}
