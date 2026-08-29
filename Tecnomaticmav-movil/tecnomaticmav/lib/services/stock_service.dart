import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/network/api_client.dart';
import '../models/stock_item_model.dart';
import '../models/movimiento_stock_model.dart';

class StockService {
  // GET /stock
  Future<List<StockItem>> obtenerStock() async {
    final url = Uri.parse('${ApiClient.baseUrl}/stock');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final List<dynamic> body = jsonDecode(response.body);
        return body.map((item) => StockItem.fromJson(item)).toList();
      } else {
        throw Exception('Error al obtener el stock.');
      }
    } catch (e) {
      throw Exception('Error al conectar con el servidor de stock: $e');
    }
  }

  // GET /stock/alertas/bajos
  Future<List<StockItem>> obtenerAlertasBajas() async {
    final url = Uri.parse('${ApiClient.baseUrl}/stock/alertas/bajos');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final List<dynamic> body = jsonDecode(response.body);
        return body.map((item) => StockItem.fromJson(item)).toList();
      } else {
        throw Exception('Error al obtener alertas de stock.');
      }
    } catch (e) {
      throw Exception('Error de conexión con alertas: $e');
    }
  }

  // PUT /stock/:id
  Future<Map<String, dynamic>> ajustarStock(int idProducto, String tipo, int cantidad, String observacion) async {
    final url = Uri.parse('${ApiClient.baseUrl}/stock/$idProducto');
    try {
      final response = await http.put(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'tipo': tipo,
          'cantidad': cantidad,
          'observacion': observacion,
        }),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'success': true,
          'stockAnterior': data['stockAnterior'],
          'stockNuevo': data['stockNuevo'],
        };
      } else {
        return {
          'success': false,
          'error': data['error'] ?? 'No se pudo actualizar el stock.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Error de conexión: $e',
      };
    }
  }

  // GET /stock/movimientos/:id
  Future<List<MovimientoStock>> obtenerMovimientos(int idProducto) async {
    final url = Uri.parse('${ApiClient.baseUrl}/stock/movimientos/$idProducto');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final List<dynamic> body = jsonDecode(response.body);
        return body.map((item) => MovimientoStock.fromJson(item)).toList();
      } else {
        throw Exception('Error al obtener movimientos de stock.');
      }
    } catch (e) {
      throw Exception('Error de conexión con movimientos: $e');
    }
  }
}
