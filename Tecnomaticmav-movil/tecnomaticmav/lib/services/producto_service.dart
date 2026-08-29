import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/network/api_client.dart';
import '../core/session/session_manager.dart';
import '../models/producto_model.dart';
import '../models/categoria_model.dart';
import '../models/catalogo_detalle_model.dart';

class ProductoService {
  final session = SessionManager();

  // GET /categorias
  Future<List<Categoria>> obtenerCategorias() async {
    final url = Uri.parse('${ApiClient.baseUrl}/categorias');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final List<dynamic> body = jsonDecode(response.body);
        return body.map((item) => Categoria.fromJson(item)).toList();
      } else {
        throw Exception('Error al cargar categorías: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error al conectar para obtener categorías: $e');
    }
  }

  // GET /productos (soporta búsqueda por categoría y filtros de búsqueda)
  Future<List<Producto>> obtenerProductos({String? categoria}) async {
    Uri url = Uri.parse('${ApiClient.baseUrl}/productos');
    if (categoria != null && categoria.isNotEmpty && categoria != 'Todas' && categoria != 'Todos') {
      url = Uri.parse('${ApiClient.baseUrl}/productos?categoria=$categoria');
    }

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final List<dynamic> body = jsonDecode(response.body);
        return body.map((item) => Producto.fromJson(item)).toList();
      } else {
        throw Exception('Error al cargar productos: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error al conectar con el servidor de productos: $e');
    }
  }

  // GET /productos/:id/catalogo (con relacionados y comprados juntos)
  Future<CatalogoDetalle> obtenerDetalleCatalogo(int idProducto) async {
    final urlCatalogo = Uri.parse('${ApiClient.baseUrl}/productos/$idProducto/catalogo');
    final urlRelacionados = Uri.parse('${ApiClient.baseUrl}/productos/$idProducto/relacionados');
    final urlJuntos = Uri.parse('${ApiClient.baseUrl}/productos/$idProducto/comprados-juntos');

    try {
      final responses = await Future.wait([
        http.get(urlCatalogo),
        http.get(urlRelacionados),
        http.get(urlJuntos),
      ]);

      final resCatalogo = responses[0];
      final resRelacionados = responses[1];
      final resJuntos = responses[2];

      Map<String, dynamic> catalogoJson = {};
      if (resCatalogo.statusCode == 200) {
        catalogoJson = jsonDecode(resCatalogo.body);
      }

      List<dynamic> relacionadosJson = [];
      if (resRelacionados.statusCode == 200) {
        relacionadosJson = jsonDecode(resRelacionados.body);
      }

      List<dynamic> juntosJson = [];
      if (resJuntos.statusCode == 200) {
        juntosJson = jsonDecode(resJuntos.body);
      }

      return CatalogoDetalle.fromJson(
        catalogoJson,
        relacionadosRaw: relacionadosJson,
        juntosRaw: juntosJson,
      );
    } catch (e) {
      print('Error cargando detalle del catálogo: $e');
      return CatalogoDetalle.empty();
    }
  }

  // POST /productos/:id/alerta-reposicion
  Future<Map<String, dynamic>> registrarAlertaReposicion(int idProducto, String correo) async {
    final url = Uri.parse('${ApiClient.baseUrl}/productos/$idProducto/alerta-reposicion');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'correo': correo}),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true, 'message': data['message'] ?? 'Alerta registrada correctamente.'};
      } else {
        return {'success': false, 'message': data['error'] ?? data['message'] ?? 'Error desconocido.'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Error de conexión: $e'};
    }
  }

  // ================= ADMIN CRUD ENDPOINTS =================

  Map<String, String> _getHeaders() {
    final headers = {'Content-Type': 'application/json'};
    if (session.token != null) {
      headers['Authorization'] = 'Bearer ${session.token}';
    }
    return headers;
  }

  // GET /admin/productos
  Future<List<Producto>> obtenerProductosAdmin() async {
    final url = Uri.parse('${ApiClient.baseUrl}/admin/productos');
    try {
      final response = await http.get(url, headers: _getHeaders());
      if (response.statusCode == 200) {
        final List<dynamic> body = jsonDecode(response.body);
        return body.map((item) => Producto.fromJson(item)).toList();
      } else {
        throw Exception('No autorizado o error al cargar productos de administración.');
      }
    } catch (e) {
      throw Exception('Error al conectar con el servidor: $e');
    }
  }

  // POST /admin/productos
  Future<bool> crearProducto(Map<String, dynamic> datos) async {
    final url = Uri.parse('${ApiClient.baseUrl}/admin/productos');
    try {
      final response = await http.post(
        url,
        headers: _getHeaders(),
        body: jsonEncode(datos),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('Error al crear producto: $e');
      return false;
    }
  }

  // PUT /admin/productos/:id
  Future<bool> editarProducto(int id, Map<String, dynamic> datos) async {
    final url = Uri.parse('${ApiClient.baseUrl}/admin/productos/$id');
    try {
      final response = await http.put(
        url,
        headers: _getHeaders(),
        body: jsonEncode(datos),
      );
      return response.statusCode == 200;
    } catch (e) {
      print('Error al editar producto: $e');
      return false;
    }
  }

  // DELETE /admin/productos/:id
  Future<bool> eliminarProducto(int id) async {
    final url = Uri.parse('${ApiClient.baseUrl}/admin/productos/$id');
    try {
      final response = await http.delete(
        url,
        headers: _getHeaders(),
      );
      return response.statusCode == 200;
    } catch (e) {
      print('Error al eliminar producto: $e');
      return false;
    }
  }
}
