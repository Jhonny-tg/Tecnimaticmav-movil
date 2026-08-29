import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/stock_item_model.dart';
import '../../models/movimiento_stock_model.dart';
import '../../services/stock_service.dart';

class GestionStockScreen extends StatefulWidget {
  const GestionStockScreen({super.key});

  @override
  State<GestionStockScreen> createState() => _GestionStockScreenState();
}

class _GestionStockScreenState extends State<GestionStockScreen> {
  final StockService _stockService = StockService();

  List<StockItem> _stock = [];
  List<StockItem> _stockFiltrados = [];
  List<StockItem> _alertas = [];
  bool _cargando = true;

  // Filtros
  String _busqueda = '';

  // Vista activa: "stock" o "movimientos"
  String _vista = 'stock';
  StockItem? _productoSeleccionado;
  List<MovimientoStock> _movimientos = [];

  @override
  void initState() {
    super.initState();
    _cargarDatosStock();
  }

  Future<void> _cargarDatosStock() async {
    setState(() => _cargando = true);
    try {
      final stockData = await _stockService.obtenerStock();
      final alertasData = await _stockService.obtenerAlertasBajas();
      if (!mounted) return;
      setState(() {
        _stock = stockData;
        _alertas = alertasData;
        _aplicarFiltros();
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _cargando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cargar inventario: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _aplicarFiltros() {
    final filtrados = _stock.where((p) {
      return p.nombreProducto.toLowerCase().contains(_busqueda.toLowerCase()) ||
          p.categoria.toLowerCase().contains(_busqueda.toLowerCase());
    }).toList();

    setState(() {
      _stockFiltrados = filtrados;
    });
  }

  Future<void> _cargarMovimientos(StockItem item) async {
    try {
      final movs = await _stockService.obtenerMovimientos(item.idProducto);
      if (!mounted) return;
      setState(() {
        _movimientos = movs;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cargar movimientos: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _verMovimientos(StockItem item) {
    setState(() {
      _productoSeleccionado = item;
      _vista = 'movimientos';
      _movimientos = [];
    });
    _cargarMovimientos(item);
  }

  Future<void> _actualizarStock(StockItem item) async {
    final cantidadController = TextEditingController();
    final obsController = TextEditingController();
    String tipo = 'Entrada';

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('Ajustar stock', style: TextStyle(fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.nombreProducto,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  RichText(
                    text: TextSpan(
                      text: 'Stock actual: ',
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                      children: [
                        TextSpan(
                          text: '${item.cantidadActual} unidades',
                          style: const TextStyle(color: Color(0xFF4F7A96), fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('Tipo de Ajuste', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  DropdownButtonFormField<String>(
                    initialValue: tipo,
                    items: const [
                      DropdownMenuItem(value: 'Entrada', child: Text('Entrada — agregar mercancía')),
                      DropdownMenuItem(value: 'Salida', child: Text('Salida — retirar mercancía')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() {
                          tipo = val;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: cantidadController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Cantidad *', hintText: 'Ej. 5'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: obsController,
                    decoration: const InputDecoration(labelText: 'Observación (opcional)'),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx, false),
                  child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4F7A96),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    final qty = int.tryParse(cantidadController.text) ?? 0;
                    if (qty <= 0) {
                      ScaffoldMessenger.of(dialogCtx).showSnackBar(
                        const SnackBar(content: Text('La cantidad debe ser mayor a 0')),
                      );
                      return;
                    }
                    Navigator.pop(dialogCtx, true);
                  },
                  child: const Text('Guardar', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      final qty = int.tryParse(cantidadController.text) ?? 0;
      final obs = obsController.text.trim();

      final res = await _stockService.ajustarStock(item.idProducto, tipo, qty, obs);
      if (!mounted) return;

      if (res['success'] == true) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Stock actualizado'),
            content: Text('Stock anterior: ${res['stockAnterior']}\nStock nuevo: ${res['stockNuevo']}'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cerrar')),
            ],
          ),
        );

        // Recargar datos
        _cargarDatosStock();
        if (_vista == 'movimientos' && _productoSeleccionado?.idProducto == item.idProducto) {
          final updatedItem = _stock.firstWhere(
            (p) => p.idProducto == item.idProducto,
            orElse: () => item,
          );
          setState(() {
            _productoSeleccionado = updatedItem;
          });
          _cargarMovimientos(updatedItem);
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${res['error']}'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Color _badgeAlertaColor(String alerta) {
    if (alerta == 'Agotado') return Colors.red;
    if (alerta == 'Stock bajo') return Colors.orange;
    return Colors.green;
  }

  Color _badgeEstadoColor(String estado) {
    if (estado == 'Activo' || estado == 'Disponible') return Colors.green;
    if (estado == 'Agotado') return Colors.red;
    return Colors.grey;
  }

  // ================= UI BUILD =================
  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Cargando inventario...', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: _vista == 'movimientos'
          ? AppBar(
              title: Text('Historial — ${_productoSeleccionado?.nombreProducto}'),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  setState(() {
                    _vista = 'stock';
                    _productoSeleccionado = null;
                  });
                },
              ),
            )
          : null,
      body: _vista == 'stock' ? _buildStockList() : _buildMovimientosList(),
    );
  }

  Widget _buildStockList() {
    return Column(
      children: [
        // TARJETAS RESUMEN
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Gestión de Stock',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF2C3E50)),
              ),
              const SizedBox(height: 2),
              const Text(
                'Control de inventario en tiempo real',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildSummaryCard('Total Productos', '${_stock.length}', const Color(0xFF4F7A96), Icons.inventory_2),
                    _buildSummaryCard('Con stock suficiente', '${_stock.where((p) => p.cantidadActual > 10).length}', const Color(0xFF28A745), Icons.check_circle_outline),
                    _buildSummaryCard('Stock bajo', '${_alertas.where((p) => p.alerta == "Stock bajo").length}', const Color(0xFFFFC107), Icons.warning_amber_rounded),
                    _buildSummaryCard('Agotados', '${_alertas.where((p) => p.alerta == "Agotado").length}', const Color(0xFFDC3545), Icons.cancel_outlined),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ALERTA DE STOCK CRÍTICO (Banner)
        if (_alertas.isNotEmpty)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.amber.shade300),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_alertas.length} producto${_alertas.length > 1 ? "s" : ""} necesitan atención: ${_alertas.take(3).map((p) => p.nombreProducto).join(", ")}'
                    '${_alertas.length > 3 ? "..." : ""}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Color(0xFF856404)),
                  ),
                ),
              ],
            ),
          ),

        // BUSCADOR
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Buscar producto o categoría...',
              prefixIcon: const Icon(Icons.search, size: 20),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
              isDense: true,
            ),
            onChanged: (val) {
              _busqueda = val;
              _aplicarFiltros();
            },
          ),
        ),

        // LISTA DE INVENTARIO
        Expanded(
          child: _stockFiltrados.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inventory, size: 48, color: Colors.grey),
                      SizedBox(height: 8),
                      Text('No hay productos', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                  itemCount: _stockFiltrados.length,
                  itemBuilder: (context, index) {
                    final p = _stockFiltrados[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      elevation: 1.5,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Row(
                          children: [
                            // Nombre / Categoria
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.nombreProducto,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF2C3E50)),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${p.tipo} • ${p.categoria}',
                                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      // Estado
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: _badgeEstadoColor(p.estado).withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          p.estado == 'Activo' || p.estado == 'Disponible'
                                              ? 'Disponible'
                                              : (p.estado == 'Agotado' ? 'Agotado' : 'No disponible'),
                                          style: TextStyle(
                                            color: _badgeEstadoColor(p.estado),
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      // Alerta
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: _badgeAlertaColor(p.alerta).withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          p.alerta,
                                          style: TextStyle(
                                            color: _badgeAlertaColor(p.alerta),
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                ],
                              ),
                            ),

                            // Stock actual y Acciones
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Row(
                                  children: [
                                    const Text('Stock: ', style: TextStyle(fontSize: 11, color: Colors.grey)),
                                    Text(
                                      '${p.cantidadActual}',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: p.cantidadActual == 0
                                            ? Colors.red
                                            : (p.cantidadActual <= 10 ? const Color(0xFFFFC107) : const Color(0xFF4F7A96)),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit_square, size: 20, color: Color(0xFF4F7A96)),
                                      onPressed: () => _actualizarStock(p),
                                      tooltip: 'Ajustar Stock',
                                      constraints: const BoxConstraints(),
                                      padding: const EdgeInsets.symmetric(horizontal: 6),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.history, size: 20, color: Colors.blueGrey),
                                      onPressed: () => _verMovimientos(p),
                                      tooltip: 'Ver historial',
                                      constraints: const BoxConstraints(),
                                      padding: const EdgeInsets.symmetric(horizontal: 6),
                                    ),
                                  ],
                                )
                              ],
                            )
                          ],
                        ),
                      ),
                    );
                  },
                ),
        )
      ],
    );
  }

  Widget _buildMovimientosList() {
    if (_productoSeleccionado == null) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.all(14.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tarjeta de Producto Seleccionado
          Card(
            color: const Color(0xFFF4F6F9),
            elevation: 1,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _productoSeleccionado!.nombreProducto,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF2C3E50)),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Categoría: ${_productoSeleccionado!.categoria}',
                          style: const TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('Stock Actual', style: TextStyle(fontSize: 10, color: Colors.grey)),
                      Text(
                        '${_productoSeleccionado!.cantidadActual} uds',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF4F7A96)),
                      ),
                    ],
                  )
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Historial de Movimientos',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF2C3E50)),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4F7A96),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
                onPressed: () => _actualizarStock(_productoSeleccionado!),
                icon: const Icon(Icons.edit_square, size: 14, color: Colors.white),
                label: const Text('Ajustar Stock', style: TextStyle(fontSize: 11.5, color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Lista de Movimientos
          Expanded(
            child: _movimientos.isEmpty
                ? const Center(
                    child: Text(
                      'No hay movimientos registrados para este producto.',
                      style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                    ),
                  )
                : ListView.separated(
                    itemCount: _movimientos.length,
                    separatorBuilder: (context, idx) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final m = _movimientos[index];
                      final esEntrada = m.tipoMovimiento == 'Entrada';
                      return Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
                          leading: CircleAvatar(
                            backgroundColor: esEntrada ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
                            child: Icon(
                              esEntrada ? Icons.arrow_downward : Icons.arrow_upward,
                              color: esEntrada ? const Color(0xFF047857) : const Color(0xFFDC3545),
                              size: 18,
                            ),
                          ),
                          title: Text(
                            '${m.tipoMovimiento} (${esEntrada ? "+" : "-"}${m.cantidad})',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: esEntrada ? const Color(0xFF047857) : const Color(0xFFDC3545),
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 2),
                              Text('Observación: ${m.observacion ?? "—"}', style: const TextStyle(fontSize: 11.5)),
                              const SizedBox(height: 2),
                              Text(
                                DateFormat('dd/MM/yyyy HH:mm', 'es_CO').format(m.fecha),
                                style: const TextStyle(fontSize: 10, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          )
        ],
      ),
    );
  }

  Widget _buildSummaryCard(String title, String value, Color color, IconData icon) {
    return Container(
      width: 145,
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(left: BorderSide(color: color, width: 4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 10.5, color: Colors.grey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}
