class UltimoIncidente {
  final String fecha;
  final String estado;

  UltimoIncidente({required this.fecha, required this.estado});

  factory UltimoIncidente.fromJson(Map<String, dynamic> j) =>
      UltimoIncidente(fecha: j['fecha'] as String, estado: j['estado'] as String);

  Map<String, dynamic> toJson() => {'fecha': fecha, 'estado': estado};
}

class TallerMasUsado {
  final String nombre;
  final int veces;

  TallerMasUsado({required this.nombre, required this.veces});

  factory TallerMasUsado.fromJson(Map<String, dynamic> j) =>
      TallerMasUsado(nombre: j['nombre'] as String, veces: j['veces'] as int);

  Map<String, dynamic> toJson() => {'nombre': nombre, 'veces': veces};
}

class VehiculoInfo {
  final String placa;
  final String modelo;

  VehiculoInfo({required this.placa, required this.modelo});

  factory VehiculoInfo.fromJson(Map<String, dynamic> j) =>
      VehiculoInfo(placa: j['placa'] as String, modelo: j['modelo'] as String);

  Map<String, dynamic> toJson() => {'placa': placa, 'modelo': modelo};
}

class DatosReporte {
  final int? totalIncidentes;
  final int? incidentesActivos;
  final UltimoIncidente? ultimoIncidente;
  final double? totalGastado;
  final double? gastoPeriodo;
  final TallerMasUsado? tallerMasUsado;
  final VehiculoInfo? vehiculo;
  final Map<String, int>? incidentesPorCategoria;

  DatosReporte({
    this.totalIncidentes,
    this.incidentesActivos,
    this.ultimoIncidente,
    this.totalGastado,
    this.gastoPeriodo,
    this.tallerMasUsado,
    this.vehiculo,
    this.incidentesPorCategoria,
  });

  factory DatosReporte.fromJson(Map<String, dynamic> j) => DatosReporte(
        totalIncidentes: j['total_incidentes'] as int?,
        incidentesActivos: j['incidentes_activos'] as int?,
        ultimoIncidente: j['ultimo_incidente'] != null
            ? UltimoIncidente.fromJson(j['ultimo_incidente'] as Map<String, dynamic>)
            : null,
        totalGastado: (j['total_gastado'] as num?)?.toDouble(),
        gastoPeriodo: (j['gasto_periodo'] as num?)?.toDouble(),
        tallerMasUsado: j['taller_mas_usado'] != null
            ? TallerMasUsado.fromJson(j['taller_mas_usado'] as Map<String, dynamic>)
            : null,
        vehiculo: j['vehiculo'] != null
            ? VehiculoInfo.fromJson(j['vehiculo'] as Map<String, dynamic>)
            : null,
        incidentesPorCategoria: j['incidentes_por_categoria'] != null
            ? Map<String, int>.from(j['incidentes_por_categoria'] as Map)
            : null,
      );

  Map<String, dynamic> toJson() => {
        if (totalIncidentes != null) 'total_incidentes': totalIncidentes,
        if (incidentesActivos != null) 'incidentes_activos': incidentesActivos,
        if (ultimoIncidente != null) 'ultimo_incidente': ultimoIncidente!.toJson(),
        if (totalGastado != null) 'total_gastado': totalGastado,
        if (gastoPeriodo != null) 'gasto_periodo': gastoPeriodo,
        if (tallerMasUsado != null) 'taller_mas_usado': tallerMasUsado!.toJson(),
        if (vehiculo != null) 'vehiculo': vehiculo!.toJson(),
        if (incidentesPorCategoria != null)
          'incidentes_por_categoria': incidentesPorCategoria,
      };
}

class ReporteVozRespuesta {
  final String transcripcion;
  final String fechaInicio;
  final String fechaFin;
  final DatosReporte datos;

  ReporteVozRespuesta({
    required this.transcripcion,
    required this.fechaInicio,
    required this.fechaFin,
    required this.datos,
  });

  factory ReporteVozRespuesta.fromJson(Map<String, dynamic> j) =>
      ReporteVozRespuesta(
        transcripcion: j['transcripcion'] as String,
        fechaInicio: j['fecha_inicio'] as String,
        fechaFin: j['fecha_fin'] as String,
        datos: DatosReporte.fromJson(j['datos'] as Map<String, dynamic>),
      );
}
