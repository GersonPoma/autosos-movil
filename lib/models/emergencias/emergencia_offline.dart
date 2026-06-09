import 'dart:convert';

class EmergenciaOffline {
  final int? id;
  final double latitud;
  final double longitud;
  final int usuarioId;
  final String token;
  final List<String> fotosPaths;
  final String audioPath;
  final String createdAt;
  final int? incidenteId;
  final bool synced;
  final String? error;

  EmergenciaOffline({
    this.id,
    required this.latitud,
    required this.longitud,
    required this.usuarioId,
    required this.token,
    required this.fotosPaths,
    required this.audioPath,
    required this.createdAt,
    this.incidenteId,
    this.synced = false,
    this.error,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'latitud': latitud,
        'longitud': longitud,
        'usuario_id': usuarioId,
        'token': token,
        'fotos_paths': jsonEncode(fotosPaths),
        'audio_path': audioPath,
        'created_at': createdAt,
        'incidente_id': incidenteId,
        'synced': synced ? 1 : 0,
        'error': error,
      };

  factory EmergenciaOffline.fromMap(Map<String, dynamic> map) =>
      EmergenciaOffline(
        id: map['id'] as int?,
        latitud: (map['latitud'] as num).toDouble(),
        longitud: (map['longitud'] as num).toDouble(),
        usuarioId: map['usuario_id'] as int,
        token: map['token'] as String,
        fotosPaths: List<String>.from(
          jsonDecode(map['fotos_paths'] as String) as List,
        ),
        audioPath: map['audio_path'] as String,
        createdAt: map['created_at'] as String,
        incidenteId: map['incidente_id'] as int?,
        synced: (map['synced'] as int) == 1,
        error: map['error'] as String?,
      );

  EmergenciaOffline copyWith({
    int? id,
    int? incidenteId,
    bool? synced,
    String? error,
  }) =>
      EmergenciaOffline(
        id: id ?? this.id,
        latitud: latitud,
        longitud: longitud,
        usuarioId: usuarioId,
        token: token,
        fotosPaths: fotosPaths,
        audioPath: audioPath,
        createdAt: createdAt,
        incidenteId: incidenteId ?? this.incidenteId,
        synced: synced ?? this.synced,
        error: error ?? this.error,
      );
}
