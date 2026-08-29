import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/network/api_client.dart';
import '../models/usuario_model.dart';
import '../core/session/session_manager.dart';

class AuthService {
  Future<Usuario> login(String correo, String contrasena) async {
    final url = Uri.parse('${ApiClient.baseUrl}/usuarios/login');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'Correo': correo,
          'Contrasena': contrasena,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final usuario = Usuario.fromJson(data['usuario'] ?? data);
        final token = data['token']?.toString();
        
        // Registrar en SessionManager con el token
        SessionManager().iniciarSesion(usuario, token: token);
        
        return usuario;
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? 'Credenciales incorrectas');
      }
    } catch (e) {
      throw Exception('Error al conectar con el servidor: $e');
    }
  }
}