class Categoria {
  final int id;
  final String nombre;

  Categoria({
    required this.id,
    required this.nombre,
  });

  factory Categoria.fromJson(Map<String, dynamic> json) {
    return Categoria(
      id: int.tryParse((json['idCategorias'] ?? json['id'] ?? 0).toString()) ?? 0,
      nombre: json['nombre']?.toString() ?? json['Nombre']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'idCategorias': id,
      'nombre': nombre,
    };
  }
}
