import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:auto_sos/core/config.dart';
import 'package:auto_sos/models/emergencias/cotizacion_model.dart';

class CotizacionService {
  Future<List<Cotizacion>> listarPorIncidente(
    int incidenteId,
    String token,
  ) async {
    final url = Uri.parse(
      '${ApiConfig.baseUrl}${ApiConfig.cotizacionesPorIncidente}$incidenteId',
    );
    final response = await http.get(url, headers: ApiConfig.getAuthHeaders(token));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data
          .map((e) => Cotizacion.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Error al obtener cotizaciones: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> aceptar(int cotizacionId, String token) async {
    final url = Uri.parse(
      '${ApiConfig.baseUrl}${ApiConfig.cotizacionesBase}$cotizacionId/aceptar',
    );
    final response = await http.post(url, headers: ApiConfig.getAuthHeaders(token));
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Error al aceptar cotización: ${response.statusCode}');
  }

  Future<void> rechazar(int cotizacionId, String token) async {
    final url = Uri.parse(
      '${ApiConfig.baseUrl}${ApiConfig.cotizacionesBase}$cotizacionId/rechazar',
    );
    final response = await http.post(url, headers: ApiConfig.getAuthHeaders(token));
    if (response.statusCode != 200) {
      throw Exception('Error al rechazar cotización: ${response.statusCode}');
    }
  }
}
