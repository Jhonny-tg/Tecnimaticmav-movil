class Usuario {
  final int id;
  final String nombre;
  final String correo;
  final String rol;

  Usuario({
    required this.id,
    required this.nombre,
    required this.correo,
    required this.rol,
  });

  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      id: int.parse((json['idUsuario'] ?? json['id'] ?? 0).toString()),
      nombre: json['Nombre']?.toString() ?? json['nombre']?.toString() ?? '',
      correo: json['Correo']?.toString() ?? json['correo']?.toString() ?? '',
      rol: json['Rol']?.toString() ?? json['rol']?.toString() ?? 'Cliente',
    );
  }
}