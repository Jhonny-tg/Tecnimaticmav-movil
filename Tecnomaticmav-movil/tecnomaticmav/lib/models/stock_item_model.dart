class StockItem {
  final int idProducto;
  final String nombreProducto;
  final String tipo;
  final String categoria;
  final String estado;
  final int cantidadActual;
  final String alerta;
  final DateTime ultimaActualizacion;

  StockItem({
    required this.idProducto,
    required this.nombreProducto,
    required this.tipo,
    required this.categoria,
    required this.estado,
    required this.cantidadActual,
    required this.alerta,
    required this.ultimaActualizacion,
  });

  factory StockItem.fromJson(Map<String, dynamic> json) {
    return StockItem(
      idProducto: int.tryParse((json['idProducto'] ?? json['id'] ?? 0).toString()) ?? 0,
      nombreProducto: json['Nombre_Producto']?.toString() ?? json['nombre']?.toString() ?? '',
      tipo: json['Tipo']?.toString() ?? json['tipo']?.toString() ?? '',
      categoria: json['Categoria']?.toString() ?? json['categoria']?.toString() ?? '',
      estado: json['Estado']?.toString() ?? json['estado']?.toString() ?? 'Activo',
      cantidadActual: int.tryParse((json['Cantidad_Actual'] ?? json['stock'] ?? 0).toString()) ?? 0,
      alerta: json['Alerta']?.toString() ?? json['alerta']?.toString() ?? 'Stock suficiente',
      ultimaActualizacion: json['Ultima_Actualizacion'] != null 
          ? DateTime.parse(json['Ultima_Actualizacion'].toString())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'idProducto': idProducto,
      'Nombre_Producto': nombreProducto,
      'Tipo': tipo,
      'Categoria': categoria,
      'Estado': estado,
      'Cantidad_Actual': cantidadActual,
      'Alerta': alerta,
      'Ultima_Actualizacion': ultimaActualizacion.toIso8601String(),
    };
  }
}
