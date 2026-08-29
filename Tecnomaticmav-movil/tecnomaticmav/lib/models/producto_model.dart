class Producto {
  final int id;
  final String nombre;
  final String tipo;
  final String descripcion;
  final double precio;
  final String? imagen;
  final String categoria;
  final int stock;
  final String estado;
  final int? categoriaId;
  final String? nivelProteccion;
  final String? material;
  final String? marca;

  Producto({
    required this.id,
    required this.nombre,
    required this.tipo,
    required this.descripcion,
    required this.precio,
    this.imagen,
    required this.categoria,
    required this.stock,
    required this.estado,
    this.categoriaId,
    this.nivelProteccion,
    this.material,
    this.marca,
  });

  factory Producto.fromJson(Map<String, dynamic> json) {
    return Producto(
      id: int.tryParse((json['idProductos'] ?? json['id'] ?? 0).toString()) ?? 0,
      nombre: json['Nombre_Producto']?.toString() ?? json['nombre']?.toString() ?? '',
      tipo: json['Tipo']?.toString() ?? json['tipo']?.toString() ?? '',
      descripcion: json['Descripcion']?.toString() ?? json['descripcion']?.toString() ?? '',
      precio: double.tryParse((json['Precio'] ?? json['precio'] ?? 0).toString()) ?? 0.0,
      imagen: json['Imagen']?.toString() ?? json['imagen']?.toString(),
      categoria: json['Categoria']?.toString() ?? json['categoria']?.toString() ?? '',
      stock: int.tryParse((json['Stock'] ?? json['stock'] ?? 0).toString()) ?? 0,
      estado: json['Estado']?.toString() ?? json['estado']?.toString() ?? 'Activo',
      categoriaId: json['Categoria_producto_idCategoria'] != null 
          ? int.tryParse(json['Categoria_producto_idCategoria'].toString())
          : (json['categoria'] != null ? int.tryParse(json['categoria'].toString()) : null),
      nivelProteccion: json['Nivel_Proteccion']?.toString() ?? json['nivel_proteccion']?.toString(),
      material: json['Material']?.toString() ?? json['material']?.toString(),
      marca: json['Marca']?.toString() ?? json['marca']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'idProductos': id,
      'Nombre_Producto': nombre,
      'Tipo': tipo,
      'Descripcion': descripcion,
      'Precio': precio,
      'Imagen': imagen,
      'Categoria': categoria,
      'Stock': stock,
      'Estado': estado,
      'Categoria_producto_idCategoria': categoriaId,
      'Nivel_Proteccion': nivelProteccion,
      'Material': material,
      'Marca': marca,
    };
  }

  Map<String, dynamic> toCrudJson() {
    return {
      'nombre': nombre,
      'tipo': tipo,
      'descripcion': descripcion,
      'precio': precio,
      'stock': stock,
      'imagen': imagen ?? 'chaquetaindus.jfif',
      'categoria': categoriaId,
      'estado': estado,
    };
  }
}