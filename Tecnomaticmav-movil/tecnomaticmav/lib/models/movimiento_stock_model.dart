class MovimientoStock {
  final int idMovimiento;
  final String tipoMovimiento;
  final int cantidad;
  final DateTime fecha;
  final String? observacion;

  MovimientoStock({
    required this.idMovimiento,
    required this.tipoMovimiento,
    required this.cantidad,
    required this.fecha,
    this.observacion,
  });

  factory MovimientoStock.fromJson(Map<String, dynamic> json) {
    return MovimientoStock(
      idMovimiento: int.tryParse((json['idMovimiento'] ?? json['id'] ?? 0).toString()) ?? 0,
      tipoMovimiento: json['Tipo_Movimiento']?.toString() ?? json['tipo_movimiento']?.toString() ?? 'Entrada',
      cantidad: int.tryParse((json['Cantidad'] ?? json['cantidad'] ?? 0).toString()) ?? 0,
      fecha: json['Fecha'] != null ? DateTime.parse(json['Fecha'].toString()) : DateTime.now(),
      observacion: json['Observacion']?.toString() ?? json['observacion']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'idMovimiento': idMovimiento,
      'Tipo_Movimiento': tipoMovimiento,
      'Cantidad': cantidad,
      'Fecha': fecha.toIso8601String(),
      'Observacion': observacion,
    };
  }
}
