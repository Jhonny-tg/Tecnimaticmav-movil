import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../core/session/session_manager.dart';
import '../../core/theme/app_theme.dart';
import '../../models/catalogo_detalle_model.dart';
import '../../models/categoria_model.dart';
import '../../models/producto_model.dart';
import '../../services/producto_service.dart';
import '../cart/cart_screen.dart';

const List<String> kDefaultTallas = ['S', 'M', 'L', 'XL'];

class ProductosScreen extends StatefulWidget {
  final Function(Producto, String, String)? onAgregarAlCarrito;
  final Function(String)? onCambiarPagina;

  const ProductosScreen({
    super.key,
    this.onAgregarAlCarrito,
    this.onCambiarPagina,
  });

  @override
  State<ProductosScreen> createState() => _ProductosScreenState();
}

class _ProductosScreenState extends State<ProductosScreen> with SingleTickerProviderStateMixin {
  final ProductoService _productoService = ProductoService();
  final SessionManager _sessionManager = SessionManager();

  List<Producto> _productos = [];
  List<Categoria> _categorias = [];
  bool _loading = true;

  String _busqueda = '';
  String _categoriaSeleccionada = 'Todas';
  String _orden = 'default';

  final Map<int, String> _tallasSeleccionadas = {};
  final Set<int> _favoritos = {};
  bool _soloFavoritos = false;

  // Filtros Avanzados
  bool _filtroDisponible = false;
  String _filtroProteccion = '';
  String _filtroMaterial = '';
  String _filtroMarca = '';
  final TextEditingController _precioMinCtrl = TextEditingController();
  final TextEditingController _precioMaxCtrl = TextEditingController();

  // Comparación (máximo 3 productos)
  final List<Producto> _comparacion = [];

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  @override
  void dispose() {
    _precioMinCtrl.dispose();
    _precioMaxCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarDatos() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _productoService.obtenerProductos(),
        _productoService.obtenerCategorias(),
      ]);

      if (mounted) {
        setState(() {
          _productos = results[0] as List<Producto>;
          _categorias = results[1] as List<Categoria>;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        _mostrarSweetAlert(
          tipo: AlertType.error,
          titulo: 'Error',
          mensaje: 'No se pudieron cargar los productos: $e',
        );
      }
    }
  }

  bool _esOferta(Producto p) => p.id % 3 == 0;

  String _tallaDe(Producto p) => _tallasSeleccionadas[p.id] ?? 'M';

  void _seleccionarTalla(Producto p, String talla) {
    setState(() {
      _tallasSeleccionadas[p.id] = talla;
    });
  }

  void _alternarFavorito(int id) {
    setState(() {
      if (_favoritos.contains(id)) {
        _favoritos.remove(id);
      } else {
        _favoritos.add(id);
      }
    });
  }

  void _alternarComparacion(Producto p) {
    setState(() {
      final index = _comparacion.indexWhere((item) => item.id == p.id);
      if (index >= 0) {
        _comparacion.removeAt(index);
      } else {
        if (_comparacion.length < 3) {
          _comparacion.add(p);
        } else {
          _mostrarSweetAlert(
            tipo: AlertType.info,
            titulo: 'Máximo 3 productos',
            mensaje: 'Quita uno de la comparación para añadir otro.',
          );
        }
      }
    });
  }

  void _handleAgregar(Producto p, {bool desdeModal = false, String? tallaForzada, String color = 'Único'}) {
    final talla = tallaForzada ?? _tallaDe(p);

    if (widget.onAgregarAlCarrito != null) {
      widget.onAgregarAlCarrito!(p, talla, color);
    } else {
      _sessionManager.agregarAlCarrito(p, talla, color);
    }

    if (p.stock <= 0) return;

    if (desdeModal && Navigator.canPop(context)) {
      Navigator.pop(context);
    }

    _mostrarModalAgregado(p, talla);
  }

  void _mostrarModalAgregado(Producto p, String talla) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          contentPadding: const EdgeInsets.all(24),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: Color(0xFFE6F7F5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_outline, color: Color(0xFF20B2AA), size: 40),
              ),
              const SizedBox(height: 16),
              const Text(
                '¡Producto agregado!',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
              ),
              const SizedBox(height: 8),
              Text(
                '${p.nombre} talla $talla se añadió al carrito de compras.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13.5, color: AppTheme.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.grey.shade700,
                        side: BorderSide(color: Colors.grey.shade300),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Seguir Comprando', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF20B2AA),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        if (widget.onCambiarPagina != null) {
                          widget.onCambiarPagina!('carrito');
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const CartScreen()),
                          );
                        }
                      },
                      child: const Text('Ir al Carrito', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _registrarAlerta(Producto p) async {
    final TextEditingController correoController = TextEditingController(
      text: _sessionManager.usuarioActual?.correo ?? '',
    );

    final resultado = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Aviso de reposición', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Te avisaremos al correo cuando repongamos:\n${p.nombre}', style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
            const SizedBox(height: 16),
            TextField(
              controller: correoController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Correo electrónico',
                hintText: 'tu@correo.com',
                prefixIcon: Icon(Icons.email_outlined),
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF20B2AA),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, correoController.text.trim()),
            child: const Text('Avisarme'),
          ),
        ],
      ),
    );

    if (resultado == null || resultado.isEmpty) return;

    final respuesta = await _productoService.registrarAlertaReposicion(p.id, resultado);
    if (mounted) {
      _mostrarSweetAlert(
        tipo: (respuesta['success'] == true) ? AlertType.success : AlertType.error,
        titulo: (respuesta['success'] == true) ? 'Listo' : 'No se pudo registrar',
        mensaje: respuesta['message']?.toString() ?? '',
      );
    }
  }

  void _abrirVistaRapida(Producto producto) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.88,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (sheetContext, scrollController) {
            return _ModalVistaRapida(
              producto: producto,
              scrollController: scrollController,
              productoService: _productoService,
              tallaSeleccionada: _tallaDe(producto),
              onSeleccionarTalla: (t) => _seleccionarTalla(producto, t),
              onAgregarAlCarrito: (prod, talla, color) {
                _handleAgregar(prod, desdeModal: true, tallaForzada: talla, color: color);
              },
              onRegistrarAlerta: _registrarAlerta,
              onAbrirOtroProducto: (nuevoProd) {
                Navigator.pop(ctx);
                _abrirVistaRapida(nuevoProd);
              },
            );
          },
        );
      },
    );
  }

  void _mostrarTablaComparativa() {
    if (_comparacion.isEmpty) return;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Comparador de productos', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(const Color(0xFFF1F5F9)),
                columns: [
                  const DataColumn(label: Text('Atributo', style: TextStyle(fontWeight: FontWeight.bold))),
                  ..._comparacion.map((p) => DataColumn(
                    label: SizedBox(
                      width: 110,
                      child: Text(
                        p.nombre,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )),
                ],
                rows: [
                  DataRow(cells: [
                    const DataCell(Text('Precio', style: TextStyle(fontWeight: FontWeight.w600))),
                    ..._comparacion.map((p) => DataCell(Text(r'$' + p.precio.toStringAsFixed(0)))),
                  ]),
                  DataRow(cells: [
                    const DataCell(Text('Categoría', style: TextStyle(fontWeight: FontWeight.w600))),
                    ..._comparacion.map((p) => DataCell(Text(p.categoria.isNotEmpty ? p.categoria : '—'))),
                  ]),
                  DataRow(cells: [
                    const DataCell(Text('Marca', style: TextStyle(fontWeight: FontWeight.w600))),
                    ..._comparacion.map((p) => DataCell(Text(p.marca ?? '—'))),
                  ]),
                  DataRow(cells: [
                    const DataCell(Text('Material', style: TextStyle(fontWeight: FontWeight.w600))),
                    ..._comparacion.map((p) => DataCell(Text(p.material ?? '—'))),
                  ]),
                  DataRow(cells: [
                    const DataCell(Text('Protección', style: TextStyle(fontWeight: FontWeight.w600))),
                    ..._comparacion.map((p) => DataCell(Text(p.nivelProteccion ?? '—'))),
                  ]),
                  DataRow(cells: [
                    const DataCell(Text('Stock', style: TextStyle(fontWeight: FontWeight.w600))),
                    ..._comparacion.map((p) => DataCell(Text('${p.stock} uds'))),
                  ]),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() => _comparacion.clear());
                Navigator.pop(ctx);
              },
              child: const Text('Limpiar Todo', style: TextStyle(color: Colors.red)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0047AB),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

  void _mostrarFiltrosAvanzadosModal() {
    final marcas = _productos.map((p) => p.marca).whereType<String>().toSet().toList();
    final materiales = _productos.map((p) => p.material).whereType<String>().toSet().toList();
    final protecciones = _productos.map((p) => p.nivelProteccion).whereType<String>().toSet().toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Filtros Avanzados',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0047AB)),
                      ),
                      TextButton(
                        onPressed: () {
                          setModalState(() {
                            _filtroDisponible = false;
                            _filtroProteccion = '';
                            _filtroMaterial = '';
                            _filtroMarca = '';
                            _precioMinCtrl.clear();
                            _precioMaxCtrl.clear();
                          });
                          setState(() {});
                        },
                        child: const Text('Restablecer'),
                      ),
                    ],
                  ),
                  const Divider(),
                  SwitchListTile(
                    title: const Text('Solo disponibles con stock', style: TextStyle(fontSize: 13.5)),
                    value: _filtroDisponible,
                    activeThumbColor: const Color(0xFF20B2AA),
                    contentPadding: EdgeInsets.zero,
                    onChanged: (val) {
                      setModalState(() => _filtroDisponible = val);
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _filtroMarca.isEmpty ? null : _filtroMarca,
                    decoration: const InputDecoration(
                      labelText: 'Marca',
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('Todas las marcas')),
                      ...marcas.map((m) => DropdownMenuItem(value: m, child: Text(m))),
                    ],
                    onChanged: (val) {
                      setModalState(() => _filtroMarca = val ?? '');
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _filtroMaterial.isEmpty ? null : _filtroMaterial,
                    decoration: const InputDecoration(
                      labelText: 'Material',
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('Todos los materiales')),
                      ...materiales.map((m) => DropdownMenuItem(value: m, child: Text(m))),
                    ],
                    onChanged: (val) {
                      setModalState(() => _filtroMaterial = val ?? '');
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _filtroProteccion.isEmpty ? null : _filtroProteccion,
                    decoration: const InputDecoration(
                      labelText: 'Nivel de Protección',
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('Todos los niveles')),
                      ...protecciones.map((m) => DropdownMenuItem(value: m, child: Text(m))),
                    ],
                    onChanged: (val) {
                      setModalState(() => _filtroProteccion = val ?? '');
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _precioMinCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Precio mín.',
                            prefixText: r'$',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _precioMaxCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Precio máx.',
                            prefixText: r'$',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0047AB),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Aplicar Filtros', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _mostrarSweetAlert({required AlertType tipo, required String titulo, required String mensaje}) {
    Color color;
    IconData icon;
    switch (tipo) {
      case AlertType.success:
        color = const Color(0xFF20B2AA);
        icon = Icons.check_circle_outline;
        break;
      case AlertType.error:
        color = const Color(0xFFE11D48);
        icon = Icons.error_outline;
        break;
      case AlertType.info:
        color = const Color(0xFF0047AB);
        icon = Icons.info_outline;
        break;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: color),
            const SizedBox(height: 12),
            Text(titulo, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: color)),
            const SizedBox(height: 8),
            Text(mensaje, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Aceptar'),
            ),
          ],
        ),
      ),
    );
  }

  List<Producto> get _productosFiltradosYOrdenados {
    final filtrados = _productos.where((p) {
      final texto = _busqueda.toLowerCase();
      final coincideTexto = p.nombre.toLowerCase().contains(texto) ||
          p.descripcion.toLowerCase().contains(texto);

      final coincideCat = _categoriaSeleccionada == 'Todas' ||
          p.categoria == _categoriaSeleccionada;

      final coincideFav = !_soloFavoritos || _favoritos.contains(p.id);

      final coincideDisp = !_filtroDisponible || p.stock > 0;

      final coincideProt = _filtroProteccion.isEmpty ||
          p.nivelProteccion == _filtroProteccion;

      final coincideMat = _filtroMaterial.isEmpty ||
          p.material == _filtroMaterial;

      final coincideMarca = _filtroMarca.isEmpty ||
          p.marca == _filtroMarca;

      final minPrecio = double.tryParse(_precioMinCtrl.text);
      final maxPrecio = double.tryParse(_precioMaxCtrl.text);
      final coincideMin = minPrecio == null || p.precio >= minPrecio;
      final coincideMax = maxPrecio == null || p.precio <= maxPrecio;

      return coincideTexto &&
          coincideCat &&
          coincideFav &&
          coincideDisp &&
          coincideProt &&
          coincideMat &&
          coincideMarca &&
          coincideMin &&
          coincideMax;
    }).toList();

    if (_orden == 'precio-asc') {
      filtrados.sort((a, b) => a.precio.compareTo(b.precio));
    } else if (_orden == 'precio-desc') {
      filtrados.sort((a, b) => b.precio.compareTo(a.precio));
    }

    return filtrados;
  }

  @override
  Widget build(BuildContext context) {
    final productosList = _productosFiltradosYOrdenados;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: CustomScrollView(
        slivers: [
          // ENCABEZADO HERMOSO
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(left: 16, right: 16, top: 24, bottom: 12),
              child: Column(
                children: [
                  const Text(
                    'TIENDA TECNOMATIC MAV',
                    style: TextStyle(
                      color: Color(0xFF20B2AA),
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Catálogo de Productos',
                    style: TextStyle(
                      color: Color(0xFF0047AB),
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Añade artículos al carrito y paga de forma segura en línea con Mercado Pago o PSE.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // CONTENEDOR BUSCADOR, CATEGORIAS Y CONTROLES
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      children: [
                        // Búsqueda Input + Botón Filtros
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                decoration: InputDecoration(
                                  hintText: 'Buscar producto...',
                                  prefixIcon: const Icon(Icons.search, color: Color(0xFF64748B), size: 20),
                                  filled: true,
                                  fillColor: const Color(0xFFF8FAFC),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide(color: Colors.grey.shade300),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide(color: Colors.grey.shade200),
                                  ),
                                ),
                                onChanged: (val) => setState(() => _busqueda = val),
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: _mostrarFiltrosAvanzadosModal,
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                height: 46,
                                width: 46,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: const Color(0xFFCBD5E1)),
                                ),
                                child: const Icon(Icons.tune, color: Color(0xFF0047AB), size: 22),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Carrusel Horizontal de Categorías
                        SizedBox(
                          height: 36,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              _buildPillButton(
                                label: 'Todas',
                                isSelected: _categoriaSeleccionada == 'Todas',
                                activeColor: const Color(0xFF20B2AA),
                                onTap: () => setState(() => _categoriaSeleccionada = 'Todas'),
                              ),
                              ..._categorias.map((c) => _buildPillButton(
                                label: c.nombre,
                                isSelected: _categoriaSeleccionada == c.nombre,
                                activeColor: const Color(0xFF20B2AA),
                                onTap: () => setState(() => _categoriaSeleccionada = c.nombre),
                              )),
                              _buildPillButton(
                                label: 'Ver Favoritos',
                                icon: _soloFavoritos ? Icons.favorite : Icons.favorite_border,
                                isSelected: _soloFavoritos,
                                activeColor: const Color(0xFFE11D48),
                                inactiveColor: const Color(0xFFFFF1F2),
                                inactiveTextColor: const Color(0xFFBE123C),
                                onTap: () => setState(() => _soloFavoritos = !_soloFavoritos),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Ordenar y Comparador
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            DropdownButton<String>(
                              value: _orden,
                              underline: const SizedBox(),
                              borderRadius: BorderRadius.circular(12),
                              items: const [
                                DropdownMenuItem(value: 'default', child: Text('Relevancia / Nombre', style: TextStyle(fontSize: 12.5))),
                                DropdownMenuItem(value: 'precio-asc', child: Text('Precio: Menor a Mayor', style: TextStyle(fontSize: 12.5))),
                                DropdownMenuItem(value: 'precio-desc', child: Text('Precio: Mayor a Menor', style: TextStyle(fontSize: 12.5))),
                              ],
                              onChanged: (val) => setState(() => _orden = val ?? 'default'),
                            ),
                            if (_comparacion.isNotEmpty)
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFF0047AB),
                                  backgroundColor: const Color(0xFFEFF6FF),
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                icon: const Icon(Icons.compare_arrows, size: 16),
                                label: Text('Comparar (${_comparacion.length})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                onPressed: _mostrarTablaComparativa,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // LISTADO DE PRODUCTOS O ESTADO DE CARGA
          if (_loading)
            const SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: Color(0xFF0047AB)),
                    SizedBox(height: 12),
                    Text('Conectando a base de datos...', style: TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
            )
          else if (productosList.isEmpty)
            const SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.remove_shopping_cart_outlined, size: 64, color: Colors.grey),
                    SizedBox(height: 12),
                    Text('No hay productos disponibles con los filtros actuales.', style: TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.51,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final p = productosList[index];
                    final oferta = _esOferta(p);
                    final esFav = _favoritos.contains(p.id);
                    final enComparacion = _comparacion.any((item) => item.id == p.id);

                    return _TarjetaProducto(
                      producto: p,
                      esOferta: oferta,
                      esFavorito: esFav,
                      enComparacion: enComparacion,
                      tallaSeleccionada: _tallaDe(p),
                      onSeleccionarTalla: (t) => _seleccionarTalla(p, t),
                      onAlternarFavorito: () => _alternarFavorito(p.id),
                      onAlternarComparacion: () => _alternarComparacion(p),
                      onAbrirVistaRapida: () => _abrirVistaRapida(p),
                      onAgregarAlCarrito: () => _handleAgregar(p),
                      onRegistrarAlerta: () => _registrarAlerta(p),
                    );
                  },
                  childCount: productosList.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPillButton({
    required String label,
    IconData? icon,
    required bool isSelected,
    required Color activeColor,
    Color inactiveColor = const Color(0xFFF1F5F9),
    Color inactiveTextColor = const Color(0xFF475569),
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? activeColor : inactiveColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? activeColor : (inactiveTextColor == const Color(0xFFBE123C) ? const Color(0xFFFECDD3) : Colors.transparent),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: isSelected ? Colors.white : inactiveTextColor),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : inactiveTextColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ================= COMPONENTE TARJETA DE PRODUCTO =================
class _TarjetaProducto extends StatelessWidget {
  final Producto producto;
  final bool esOferta;
  final bool esFavorito;
  final bool enComparacion;
  final String tallaSeleccionada;
  final Function(String) onSeleccionarTalla;
  final VoidCallback onAlternarFavorito;
  final VoidCallback onAlternarComparacion;
  final VoidCallback onAbrirVistaRapida;
  final VoidCallback onAgregarAlCarrito;
  final VoidCallback onRegistrarAlerta;

  const _TarjetaProducto({
    required this.producto,
    required this.esOferta,
    required this.esFavorito,
    required this.enComparacion,
    required this.tallaSeleccionada,
    required this.onSeleccionarTalla,
    required this.onAlternarFavorito,
    required this.onAlternarComparacion,
    required this.onAbrirVistaRapida,
    required this.onAgregarAlCarrito,
    required this.onRegistrarAlerta,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0047AB).withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Imagen con Overlay de botones y Tags
          Stack(
            children: [
              SizedBox(
                height: 140,
                width: double.infinity,
                child: _ImagenResolverWidget(
                  imagen: producto.imagen,
                  nombreProducto: producto.nombre,
                ),
              ),

              // Tag de Oferta / Categoría
              Positioned(
                top: 10,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: esOferta ? const Color(0xFFE11D48) : const Color(0xFF20B2AA),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    esOferta ? '20% OFF' : (producto.categoria.isNotEmpty ? producto.categoria : 'General'),
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              // Botón Favorito
              Positioned(
                top: 8,
                right: 8,
                child: Material(
                  color: Colors.white,
                  shape: const CircleBorder(),
                  elevation: 2,
                  child: InkWell(
                    onTap: onAlternarFavorito,
                    customBorder: const CircleBorder(),
                    child: Padding(
                      padding: const EdgeInsets.all(6.0),
                      child: Icon(
                        esFavorito ? Icons.favorite : Icons.favorite_border,
                        size: 16,
                        color: const Color(0xFFE11D48),
                      ),
                    ),
                  ),
                ),
              ),

              // Botón Vista rápida
              Positioned(
                bottom: 8,
                left: 0,
                right: 0,
                child: Center(
                  child: InkWell(
                    onTap: onAbrirVistaRapida,
                    borderRadius: BorderRadius.circular(22),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0047AB).withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.remove_red_eye_outlined, color: Colors.white, size: 12),
                          SizedBox(width: 4),
                          Text('Vista rápida', style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          // Cuerpo de la tarjeta con borde teal superior
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFF20B2AA), width: 3)),
              ),
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Título
                  Text(
                    producto.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0047AB),
                    ),
                  ),
                  const SizedBox(height: 2),

                  // Descripción
                  Text(
                    producto.descripcion.isNotEmpty ? producto.descripcion : 'Dotación industrial de alta resistencia.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10, color: Colors.grey.shade600, height: 1.3),
                  ),
                  const SizedBox(height: 6),

                  // Badge Disponibilidad
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: producto.stock > 10
                          ? const Color(0xFFECFDF5)
                          : (producto.stock > 0 ? const Color(0xFFFFFBEB) : const Color(0xFFFEF2F2)),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      producto.stock > 10
                          ? 'Disponible (${producto.stock} uds)'
                          : (producto.stock > 0 ? '¡Pocas! (${producto.stock} uds)' : 'Agotado'),
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.bold,
                        color: producto.stock > 10
                            ? const Color(0xFF047857)
                            : (producto.stock > 0 ? const Color(0xFFB45309) : const Color(0xFFB91C1C)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Selector de Tallas
                  _SelectorTallasWidget(
                    tallaSeleccionada: tallaSeleccionada,
                    onSeleccionar: onSeleccionarTalla,
                  ),
                  const SizedBox(height: 6),

                  // Precio
                  _PrecioWidget(producto: producto, esOferta: esOferta),
                  const Spacer(),

                  // Botón Comparar
                  SizedBox(
                    width: double.infinity,
                    height: 24,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: enComparacion ? const Color(0xFF0047AB) : Colors.grey.shade300),
                        backgroundColor: enComparacion ? const Color(0xFFEFF6FF) : Colors.white,
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      ),
                      onPressed: onAlternarComparacion,
                      child: Text(
                        enComparacion ? 'En comparación' : 'Comparar',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: enComparacion ? const Color(0xFF0047AB) : Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Botón Añadir al Carrito o Aviso Reponer
                  if (producto.stock > 0)
                    SizedBox(
                      width: double.infinity,
                      height: 32,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0047AB),
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                        ),
                        onPressed: onAgregarAlCarrito,
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_shopping_cart, size: 13, color: Colors.white),
                            SizedBox(width: 4),
                            Text('Añadir al Carrito', style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 32,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF9CA3AF),
                                padding: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                elevation: 0,
                              ),
                              onPressed: null,
                              child: const Text('Agotado', style: TextStyle(color: Colors.white, fontSize: 10.5)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: onRegistrarAlerta,
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            height: 32,
                            width: 32,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: const Icon(Icons.notifications_none, size: 16, color: Color(0xFF0047AB)),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ================= SELECTOR DE TALLAS WIDGET =================
class _SelectorTallasWidget extends StatelessWidget {
  final String tallaSeleccionada;
  final Function(String) onSeleccionar;

  const _SelectorTallasWidget({
    required this.tallaSeleccionada,
    required this.onSeleccionar,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text('Talla: ', style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
        Expanded(
          child: SizedBox(
            height: 22,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: kDefaultTallas.map((talla) {
                final isSelected = tallaSeleccionada == talla;
                return Padding(
                  padding: const EdgeInsets.only(right: 3),
                  child: InkWell(
                    onTap: () => onSeleccionar(talla),
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 24),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF0047AB) : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isSelected ? const Color(0xFF0047AB) : const Color(0xFFCBD5E1),
                        ),
                      ),
                      child: Text(
                        talla,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? Colors.white : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}

// ================= PRECIO WIDGET =================
class _PrecioWidget extends StatelessWidget {
  final Producto producto;
  final bool esOferta;
  final bool grande;

  const _PrecioWidget({
    required this.producto,
    required this.esOferta,
    this.grande = false,
  });

  @override
  Widget build(BuildContext context) {
    final precio = producto.precio;
    final precioOrig = (precio * 1.25).roundToDouble();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        if (esOferta)
          Padding(
            padding: const EdgeInsets.only(right: 4.0),
            child: Text(
              r'$' + precioOrig.toStringAsFixed(0),
              style: TextStyle(
                decoration: TextDecoration.lineThrough,
                color: Colors.grey.shade500,
                fontSize: grande ? 14 : 10.5,
              ),
            ),
          ),
        Text(
          r'$' + precio.toStringAsFixed(0),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: esOferta ? const Color(0xFFE11D48) : const Color(0xFF0047AB),
            fontSize: grande ? 22 : 13.5,
          ),
        ),
      ],
    );
  }
}

// ================= IMAGEN RESOLVER WIDGET =================
class _ImagenResolverWidget extends StatelessWidget {
  final String? imagen;
  final String nombreProducto;
  final BoxFit fit;

  const _ImagenResolverWidget({
    required this.imagen,
    required this.nombreProducto,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final nombreLower = nombreProducto.toLowerCase();

    if (imagen != null && imagen!.startsWith('http')) {
      return Image.network(
        imagen!,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _fallbackLocal(nombreLower),
      );
    }

    if (imagen != null && imagen!.isNotEmpty && !imagen!.contains('/') && !imagen!.endsWith('.jpg') && !imagen!.endsWith('.png')) {
      final serverUrl = '${ApiClient.baseUrl}/uploads/$imagen';
      return Image.network(
        serverUrl,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _fallbackLocal(nombreLower),
      );
    }

    return _fallbackLocal(nombreLower);
  }

  Widget _fallbackLocal(String nombreLower) {
    String assetName = 'assets/images/chalecos.jpg';
    if (nombreLower.contains('bota')) {
      assetName = 'assets/images/botas.jpg';
    } else if (nombreLower.contains('guante')) {
      assetName = 'assets/images/guantes.jpg';
    } else if (nombreLower.contains('casco')) {
      assetName = 'assets/images/cascos.jpg';
    } else if (nombreLower.contains('chaleco')) {
      assetName = 'assets/images/chalecos.jpg';
    } else if (nombreLower.contains('camisa') || nombreLower.contains('chaqueta')) {
      assetName = 'assets/images/camisas.jpg';
    } else if (nombreLower.contains('pantalon')) {
      assetName = 'assets/images/pantalones.jpg';
    }

    return Image.asset(
      assetName,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => const Center(
        child: Icon(Icons.shield_outlined, size: 40, color: Color(0xFF20B2AA)),
      ),
    );
  }
}

// ================= MODAL VISTA RÁPIDA (BOTTOM SHEET) =================
class _ModalVistaRapida extends StatefulWidget {
  final Producto producto;
  final ScrollController scrollController;
  final ProductoService productoService;
  final String tallaSeleccionada;
  final Function(String) onSeleccionarTalla;
  final Function(Producto, String?, String) onAgregarAlCarrito;
  final Function(Producto) onRegistrarAlerta;
  final Function(Producto) onAbrirOtroProducto;

  const _ModalVistaRapida({
    required this.producto,
    required this.scrollController,
    required this.productoService,
    required this.tallaSeleccionada,
    required this.onSeleccionarTalla,
    required this.onAgregarAlCarrito,
    required this.onRegistrarAlerta,
    required this.onAbrirOtroProducto,
  });

  @override
  State<_ModalVistaRapida> createState() => _ModalVistaRapidaState();
}

class _ModalVistaRapidaState extends State<_ModalVistaRapida> {
  late Future<CatalogoDetalle> _futureCatalogo;
  ProductoVariante? _varianteSeleccionada;
  String? _imagenPreview;
  late String _tallaManual;

  @override
  void initState() {
    super.initState();
    _tallaManual = widget.tallaSeleccionada;
    _futureCatalogo = widget.productoService.obtenerDetalleCatalogo(widget.producto.id).then((det) {
      if (det.variantes.isNotEmpty) {
        final conStock = det.variantes.firstWhere(
          (v) => v.stock > 0,
          orElse: () => det.variantes.first,
        );
        _varianteSeleccionada = conStock;
        _imagenPreview = conStock.imagen;
      }
      return det;
    });
  }

  void _mostrarGuiaTallas() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.straighten, color: Color(0xFF0047AB)),
            SizedBox(width: 8),
            Text('Guía de tallas', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mide el contorno de pecho y cintura sobre una prenda ligera.', style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
            const SizedBox(height: 12),
            Table(
              border: TableBorder.all(color: const Color(0xFFE2E8F0)),
              children: const [
                TableRow(
                  decoration: BoxDecoration(color: Color(0xFFF1F5F9)),
                  children: [
                    TableCell(child: Padding(padding: EdgeInsets.all(6), child: Text('Talla', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)))),
                    TableCell(child: Padding(padding: EdgeInsets.all(6), child: Text('Pecho (cm)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)))),
                    TableCell(child: Padding(padding: EdgeInsets.all(6), child: Text('Cintura (cm)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)))),
                  ],
                ),
                TableRow(children: [
                  TableCell(child: Padding(padding: EdgeInsets.all(6), child: Text('S', style: TextStyle(fontSize: 11)))),
                  TableCell(child: Padding(padding: EdgeInsets.all(6), child: Text('86–92', style: TextStyle(fontSize: 11)))),
                  TableCell(child: Padding(padding: EdgeInsets.all(6), child: Text('74–80', style: TextStyle(fontSize: 11)))),
                ]),
                TableRow(children: [
                  TableCell(child: Padding(padding: EdgeInsets.all(6), child: Text('M', style: TextStyle(fontSize: 11)))),
                  TableCell(child: Padding(padding: EdgeInsets.all(6), child: Text('93–100', style: TextStyle(fontSize: 11)))),
                  TableCell(child: Padding(padding: EdgeInsets.all(6), child: Text('81–88', style: TextStyle(fontSize: 11)))),
                ]),
                TableRow(children: [
                  TableCell(child: Padding(padding: EdgeInsets.all(6), child: Text('L', style: TextStyle(fontSize: 11)))),
                  TableCell(child: Padding(padding: EdgeInsets.all(6), child: Text('101–108', style: TextStyle(fontSize: 11)))),
                  TableCell(child: Padding(padding: EdgeInsets.all(6), child: Text('89–96', style: TextStyle(fontSize: 11)))),
                ]),
                TableRow(children: [
                  TableCell(child: Padding(padding: EdgeInsets.all(6), child: Text('XL', style: TextStyle(fontSize: 11)))),
                  TableCell(child: Padding(padding: EdgeInsets.all(6), child: Text('109–116', style: TextStyle(fontSize: 11)))),
                  TableCell(child: Padding(padding: EdgeInsets.all(6), child: Text('97–104', style: TextStyle(fontSize: 11)))),
                ]),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Si tu medida está entre dos tallas, recomendamos elegir la superior para dotación industrial.',
              style: TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0047AB),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final esOferta = widget.producto.id % 3 == 0;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: FutureBuilder<CatalogoDetalle>(
        future: _futureCatalogo,
        builder: (context, snapshot) {
          final catalogo = snapshot.data ?? CatalogoDetalle.empty();
          final marca = catalogo.atributos['Marca'] ?? widget.producto.marca;
          final material = catalogo.atributos['Material'] ?? widget.producto.material;
          final proteccion = catalogo.atributos['Nivel_Proteccion'] ?? widget.producto.nivelProteccion;

          final colores = catalogo.variantes.map((v) => v.color).toSet().toList();
          final variantesDelColor = _varianteSeleccionada != null
              ? catalogo.variantes.where((v) => v.color == _varianteSeleccionada!.color).toList()
              : catalogo.variantes;

          final imagenMostrada = _imagenPreview ?? widget.producto.imagen;
          final bool tieneVariantes = catalogo.variantes.isNotEmpty;
          final bool estaAgotado = tieneVariantes
              ? (_varianteSeleccionada == null || _varianteSeleccionada!.stock <= 0)
              : widget.producto.stock <= 0;

          return ListView(
            controller: widget.scrollController,
            padding: const EdgeInsets.all(20),
            children: [
              // Barra superior de arrastre y cerrar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: esOferta ? const Color(0xFFE11D48) : const Color(0xFF20B2AA),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      esOferta ? '20% OFF' : (widget.producto.categoria.isNotEmpty ? widget.producto.categoria : 'General'),
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),

              // Imagen destacada
              Container(
                height: 220,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                ),
                clipBehavior: Clip.antiAlias,
                child: _ImagenResolverWidget(
                  imagen: imagenMostrada,
                  nombreProducto: widget.producto.nombre,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 8),

              // Miniaturas de imágenes si existen
              if (catalogo.imagenes.isNotEmpty)
                SizedBox(
                  height: 56,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      GestureDetector(
                        onTap: () => setState(() => _imagenPreview = widget.producto.imagen),
                        child: Container(
                          width: 56,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: _imagenPreview == widget.producto.imagen ? const Color(0xFF0047AB) : Colors.grey.shade300,
                              width: 2,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: _ImagenResolverWidget(imagen: widget.producto.imagen, nombreProducto: widget.producto.nombre),
                          ),
                        ),
                      ),
                      ...catalogo.imagenes.map((img) {
                        final sel = _imagenPreview == img.url;
                        return GestureDetector(
                          onTap: () => setState(() => _imagenPreview = img.url),
                          child: Container(
                            width: 56,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: sel ? const Color(0xFF0047AB) : Colors.grey.shade300,
                                width: 2,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: _ImagenResolverWidget(imagen: img.url, nombreProducto: widget.producto.nombre),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              const SizedBox(height: 14),

              // Título y Descripción
              Text(
                widget.producto.nombre,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0047AB)),
              ),
              const SizedBox(height: 4),
              Text(
                widget.producto.descripcion.isNotEmpty ? widget.producto.descripcion : 'Producto de dotación industrial de alta calidad.',
                style: const TextStyle(fontSize: 13.5, color: AppTheme.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 10),

              // Stock Real
              Text.rich(
                TextSpan(
                  text: 'Stock real: ',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  children: [
                    TextSpan(
                      text: '${_varianteSeleccionada?.stock ?? widget.producto.stock} unidades',
                      style: const TextStyle(fontWeight: FontWeight.normal, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Atributos
              if (marca != null || material != null || proteccion != null)
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    if (marca != null) Text('Marca: $marca', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                    if (material != null) Text('Material: $material', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                    if (proteccion != null) Text('Protección: $proteccion', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                  ],
                ),
              const SizedBox(height: 12),

              // Guía de Tallas Button
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0047AB),
                    side: const BorderSide(color: Color(0xFF0047AB)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  ),
                  icon: const Icon(Icons.straighten, size: 15),
                  label: const Text('Guía y recomendación de talla', style: TextStyle(fontSize: 12)),
                  onPressed: _mostrarGuiaTallas,
                ),
              ),
              const SizedBox(height: 16),

              // Variantes (Color / Talla)
              if (tieneVariantes) ...[
                const Text('Color', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: colores.map((c) {
                    final sel = _varianteSeleccionada?.color == c;
                    return ChoiceChip(
                      label: Text(c, style: TextStyle(fontSize: 12, color: sel ? Colors.white : const Color(0xFF0047AB))),
                      selected: sel,
                      selectedColor: const Color(0xFF0047AB),
                      onSelected: (selected) {
                        if (selected) {
                          setState(() {
                            final primera = catalogo.variantes.firstWhere(
                              (v) => v.color == c && v.stock > 0,
                              orElse: () => catalogo.variantes.firstWhere((v) => v.color == c),
                            );
                            _varianteSeleccionada = primera;
                            if (primera.imagen != null) _imagenPreview = primera.imagen;
                          });
                        }
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                const Text('Talla', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: variantesDelColor.map((v) {
                    final sel = _varianteSeleccionada?.id == v.id;
                    final agotada = v.stock <= 0;
                    return ChoiceChip(
                      label: Text('${v.talla} (${v.stock})', style: TextStyle(fontSize: 12, color: sel ? Colors.white : (agotada ? Colors.grey : const Color(0xFF0047AB)))),
                      selected: sel,
                      selectedColor: const Color(0xFF0047AB),
                      onSelected: agotada
                          ? null
                          : (selected) {
                              if (selected) {
                                setState(() {
                                  _varianteSeleccionada = v;
                                  if (v.imagen != null) _imagenPreview = v.imagen;
                                });
                              }
                            },
                    );
                  }).toList(),
                ),
              ] else ...[
                _SelectorTallasWidget(
                  tallaSeleccionada: _tallaManual,
                  onSeleccionar: (t) {
                    setState(() => _tallaManual = t);
                    widget.onSeleccionarTalla(t);
                  },
                ),
              ],
              const SizedBox(height: 20),

              // Precio Grande
              _PrecioWidget(producto: widget.producto, esOferta: esOferta, grande: true),
              const SizedBox(height: 16),

              // Botón Comprar Ahora
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: estaAgotado ? const Color(0xFF9CA3AF) : const Color(0xFF0047AB),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.add_shopping_cart, size: 18),
                  label: Text(
                    estaAgotado ? 'Agotado' : 'Comprar ahora',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  onPressed: estaAgotado
                      ? null
                      : () {
                          final prod = Producto(
                            id: widget.producto.id,
                            nombre: widget.producto.nombre,
                            tipo: widget.producto.tipo,
                            descripcion: widget.producto.descripcion,
                            precio: widget.producto.precio,
                            imagen: _varianteSeleccionada?.imagen ?? widget.producto.imagen,
                            categoria: widget.producto.categoria,
                            stock: _varianteSeleccionada?.stock ?? widget.producto.stock,
                            estado: widget.producto.estado,
                            categoriaId: widget.producto.categoriaId,
                            nivelProteccion: widget.producto.nivelProteccion,
                            material: widget.producto.material,
                            marca: widget.producto.marca,
                          );
                          widget.onAgregarAlCarrito(
                            prod,
                            _varianteSeleccionada?.talla ?? _tallaManual,
                            _varianteSeleccionada?.color ?? 'Único',
                          );
                        },
                ),
              ),
              const SizedBox(height: 12),

              // Compartir y Notificar
              Row(
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF16A34A),
                      side: const BorderSide(color: Color(0xFF16A34A)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.share, size: 16),
                    label: const Text('Compartir', style: TextStyle(fontSize: 12)),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Enlace copiado para compartir: ${widget.producto.nombre}')),
                      );
                    },
                  ),
                  if (widget.producto.stock <= 0) ...[
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.grey.shade700,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.notifications_none, size: 16),
                      label: const Text('Avisarme', style: TextStyle(fontSize: 12)),
                      onPressed: () => widget.onRegistrarAlerta(widget.producto),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 20),

              // Reseñas Verificadas
              const Divider(),
              const Text('Reseñas verificadas', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 8),
              if (catalogo.resenas.isEmpty)
                const Text('Aún no hay reseñas.', style: TextStyle(color: Colors.grey, fontSize: 12))
              else
                ...catalogo.resenas.take(3).map((r) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: List.generate(5, (i) => Icon(
                              i < r.calificacion ? Icons.star : Icons.star_border,
                              color: Colors.amber,
                              size: 14,
                            )),
                          ),
                          if (r.verificada)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(6)),
                              child: const Text('Compra verificada', style: TextStyle(color: Color(0xFF15803D), fontSize: 9.5, fontWeight: FontWeight.bold)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(r.comentario, style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                )),
              const SizedBox(height: 16),

              // También te puede interesar
              if (catalogo.relacionados.isNotEmpty || catalogo.juntos.isNotEmpty) ...[
                const Text('También te puede interesar:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [...catalogo.juntos, ...catalogo.relacionados].take(4).map((pRel) => ActionChip(
                    label: Text(pRel.nombre, style: const TextStyle(fontSize: 11.5, color: Color(0xFF0047AB))),
                    onPressed: () => widget.onAbrirOtroProducto(pRel),
                  )).toList(),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

enum AlertType { success, error, info }
