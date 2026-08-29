import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/producto_model.dart';
import '../../models/categoria_model.dart';
import '../../services/producto_service.dart';
import '../../services/stock_service.dart';

class TablaProductosScreen extends StatefulWidget {
  const TablaProductosScreen({super.key});

  @override
  State<TablaProductosScreen> createState() => _TablaProductosScreenState();
}

class _TablaProductosScreenState extends State<TablaProductosScreen> {
  final ProductoService _productoService = ProductoService();
  final StockService _stockService = StockService();

  List<Producto> _productos = [];
  List<Producto> _productosFiltrados = [];
  List<Categoria> _categorias = [];
  bool _loading = true;

  // Filtros
  String _busqueda = '';
  String _filtroEstado = '';
  String _filtroCategoria = '';
  final TextEditingController _precioMinController = TextEditingController();
  final TextEditingController _precioMaxController = TextEditingController();

  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'es_CO',
    symbol: '\$',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  @override
  void dispose() {
    _precioMinController.dispose();
    _precioMaxController.dispose();
    super.dispose();
  }

  Future<void> _cargarDatos() async {
    setState(() => _loading = true);
    try {
      final prods = await _productoService.obtenerProductosAdmin();
      final cats = await _productoService.obtenerCategorias();
      if (!mounted) return;
      setState(() {
        _productos = prods;
        _categorias = cats;
        _aplicarFiltros();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error cargando productos: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _aplicarFiltros() {
    List<Producto> filtrados = _productos.where((p) {
      final coincideBusqueda = p.nombre.toLowerCase().contains(_busqueda.toLowerCase());

      final coincideEstado = _filtroEstado.isEmpty ||
          p.estado.toLowerCase() == _filtroEstado.toLowerCase();

      final coincideCategoria = _filtroCategoria.isEmpty ||
          p.categoria == _filtroCategoria;

      double? minPrecio = double.tryParse(_precioMinController.text);
      double? maxPrecio = double.tryParse(_precioMaxController.text);
      final coincideMinPrecio = minPrecio == null || p.precio >= minPrecio;
      final coincideMaxPrecio = maxPrecio == null || p.precio <= maxPrecio;

      return coincideBusqueda && coincideEstado && coincideCategoria && coincideMinPrecio && coincideMaxPrecio;
    }).toList();

    setState(() {
      _productosFiltrados = filtrados;
    });
  }

  double _calcularValorInventario() {
    return _productos.fold(0.0, (total, p) => total + (p.precio * p.stock));
  }

  int _calcularBajoStock() {
    return _productos.where((p) => p.stock >= 1 && p.stock <= 10).length;
  }

  int _calcularAgotados() {
    return _productos.where((p) => p.stock == 0).length;
  }

  // ================= ACCIONES CRUD =================
  Future<void> _agregarProducto() async {
    if (_categorias.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay categorías disponibles')),
      );
      return;
    }

    final nombreController = TextEditingController();
    final tipoController = TextEditingController(text: 'Prenda');
    final descController = TextEditingController();
    final precioController = TextEditingController();
    final stockController = TextEditingController(text: '0');
    final imagenController = TextEditingController(text: 'chaquetaindus.jfif');

    int categoriaId = _categorias.first.id;
    String estado = 'Activo';

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text(
                'Agregar Producto',
                style: TextStyle(color: Color(0xFF0047AB), fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nombreController,
                      decoration: const InputDecoration(
                        labelText: 'Nombre del Producto *',
                        hintText: 'Ej. Guantes de Nitrilo',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: tipoController,
                      decoration: const InputDecoration(
                        labelText: 'Tipo',
                        hintText: 'Ej. Uniformes / Protección',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Descripción',
                        hintText: 'Detalles del producto...',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: precioController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Precio (\$) *',
                        hintText: 'Ej. 45000',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: stockController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Stock Inicial',
                        hintText: 'Ej. 10',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: imagenController,
                      decoration: const InputDecoration(
                        labelText: 'Ruta Imagen',
                        hintText: 'Ej. guantes.jpg',
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text('Categoría de la Base de Datos *', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    DropdownButtonFormField<int>(
                      initialValue: categoriaId,
                      items: _categorias
                          .map((c) => DropdownMenuItem(value: c.id, child: Text(c.nombre)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setDialogState(() => categoriaId = val);
                      },
                    ),
                    const SizedBox(height: 14),
                    const Text('Estado', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    DropdownButtonFormField<String>(
                      initialValue: estado,
                      items: const [
                        DropdownMenuItem(value: 'Activo', child: Text('Disponible')),
                        DropdownMenuItem(value: 'Inactivo', child: Text('No disponible')),
                      ],
                      onChanged: (val) {
                        if (val != null) setDialogState(() => estado = val);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx, false),
                  child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF20B2AA),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    if (nombreController.text.trim().isEmpty || precioController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(dialogCtx).showSnackBar(
                        const SnackBar(content: Text('Nombre y precio son obligatorios')),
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
      final Map<String, dynamic> body = {
        'nombre': nombreController.text.trim(),
        'tipo': tipoController.text.trim().isEmpty ? 'Prenda' : tipoController.text.trim(),
        'descripcion': descController.text.trim(),
        'precio': double.tryParse(precioController.text) ?? 0.0,
        'stock': int.tryParse(stockController.text) ?? 0,
        'imagen': imagenController.text.trim().isEmpty ? 'chaquetaindus.jfif' : imagenController.text.trim(),
        'categoria': categoriaId,
        'estado': estado,
      };

      final success = await _productoService.crearProducto(body);
      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Producto Creado en la base de datos MySQL'),
            backgroundColor: Color(0xFF20B2AA),
          ),
        );
        _cargarDatos();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo crear el producto.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _editarProducto(Producto prod) async {
    final nombreController = TextEditingController(text: prod.nombre);
    final tipoController = TextEditingController(text: prod.tipo);
    final descController = TextEditingController(text: prod.descripcion);
    final precioController = TextEditingController(text: prod.precio.toStringAsFixed(0));
    final stockController = TextEditingController(text: prod.stock.toString());
    final imagenController = TextEditingController(text: prod.imagen ?? '');

    int categoriaId = prod.categoriaId ?? (_categorias.isNotEmpty ? _categorias.first.id : 0);
    String estado = prod.estado == 'Activo' || prod.estado == 'Disponible'
        ? 'Activo'
        : (prod.estado == 'Agotado' ? 'Agotado' : 'Inactivo');

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text(
                'Editar Producto',
                style: TextStyle(color: Color(0xFF0047AB), fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nombreController,
                      decoration: const InputDecoration(labelText: 'Nombre del Producto *'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: tipoController,
                      decoration: const InputDecoration(labelText: 'Tipo'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descController,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Descripción'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: precioController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Precio (\$) *'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: stockController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Stock'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: imagenController,
                      decoration: const InputDecoration(labelText: 'Ruta Imagen'),
                    ),
                    const SizedBox(height: 14),
                    const Text('Categoría de la Base de Datos *', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    DropdownButtonFormField<int>(
                      initialValue: _categorias.any((c) => c.id == categoriaId) ? categoriaId : null,
                      items: _categorias
                          .map((c) => DropdownMenuItem(value: c.id, child: Text(c.nombre)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setDialogState(() => categoriaId = val);
                      },
                    ),
                    const SizedBox(height: 14),
                    const Text('Estado', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    DropdownButtonFormField<String>(
                      initialValue: estado,
                      items: const [
                        DropdownMenuItem(value: 'Activo', child: Text('Disponible')),
                        DropdownMenuItem(value: 'Agotado', child: Text('Agotado')),
                        DropdownMenuItem(value: 'Inactivo', child: Text('No disponible')),
                      ],
                      onChanged: (val) {
                        if (val != null) setDialogState(() => estado = val);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx, false),
                  child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF20B2AA),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    if (nombreController.text.trim().isEmpty || precioController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(dialogCtx).showSnackBar(
                        const SnackBar(content: Text('Por favor completa todos los campos requeridos')),
                      );
                      return;
                    }
                    Navigator.pop(dialogCtx, true);
                  },
                  child: const Text('Actualizar', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      final Map<String, dynamic> body = {
        'nombre': nombreController.text.trim(),
        'tipo': tipoController.text.trim().isEmpty ? 'Prenda' : tipoController.text.trim(),
        'descripcion': descController.text.trim(),
        'precio': double.tryParse(precioController.text) ?? 0.0,
        'stock': int.tryParse(stockController.text) ?? 0,
        'imagen': imagenController.text.trim().isEmpty ? 'chaquetaindus.jfif' : imagenController.text.trim(),
        'categoria': categoriaId,
        'estado': estado,
      };

      final success = await _productoService.editarProducto(prod.id, body);
      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Producto Actualizado'),
            backgroundColor: Color(0xFF20B2AA),
          ),
        );
        _cargarDatos();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo actualizar el producto.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _eliminarProducto(Producto prod) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('¿Eliminar producto?'),
        content: Text('Esta acción eliminará "${prod.nombre}" de la base de datos MySQL.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sí, eliminar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final success = await _productoService.eliminarProducto(prod.id);
      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Producto Eliminado'),
            backgroundColor: Color(0xFF20B2AA),
          ),
        );
        _cargarDatos();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo eliminar el producto de MySQL.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _verMovimientos(Producto prod) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final movs = await _stockService.obtenerMovimientos(prod.id);
      if (!mounted) return;
      Navigator.pop(context); // cerrar spinner

      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(
              'Movimientos: ${prod.nombre}',
              style: const TextStyle(
                color: Color(0xFF0047AB),
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: movs.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'No hay movimientos registrados para este producto.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: movs.length,
                      separatorBuilder: (context, idx) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final m = movs[index];
                        final esEntrada = m.tipoMovimiento == 'Entrada';
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                          leading: CircleAvatar(
                            backgroundColor: esEntrada ? Colors.green.shade50 : Colors.red.shade50,
                            child: Icon(
                              esEntrada ? Icons.arrow_downward : Icons.arrow_upward,
                              color: esEntrada ? Colors.green : Colors.red,
                              size: 18,
                            ),
                          ),
                          title: Text(
                            '${m.tipoMovimiento} (${esEntrada ? "+" : "-"}${m.cantidad})',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: esEntrada ? Colors.green.shade700 : Colors.red.shade700,
                            ),
                          ),
                          subtitle: Text(
                            m.observacion ?? 'Sin observación',
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: Text(
                            DateFormat('dd/MM/yyyy HH:mm', 'es_CO').format(m.fecha),
                            style: const TextStyle(fontSize: 10, color: Colors.grey),
                          ),
                        );
                      },
                    ),
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0047AB),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cerrar', style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // cerrar spinner
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No fue posible cargar el historial: $e'), backgroundColor: Colors.red),
      );
    }
  }

  // ================= UI BUILD =================
  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Cargando desde MySQL...', style: TextStyle(color: Colors.grey, fontSize: 13.5)),
          ],
        ),
      );
    }

    return Scaffold(
      body: Column(
        children: [
          // CABECERA Y METRICAS
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '📦 CRUD de Inventario (MySQL)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0047AB)),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Crea, edita, y elimina productos interactuando directamente con MySQL.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildMetricCard('Total Productos', '${_productos.length}', const Color(0xFF0047AB), Icons.inventory_2_outlined),
                      _buildMetricCard('Valor Inventario', _currencyFormat.format(_calcularValorInventario()), const Color(0xFF059669), Icons.monetization_on_outlined),
                      _buildMetricCard('Agotados', '${_calcularAgotados()}', const Color(0xFFDC3545), Icons.cancel_outlined),
                      _buildMetricCard('Bajo Stock', '${_calcularBajoStock()}', const Color(0xFFD97706), Icons.warning_amber_rounded),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // FILTROS Y BOTÓN AGREGAR
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: 'Buscar por nombre...',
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
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF20B2AA),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                      onPressed: _agregarProducto,
                      icon: const Icon(Icons.add_circle_outline, size: 18),
                      label: const Text('Agregar Producto', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _filtroEstado,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          labelText: 'Estado',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(value: '', child: Text('Todos los estados')),
                          DropdownMenuItem(value: 'Activo', child: Text('Activo')),
                          DropdownMenuItem(value: 'Inactivo', child: Text('Inactivo')),
                          DropdownMenuItem(value: 'Agotado', child: Text('Agotado')),
                        ],
                        onChanged: (val) {
                          _filtroEstado = val ?? '';
                          _aplicarFiltros();
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _filtroCategoria,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          labelText: 'Categoría',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem(value: '', child: Text('Todas las categorías')),
                          ..._categorias.map((c) => DropdownMenuItem(value: c.nombre, child: Text(c.nombre))),
                        ],
                        onChanged: (val) {
                          _filtroCategoria = val ?? '';
                          _aplicarFiltros();
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _precioMinController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Precio mínimo',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          isDense: true,
                        ),
                        onChanged: (_) => _aplicarFiltros(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _precioMaxController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Precio máximo',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          isDense: true,
                        ),
                        onChanged: (_) => _aplicarFiltros(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 12),

          // LISTA CRUD DE PRODUCTOS
          Expanded(
            child: _productosFiltrados.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.shopping_basket_outlined, size: 48, color: Colors.grey),
                        SizedBox(height: 8),
                        Text('No se encontraron productos coincidentes.', style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                    itemCount: _productosFiltrados.length,
                    itemBuilder: (context, index) {
                      final p = _productosFiltrados[index];
                      final esDisponible = p.estado == 'Activo' || p.estado == 'Disponible';
                      final esAgotado = p.estado == 'Agotado' || p.stock == 0;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        elevation: 1.5,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      p.nombre,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        color: Color(0xFF2C3E50),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: esDisponible
                                          ? const Color(0xFFECFDF5)
                                          : (esAgotado ? const Color(0xFFFEF2F2) : const Color(0xFFF1F5F9)),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: esDisponible
                                            ? const Color(0xFFA7F3D0)
                                            : (esAgotado ? const Color(0xFFFCA5A5) : const Color(0xFFCBD5E1)),
                                      ),
                                    ),
                                    child: Text(
                                      esDisponible ? 'Disponible' : (esAgotado ? 'Agotado' : 'No disponible'),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: esDisponible
                                            ? const Color(0xFF047857)
                                            : (esAgotado ? const Color(0xFFB91C1C) : const Color(0xFF475569)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Text(
                                    'Categoría: ${p.categoria.isNotEmpty ? p.categoria : "Sin categoría"}',
                                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                                  ),
                                  const Spacer(),
                                  Text(
                                    _currencyFormat.format(p.precio),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: Color(0xFF0047AB),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  const Text('Stock: ', style: TextStyle(color: Colors.grey, fontSize: 12)),
                                  Text(
                                    '${p.stock} uds',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: p.stock == 0
                                          ? const Color(0xFFDC3545)
                                          : (p.stock <= 10 ? const Color(0xFFD97706) : const Color(0xFF059669)),
                                      fontSize: 12,
                                    ),
                                  ),
                                  const Spacer(),
                                  // Acciones (Historial, Editar, Eliminar)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.history, size: 20, color: Colors.blueGrey),
                                        onPressed: () => _verMovimientos(p),
                                        tooltip: 'Ver movimientos',
                                        constraints: const BoxConstraints(),
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined, size: 20, color: Color(0xFF0047AB)),
                                        onPressed: () => _editarProducto(p),
                                        tooltip: 'Editar',
                                        constraints: const BoxConstraints(),
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
                                        onPressed: () => _eliminarProducto(p),
                                        tooltip: 'Eliminar',
                                        constraints: const BoxConstraints(),
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      ),
                                    ],
                                  ),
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
      ),
    );
  }

  Widget _buildMetricCard(String title, String val, Color col, IconData icon) {
    return Container(
      width: 145,
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(left: BorderSide(color: col, width: 4)),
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
          Icon(icon, color: col, size: 26),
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
                  val,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: col),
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
