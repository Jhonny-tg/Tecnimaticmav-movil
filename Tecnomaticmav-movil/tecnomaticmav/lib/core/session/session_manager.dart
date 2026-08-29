import '../../models/producto_model.dart';
import '../../models/usuario_model.dart';

class CartItem {
  final Producto producto;
  final String talla;
  final String color;
  int cantidad;

  CartItem({
    required this.producto,
    required this.talla,
    required this.color,
    this.cantidad = 1,
  });
}

class SessionManager {
  static final SessionManager _instance = SessionManager._internal();
  factory SessionManager() => _instance;
  SessionManager._internal();

  bool isLoggedIn = false;
  Usuario? usuarioActual;
  String? token;
  List<CartItem> carrito = [];

  void iniciarSesion(Usuario usuario, {String? token}) {
    isLoggedIn = true;
    usuarioActual = usuario;
    if (token != null) {
      this.token = token;
    }
  }

  void cerrarSesion() {
    isLoggedIn = false;
    usuarioActual = null;
    token = null;
    carrito.clear();
  }

  void agregarAlCarrito(Producto producto, String talla, String color) {
    final index = carrito.indexWhere((item) =>
        item.producto.id == producto.id &&
        item.talla == talla &&
        item.color == color);

    if (index >= 0) {
      carrito[index].cantidad += 1;
    } else {
      carrito.add(CartItem(producto: producto, talla: talla, color: color));
    }
  }

  void vaciarCarrito() {
    carrito.clear();
  }
}