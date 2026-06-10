import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;
import '../../core/config.dart';
import '../../models/analitica/reporte_voz_model.dart';

class ReporteVozService {
  final _dio = Dio();

  Future<ReporteVozRespuesta> analizar({
    required String urlAudio,
    required String token,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/analitica/reporte-voz/cliente');
    final response = await http.post(
      url,
      headers: ApiConfig.getAuthHeaders(token),
      body: jsonEncode({'url_audio': urlAudio}),
    );
    if (response.statusCode == 200) {
      return ReporteVozRespuesta.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    throw Exception('Error ${response.statusCode}: ${response.body}');
  }

  Future<Uint8List> descargar({
    required String titulo,
    required String transcripcion,
    required Map<String, dynamic> datos,
    required String formato,
    required String fechaInicio,
    required String fechaFin,
    required String token,
  }) async {
    final response = await _dio.post(
      '${ApiConfig.baseUrl}/analitica/reporte-voz/exportar',
      data: {
        'titulo': titulo,
        'transcripcion': transcripcion,
        'datos': datos,
        'formato': formato,
        'fecha_inicio': fechaInicio,
        'fecha_fin': fechaFin,
      },
      options: Options(
        headers: ApiConfig.getAuthHeaders(token),
        responseType: ResponseType.bytes,
      ),
    );
    return Uint8List.fromList(response.data as List<int>);
  }
}
