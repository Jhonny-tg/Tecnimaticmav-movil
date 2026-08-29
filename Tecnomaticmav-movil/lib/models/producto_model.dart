class Producto {
  final int id;
  final String nombre;
  final String tipo;
  final String descripcion;
  final double precio;
  final String? imagen;
  final String categoria;
  final int stock;

  Producto({
    required this.id,
    required this.nombre,
    required this.tipo,
    required this.descripcion,
    required this.precio,
    this.imagen,
    required this.categoria,
    required this.stock,
  });

  factory Producto.fromJson(Map<String, dynamic> json) {
    return Producto(
      // int.parse seguro por si MySQL devuelve el ID o Stock como String
      id: int.parse(json['idProductos'].toString()),
      nombre: json['Nombre_Producto']?.toString() ?? '',
      tipo: json['Tipo']?.toString() ?? '',
      descripcion: json['Descripcion']?.toString() ?? '',
      precio: double.parse(json['Precio'].toString()),
      imagen: json['Imagen']?.toString(),
      categoria: json['Categoria']?.toString() ?? '',
      stock: int.parse((json['Stock'] ?? 0).toString()),
    );
  }
}