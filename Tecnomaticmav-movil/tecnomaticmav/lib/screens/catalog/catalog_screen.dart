import 'package:flutter/material.dart';
import '../../core/session/session_manager.dart';
import '../../core/theme/app_theme.dart';
import '../../models/producto_model.dart';
import '../../models/categoria_model.dart';
import '../../models/catalogo_detalle_model.dart';
import '../../services/producto_service.dart';
import '../../core/network/api_client.dart';
import '../cart/cart_screen.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final ProductoService _productoService = ProductoService();
  final SessionManager _sessionManager = SessionManager();

  List<Producto> _todosProductos = [];
  List<Producto> _productosFiltrados = [];
  List<Categoria> _categorias = [];
  
  bool _isLoading = true;
  String _busqueda = '';
  String _categoriaSeleccionada = 'Todas';
  String _orden = 'default';
  
  // Filtros Avanzados
  bool _soloDisponibles = false;
  String _proteccionSeleccionada = '';
  String _materialSeleccionado = '';
  String _marcaSeleccionada = '';
  final TextEditingController _precioMinController = TextEditingController();
  final TextEditingController _precioMaxController = TextEditingController();

  // Favoritos (En memoria para esta sesión)
  final Set<int> _favoritos = {};
  bool _soloFavoritos = false;

  // Comparación (máximo 3 productos)
  final List<Producto> _comparacion = [];

  // Tallas seleccionadas por producto
  final Map<int, String> _tallasSeleccionadas = {};

  @override
  void initState() {
    super.initState();
    _cargarDatosIniciales();
  }

  @override
  void dispose() {
    _precioMinController.dispose();
    _precioMaxController.dispose();
    super.dispose();
  }

  Future<void> _cargarDatosIniciales() async {
    setState(() => _isLoading = true);
    try {
      final productos = await _productoService.obtenerProductos();
      final cats = await _productoService.obtenerCategorias();
      
      setState(() {
        _todosProductos = productos;
        _categorias = cats;
        _aplicarFiltros();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al conectar: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _aplicarFiltros() {
    List<Producto> filtrados = _todosProductos.where((p) {
      final texto = _busqueda.toLowerCase();
      final coincideBusqueda = p.nombre.toLowerCase().contains(texto) ||
          p.descripcion.toLowerCase().contains(texto);
      
      final coincideCategoria = _categoriaSeleccionada == 'Todas' ||
          p.categoria == _categoriaSeleccionada;
          
      final coincideFavoritos = !_soloFavoritos || _favoritos.contains(p.id);
      
      final coincideDisponible = !_soloDisponibles || p.stock > 0;
      
      final coincideProteccion = _proteccionSeleccionada.isEmpty ||
          p.nivelProteccion == _proteccionSeleccionada;
          
      final coincideMaterial = _materialSeleccionado.isEmpty ||
          p.material == _materialSeleccionado;
          
      final coincideMarca = _marcaSeleccionada.isEmpty ||
          p.marca == _marcaSeleccionada;

      double? minPrecio = double.tryParse(_precioMinController.text);
      double? maxPrecio = double.tryParse(_precioMaxController.text);
      final coincideMinPrecio = minPrecio == null || p.precio >= minPrecio;
      final coincideMaxPrecio = maxPrecio == null || p.precio <= maxPrecio;

      return coincideBusqueda &&
          coincideCategoria &&
          coincideFavoritos &&
          coincideDisponible &&
          coincideProteccion &&
          coincideMaterial &&
          coincideMarca &&
          coincideMinPrecio &&
          coincideMaxPrecio;
    }).toList();

    // Ordenar
    if (_orden == 'precio-asc') {
      filtrados.sort((a, b) => a.precio.compareTo(b.precio));
    } else if (_orden == 'precio-desc') {
      filtrados.sort((a, b) => b.precio.compareTo(a.precio));
    }

    setState(() {
      _productosFiltrados = filtrados;
    });
  }

  void _alternarFavorito(int id) {
    setState(() {
      if (_favoritos.contains(id)) {
        _favoritos.remove(id);
      } else {
        _favoritos.add(id);
      }
      _aplicarFiltros();
    });
  }

  String _tallaDe(Producto p) {
    return _tallasSeleccionadas[p.id] ?? 'M';
  }

  void _seleccionarTalla(Producto p, String talla) {
    setState(() {
      _tallasSeleccionadas[p.id] = talla;
    });
  }

  bool _esOferta(Producto p) {
    return p.id % 3 == 0;
  }

  double _precioOriginal(Producto p) {
    return (p.precio * 1.25).roundToDouble();
  }

  void _agregarAlCarritoLocal(Producto p, {String? tallaForzada, String color = 'Único'}) {
    final talla = tallaForzada ?? _tallaDe(p);
    
    setState(() {
      _sessionManager.agregarAlCarrito(p, talla, color);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('¡${p.nombre} (Talla $talla) agregado al carrito!'),
        backgroundColor: Colors.teal,
        action: SnackBarAction(
          label: 'Ir al Carrito',
          textColor: Colors.white,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const CartScreen()),
            );
          },
        ),
      ),
    );
  }

  void _alternarComparacion(Producto p) {
    setState(() {
      final index = _comparacion.indexWhere((item) => item.id == p.id);
      if (index >= 0) {
        _comparacion.removeAt(index);
      } else {
        if (_comparacion.length >= 3) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Máximo 3 productos'),
              content: const Text('Quita uno de la comparación para añadir otro.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Entendido'),
                ),
              ],
            ),
          );
        } else {
          _comparacion.add(p);
        }
      }
    });
  }

  Widget resolverImagen(String? imagen, String nombre, {double? width, double? height, BoxFit fit = BoxFit.cover}) {
    final nameLower = nombre.toLowerCase();
    
    if (imagen != null && imagen.startsWith('http')) {
      return Image.network(
        imagen,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _fallbackLocal(nameLower, width, height, fit),
      );
    }
    
    if (imagen != null && imagen.isNotEmpty && !imagen.contains('/') && !imagen.endsWith('.jpg') && !imagen.endsWith('.png')) {
      final serverUrl = '${ApiClient.baseUrl}/uploads/$imagen';
      return Image.network(
        serverUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _fallbackLocal(nameLower, width, height, fit),
      );
    }
    
    return _fallbackLocal(nameLower, width, height, fit);
  }

  Widget _fallbackLocal(String nameLower, double? width, double? height, BoxFit fit) {
    String assetName = 'assets/images/chalecos.jpg';
    if (nameLower.contains('bota')) {
      assetName = 'assets/images/botas.jpg';
    } else if (nameLower.contains('guante')) {
      assetName = 'assets/images/guantes.jpg';
    } else if (nameLower.contains('casco')) {
      assetName = 'assets/images/cascos.jpg';
    } else if (nameLower.contains('chaleco')) {
      assetName = 'assets/images/chalecos.jpg';
    } else if (nameLower.contains('camisa') || nameLower.contains('chaqueta')) {
      assetName = 'assets/images/camisas.jpg';
    } else if (nameLower.contains('pantalon')) {
      assetName = 'assets/images/pantalones.jpg';
    }
    
    return Image.asset(
      assetName,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => const Icon(Icons.image, size: 40),
    );
  }

  // DIÁLOGOS Y HOJAS DESPLEGABLES
  void _mostrarFiltrosAvanzados() {
    // Obtener valores únicos de atributos
    final marcas = _todosProductos.map((p) => p.marca).whereType<String>().toSet().toList();
    final materiales = _todosProductos.map((p) => p.material).whereType<String>().toSet().toList();
    final protecciones = _todosProductos.map((p) => p.nivelProteccion).whereType<String>().toSet().toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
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
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                      ),
                      TextButton(
                        onPressed: () {
                          setSheetState(() {
                            _soloDisponibles = false;
                            _proteccionSeleccionada = '';
                            _materialSeleccionado = '';
                            _marcaSeleccionada = '';
                            _precioMinController.clear();
                            _precioMaxController.clear();
                          });
                          setState(() {
                            _aplicarFiltros();
                          });
                        },
                        child: const Text('Limpiar Todo'),
                      ),
                    ],
                  ),
                  const Divider(),
                  const SizedBox(height: 10),
                  
                  // Solo Disponibles Switch
                  SwitchListTile(
                    title: const Text('Solo productos disponibles', style: TextStyle(fontSize: 14)),
                    value: _soloDisponibles,
                    activeThumbColor: Colors.teal,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (val) {
                      setSheetState(() => _soloDisponibles = val);
                      setState(() => _aplicarFiltros());
                    },
                  ),
                  
                  // Marca Dropdown
                  const Text('Marca', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  DropdownButtonFormField<String>(
                    initialValue: _marcaSeleccionada.isEmpty ? null : _marcaSeleccionada,
                    decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0)),
                    hint: const Text('Seleccionar Marca'),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('Todas')),
                      ...marcas.map((m) => DropdownMenuItem(value: m, child: Text(m))),
                    ],
                    onChanged: (val) {
                      setSheetState(() => _marcaSeleccionada = val ?? '');
                      setState(() => _aplicarFiltros());
                    },
                  ),
                  const SizedBox(height: 12),

                  // Material Dropdown
                  const Text('Material', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  DropdownButtonFormField<String>(
                    initialValue: _materialSeleccionado.isEmpty ? null : _materialSeleccionado,
                    decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0)),
                    hint: const Text('Seleccionar Material'),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('Todos')),
                      ...materiales.map((m) => DropdownMenuItem(value: m, child: Text(m))),
                    ],
                    onChanged: (val) {
                      setSheetState(() => _materialSeleccionado = val ?? '');
                      setState(() => _aplicarFiltros());
                    },
                  ),
                  const SizedBox(height: 12),

                  // Protección Dropdown
                  const Text('Nivel de Protección', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  DropdownButtonFormField<String>(
                    initialValue: _proteccionSeleccionada.isEmpty ? null : _proteccionSeleccionada,
                    decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0)),
                    hint: const Text('Seleccionar Nivel'),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('Todos')),
                      ...protecciones.map((m) => DropdownMenuItem(value: m, child: Text(m))),
                    ],
                    onChanged: (val) {
                      setSheetState(() => _proteccionSeleccionada = val ?? '');
                      setState(() => _aplicarFiltros());
                    },
                  ),
                  const SizedBox(height: 16),

                  // Rango de Precios
                  const Text('Rango de Precios', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _precioMinController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Precio mín.',
                            prefixText: r'$',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          ),
                          onChanged: (val) => setState(() => _aplicarFiltros()),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _precioMaxController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Precio máx.',
                            prefixText: r'$',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          ),
                          onChanged: (val) => setState(() => _aplicarFiltros()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  // Botón Cerrar
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Aplicar Filtros', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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

  void _mostrarComparador() {
    if (_comparacion.isEmpty) return;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Comparador de Productos'),
              IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                child: DataTable(
                  columns: [
                    const DataColumn(label: Text('Atributo', style: TextStyle(fontWeight: FontWeight.bold))),
                    ..._comparacion.map((p) => DataColumn(
                      label: SizedBox(
                        width: 120,
                        child: Text(
                          p.nombre, 
                          maxLines: 1, 
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold)
                        ),
                      ),
                    )),
                  ],
                  rows: [
                    // Fila Precio
                    DataRow(cells: [
                      const DataCell(Text('Precio')),
                      ..._comparacion.map((p) => DataCell(Text('\$${p.precio.toStringAsFixed(0)}'))),
                    ]),
                    // Fila Categoría
                    DataRow(cells: [
                      const DataCell(Text('Categoría')),
                      ..._comparacion.map((p) => DataCell(Text(p.categoria))),
                    ]),
                    // Fila Marca
                    DataRow(cells: [
                      const DataCell(Text('Marca')),
                      ..._comparacion.map((p) => DataCell(Text(p.marca ?? '—'))),
                    ]),
                    // Fila Material
                    DataRow(cells: [
                      const DataCell(Text('Material')),
                      ..._comparacion.map((p) => DataCell(Text(p.material ?? '—'))),
                    ]),
                    // Fila Protección
                    DataRow(cells: [
                      const DataCell(Text('Protección')),
                      ..._comparacion.map((p) => DataCell(Text(p.nivelProteccion ?? '—'))),
                    ]),
                    // Fila Stock
                    DataRow(cells: [
                      const DataCell(Text('Stock')),
                      ..._comparacion.map((p) => DataCell(Text('${p.stock} uds'))),
                    ]),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() {
                  _comparacion.clear();
                });
                Navigator.pop(context);
              },
              child: const Text('Limpiar Comparación', style: TextStyle(color: Colors.red)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

  void _registrarAlertaReposicion(Producto p) async {
    final TextEditingController emailController = TextEditingController(
      text: _sessionManager.usuarioActual?.correo ?? '',
    );

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Aviso de reposición'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Te avisaremos al correo cuando repongamos stock de:\n${p.nombre}'),
              const SizedBox(height: 16),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: 'Correo electrónico',
                  hintText: 'tu@correo.com',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
              onPressed: () async {
                final correo = emailController.text.trim();
                if (correo.isEmpty || !correo.contains('@')) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Por favor ingresa un correo válido')),
                  );
                  return;
                }
                
                Navigator.pop(context);
                final res = await _productoService.registrarAlertaReposicion(p.id, correo);
                
                if (context.mounted) {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text(res['success'] ? 'Listo' : 'No se pudo registrar'),
                      content: Text(res['message']),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
                      ],
                    ),
                  );
                }
              },
              child: const Text('Avisarme', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _abrirVistaRapida(Producto producto) async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.9,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (context, scrollController) {
            return _VistaRapidaBottomSheet(
              producto: producto,
              scrollController: scrollController,
              productoService: _productoService,
              onAgregarAlCarrito: (p, talla, color) {
                _agregarAlCarritoLocal(p, tallaForzada: talla, color: color);
              },
              onRegistrarAlerta: _registrarAlertaReposicion,
              resolverImagen: resolverImagen,
            );
          },
        );
      },
    );
  }

  // WIDGETS DE RENDERIZADO
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catálogo de Productos'),
        actions: [
          IconButton(
            icon: const Icon(Icons.shopping_cart),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CartScreen()),
              );
            },
            tooltip: 'Ver Carrito',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _cargarDatosIniciales,
            tooltip: 'Actualizar',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // BUSCADOR, FILTROS Y SORT
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.search),
                                hintText: 'Buscar producto...',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                              ),
                              onChanged: (val) {
                                setState(() {
                                  _busqueda = val;
                                  _aplicarFiltros();
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.filter_list, color: AppTheme.primaryColor),
                            onPressed: _mostrarFiltrosAvanzados,
                            tooltip: 'Filtros Avanzados',
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      
                      // CATEGORÍAS (Horizontal Scroll)
                      SizedBox(
                        height: 38,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4.0),
                              child: ChoiceChip(
                                label: const Text('Todas'),
                                selected: _categoriaSeleccionada == 'Todas',
                                onSelected: (selected) {
                                  if (selected) {
                                    setState(() {
                                      _categoriaSeleccionada = 'Todas';
                                      _aplicarFiltros();
                                    });
                                  }
                                },
                              ),
                            ),
                            ..._categorias.map((cat) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                                child: ChoiceChip(
                                  label: Text(cat.nombre),
                                  selected: _categoriaSeleccionada == cat.nombre,
                                  onSelected: (selected) {
                                    if (selected) {
                                      setState(() {
                                        _categoriaSeleccionada = cat.nombre;
                                        _aplicarFiltros();
                                      });
                                    }
                                  },
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),

                      // SORT Y FAVORITOS CONTROLES
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Botón Favoritos
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _soloFavoritos ? Colors.white : const Color(0xFFE11D48),
                              backgroundColor: _soloFavoritos ? const Color(0xFFE11D48) : Colors.transparent,
                              side: const BorderSide(color: Color(0xFFE11D48)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                            ),
                            icon: Icon(_soloFavoritos ? Icons.favorite : Icons.favorite_border, size: 16),
                            label: const Text('Ver Favoritos', style: TextStyle(fontSize: 12)),
                            onPressed: () {
                              setState(() {
                                _soloFavoritos = !_soloFavoritos;
                                _aplicarFiltros();
                              });
                            },
                          ),
                          
                          // Dropdown Orden
                          DropdownButton<String>(
                            value: _orden,
                            items: const [
                              DropdownMenuItem(value: 'default', child: Text('Ordenar por relevancia', style: TextStyle(fontSize: 12))),
                              DropdownMenuItem(value: 'precio-asc', child: Text('Precio: Menor a Mayor', style: TextStyle(fontSize: 12))),
                              DropdownMenuItem(value: 'precio-desc', child: Text('Precio: Mayor a Menor', style: TextStyle(fontSize: 12))),
                            ],
                            underline: const SizedBox(),
                            onChanged: (val) {
                              setState(() {
                                _orden = val ?? 'default';
                                _aplicarFiltros();
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // GRILLA DE PRODUCTOS
                Expanded(
                  child: _productosFiltrados.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.shopping_bag_outlined, size: 60, color: Colors.grey.shade400),
                              const SizedBox(height: 12),
                              const Text('No hay productos con los filtros actuales', style: TextStyle(color: Colors.grey)),
                            ],
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.all(10),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 0.52,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                          ),
                          itemCount: _productosFiltrados.length,
                          itemBuilder: (context, index) {
                            final p = _productosFiltrados[index];
                            final oferta = _esOferta(p);
                            final fav = _favoritos.contains(p.id);
                            final comp = _comparacion.any((item) => item.id == p.id);

                            return Card(
                              elevation: 2,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Imagen y Tags
                                  Stack(
                                    children: [
                                      SizedBox(
                                        height: 130,
                                        width: double.infinity,
                                        child: resolverImagen(p.imagen, p.nombre),
                                      ),
                                      
                                      // Oferta o Categoria tag
                                      Positioned(
                                        top: 8,
                                        left: 8,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: oferta ? const Color(0xFFE11D48) : Colors.teal,
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            oferta ? '20% OFF' : p.categoria,
                                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ),

                                      // Botón Favorito
                                      Positioned(
                                        top: 4,
                                        right: 4,
                                        child: CircleAvatar(
                                          backgroundColor: Colors.white.withValues(alpha: 0.8),
                                          radius: 16,
                                          child: IconButton(
                                            icon: Icon(fav ? Icons.favorite : Icons.favorite_border, size: 16),
                                            color: const Color(0xFFE11D48),
                                            padding: EdgeInsets.zero,
                                            onPressed: () => _alternarFavorito(p.id),
                                          ),
                                        ),
                                      ),

                                      // Botón Vista rápida
                                      Positioned(
                                        bottom: 8,
                                        left: 0,
                                        right: 0,
                                        child: Center(
                                          child: ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.85),
                                              foregroundColor: Colors.white,
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                              minimumSize: Size.zero,
                                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                            ),
                                            icon: const Icon(Icons.remove_red_eye, size: 12),
                                            label: const Text('Vista rápida', style: TextStyle(fontSize: 10)),
                                            onPressed: () => _abrirVistaRapida(p),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),

                                  // Datos del Producto
                                  Padding(
                                    padding: const EdgeInsets.all(8.0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // Nombre
                                        Text(
                                          p.nombre,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primaryColor),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        // Descripción
                                        Text(
                                          p.descripcion,
                                          style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 6),

                                        // Badge Stock
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: p.stock > 10
                                                ? Colors.green.shade50
                                                : p.stock > 0
                                                    ? Colors.amber.shade50
                                                    : Colors.red.shade50,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            p.stock > 10
                                                ? 'Disponible (${p.stock} uds)'
                                                : p.stock > 0
                                                    ? '¡Pocas unidades! (${p.stock} uds)'
                                                    : 'Agotado',
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.bold,
                                              color: p.stock > 10
                                                  ? Colors.green.shade700
                                                  : p.stock > 0
                                                      ? Colors.amber.shade800
                                                      : Colors.red.shade700,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 6),

                                        // Talla Selector Rápido
                                        Row(
                                          children: [
                                            const Text('Talla: ', style: TextStyle(fontSize: 10, color: Colors.grey)),
                                            Expanded(
                                              child: SizedBox(
                                                height: 20,
                                                child: ListView(
                                                  scrollDirection: Axis.horizontal,
                                                  children: ['S', 'M', 'L', 'XL'].map((talla) {
                                                    final sel = _tallaDe(p) == talla;
                                                    return Padding(
                                                      padding: const EdgeInsets.only(right: 2.0),
                                                      child: InkWell(
                                                        onTap: () => _seleccionarTalla(p, talla),
                                                        child: Container(
                                                          width: 20,
                                                          alignment: Alignment.center,
                                                          decoration: BoxDecoration(
                                                            shape: BoxShape.circle,
                                                            color: sel ? AppTheme.primaryColor : Colors.white,
                                                            border: Border.all(color: sel ? AppTheme.primaryColor : Colors.grey.shade300),
                                                          ),
                                                          child: Text(
                                                            talla,
                                                            style: TextStyle(
                                                              fontSize: 9,
                                                              fontWeight: FontWeight.bold,
                                                              color: sel ? Colors.white : Colors.grey.shade700,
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
                                        ),
                                        const SizedBox(height: 6),

                                        // Precios
                                        Row(
                                          children: [
                                            if (oferta)
                                              Text(
                                                '\$${_precioOriginal(p).toStringAsFixed(0)} ',
                                                style: const TextStyle(
                                                  decoration: TextDecoration.lineThrough,
                                                  color: Colors.grey,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            Text(
                                              '\$${p.precio.toStringAsFixed(0)}',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: oferta ? Colors.red.shade700 : AppTheme.primaryColor,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),

                                        // Botón Comparar
                                        SizedBox(
                                          width: double.infinity,
                                          height: 24,
                                          child: OutlinedButton(
                                            style: OutlinedButton.styleFrom(
                                              side: BorderSide(color: comp ? AppTheme.primaryColor : Colors.grey.shade300),
                                              backgroundColor: comp ? AppTheme.primaryColor.withValues(alpha: 0.1) : Colors.white,
                                              padding: EdgeInsets.zero,
                                            ),
                                            onPressed: () => _alternarComparacion(p),
                                            child: Text(
                                              comp ? 'En comparación' : 'Comparar',
                                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),

                                        // Botón Agregar o Alerta
                                        p.stock > 0
                                            ? SizedBox(
                                                width: double.infinity,
                                                height: 32,
                                                child: ElevatedButton(
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: AppTheme.primaryColor,
                                                    padding: EdgeInsets.zero,
                                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                  ),
                                                  onPressed: () => _agregarAlCarritoLocal(p),
                                                  child: const Row(
                                                    mainAxisAlignment: MainAxisAlignment.center,
                                                    children: [
                                                      Icon(Icons.add_shopping_cart, size: 14, color: Colors.white),
                                                      SizedBox(width: 4),
                                                      Text('Añadir', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                                                    ],
                                                  ),
                                                ),
                                              )
                                            : Row(
                                                children: [
                                                  Expanded(
                                                    child: SizedBox(
                                                      height: 32,
                                                      child: ElevatedButton(
                                                        style: ElevatedButton.styleFrom(
                                                          backgroundColor: Colors.grey.shade400,
                                                          padding: EdgeInsets.zero,
                                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                        ),
                                                        onPressed: null,
                                                        child: const Text('Agotado', style: TextStyle(color: Colors.white, fontSize: 11)),
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  CircleAvatar(
                                                    radius: 16,
                                                    backgroundColor: Colors.teal.shade50,
                                                    child: IconButton(
                                                      icon: const Icon(Icons.notifications_none, size: 14, color: Colors.teal),
                                                      padding: EdgeInsets.zero,
                                                      onPressed: () => _registrarAlertaReposicion(p),
                                                      tooltip: 'Avisarme al reponer',
                                                    ),
                                                  ),
                                                ],
                                              ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      // Comparación Barra Flotante
      floatingActionButton: _comparacion.isNotEmpty
          ? FloatingActionButton.extended(
              backgroundColor: AppTheme.accentColor,
              onPressed: _mostrarComparador,
              icon: const Icon(Icons.compare_arrows, color: Colors.white),
              label: Text(
                'Comparar (${_comparacion.length})',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            )
          : null,
    );
  }
}

// BOTTOM SHEET DE VISTA RÁPIDA (Contiene Variants, Comentarios, Recomendados)
class _VistaRapidaBottomSheet extends StatefulWidget {
  final Producto producto;
  final ScrollController scrollController;
  final ProductoService productoService;
  final Function(Producto, String?, String) onAgregarAlCarrito;
  final Function(Producto) onRegistrarAlerta;
  final Widget Function(String?, String, {double? width, double? height, BoxFit fit}) resolverImagen;

  const _VistaRapidaBottomSheet({
    required this.producto,
    required this.scrollController,
    required this.productoService,
    required this.onAgregarAlCarrito,
    required this.onRegistrarAlerta,
    required this.resolverImagen,
  });

  @override
  State<_VistaRapidaBottomSheet> createState() => _VistaRapidaBottomSheetState();
}

class _VistaRapidaBottomSheetState extends State<_VistaRapidaBottomSheet> {
  late Future<CatalogoDetalle> _futureDetalle;
  ProductoVariante? _varianteSeleccionada;
  String _tallaManual = 'M';
  String? _imagenDestacada;

  @override
  void initState() {
    super.initState();
    _cargarDetalles();
  }

  void _cargarDetalles() {
    setState(() {
      _futureDetalle = widget.productoService.obtenerDetalleCatalogo(widget.producto.id).then((detalle) {
        // Seleccionar la primera variante con stock
        if (detalle.variantes.isNotEmpty) {
          final varianteActiva = detalle.variantes.firstWhere(
            (v) => v.stock > 0,
            orElse: () => detalle.variantes.first,
          );
          _varianteSeleccionada = varianteActiva;
          _imagenDestacada = varianteActiva.imagen;
        }
        return detalle;
      });
    });
  }

  bool _esOferta(Producto p) {
    return p.id % 3 == 0;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: FutureBuilder<CatalogoDetalle>(
        future: _futureDetalle,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          final detalle = snapshot.data ?? CatalogoDetalle.empty();
          final marca = detalle.atributos['Marca'] ?? widget.producto.marca ?? 'Genérico';
          final material = detalle.atributos['Material'] ?? widget.producto.material ?? 'Sintético';
          final proteccion = detalle.atributos['Nivel_Proteccion'] ?? widget.producto.nivelProteccion ?? 'Básico';
          final oferta = _esOferta(widget.producto);

          // Agrupar colores únicos
          final colores = detalle.variantes.map((v) => v.color).toSet().toList();
          // Tallas para el color seleccionado
          final tallasParaColorSelected = _varianteSeleccionada != null
              ? detalle.variantes.where((v) => v.color == _varianteSeleccionada!.color).toList()
              : [];

          final imagenActual = _imagenDestacada ?? widget.producto.imagen;

          return ListView(
            controller: widget.scrollController,
            padding: const EdgeInsets.all(20),
            children: [
              // Barra de arrastre superior
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Imagen Principal
              Container(
                height: 220,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: Colors.grey.shade50,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: widget.resolverImagen(imagenActual, widget.producto.nombre, fit: BoxFit.contain),
                ),
              ),
              const SizedBox(height: 8),

              // Carrusel de miniaturas adicionales
              if (detalle.imagenes.isNotEmpty)
                SizedBox(
                  height: 54,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      // Imagen del producto por defecto
                      GestureDetector(
                        onTap: () => setState(() => _imagenDestacada = widget.producto.imagen),
                        child: Container(
                          width: 54,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            border: Border.all(color: _imagenDestacada == widget.producto.imagen ? Colors.blue : Colors.grey.shade300, width: 2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: widget.resolverImagen(widget.producto.imagen, widget.producto.nombre),
                        ),
                      ),
                      // Imágenes de catálogo
                      ...detalle.imagenes.map((img) {
                        final esSeleccionada = _imagenDestacada == img.url;
                        return GestureDetector(
                          onTap: () => setState(() => _imagenDestacada = img.url),
                          child: Container(
                            width: 54,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              border: Border.all(color: esSeleccionada ? Colors.blue : Colors.grey.shade300, width: 2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: widget.resolverImagen(img.url, widget.producto.nombre),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              const SizedBox(height: 16),

              // Info Básica
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: oferta ? Colors.red : Colors.blue.shade900,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      oferta ? '20% OFF' : widget.producto.categoria,
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Text(
                    'Stock: ${widget.producto.stock} uds',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              
              Text(
                widget.producto.nombre,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
              ),
              const SizedBox(height: 4),

              Text(
                widget.producto.descripcion,
                style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 12),

              // Atributos
              const Text('Especificaciones:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    _buildAttrRow('Marca', marca),
                    const Divider(),
                    _buildAttrRow('Material', material),
                    const Divider(),
                    _buildAttrRow('Protección', proteccion),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Guía de Tallas Button
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _mostrarGuiaTallas(context),
                  icon: const Icon(Icons.straighten, size: 16, color: Colors.teal),
                  label: const Text('Guía y recomendación de talla', style: TextStyle(color: Colors.teal, fontWeight: FontWeight.bold, fontSize: 13)),
                ),
              ),

              // Variante Color / Talla
              if (detalle.variantes.isNotEmpty) ...[
                const Text('Color:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: colores.map((color) {
                    final sel = _varianteSeleccionada?.color == color;
                    return ChoiceChip(
                      label: Text(color),
                      selected: sel,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() {
                            final primeraConStock = detalle.variantes.firstWhere(
                              (v) => v.color == color && v.stock > 0,
                              orElse: () => detalle.variantes.firstWhere((v) => v.color == color),
                            );
                            _varianteSeleccionada = primeraConStock;
                            if (primeraConStock.imagen != null) {
                              _imagenDestacada = primeraConStock.imagen;
                            }
                          });
                        }
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                const Text('Talla:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: tallasParaColorSelected.map((variante) {
                    final sel = _varianteSeleccionada?.id == variante.id;
                    final sinStock = variante.stock <= 0;
                    return ChoiceChip(
                      label: Text('${variante.talla} (${variante.stock})'),
                      selected: sel,
                      selectedColor: AppTheme.primaryColor,
                      labelStyle: TextStyle(
                        color: sel ? Colors.white : (sinStock ? Colors.grey : Colors.black),
                      ),
                      onSelected: sinStock
                          ? null
                          : (selected) {
                              if (selected) {
                                setState(() {
                                  _varianteSeleccionada = variante;
                                  if (variante.imagen != null) {
                                    _imagenDestacada = variante.imagen;
                                  }
                                });
                              }
                            },
                    );
                  }).toList(),
                ),
              ] else ...[
                // Selector por defecto S M L XL
                const Text('Talla:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: ['S', 'M', 'L', 'XL'].map((t) {
                    final sel = _tallaManual == t;
                    return ChoiceChip(
                      label: Text(t),
                      selected: sel,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() => _tallaManual = t);
                        }
                      },
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 20),

              // Precio Grande
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (oferta)
                    Text(
                      '\$${(widget.producto.precio * 1.25).toStringAsFixed(0)} ',
                      style: const TextStyle(
                        decoration: TextDecoration.lineThrough,
                        color: Colors.grey,
                        fontSize: 16,
                      ),
                    ),
                  Text(
                    '\$${widget.producto.precio.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: oferta ? Colors.red.shade700 : AppTheme.primaryColor,
                      fontSize: 26,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Botón Comprar ahora y Compartir
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: (detalle.variantes.isNotEmpty && (_varianteSeleccionada == null || _varianteSeleccionada!.stock <= 0)) ||
                                (detalle.variantes.isEmpty && widget.producto.stock <= 0)
                            ? null
                            : () {
                                final color = _varianteSeleccionada?.color ?? 'Único';
                                final talla = _varianteSeleccionada?.talla ?? _tallaManual;
                                widget.onAgregarAlCarrito(widget.producto, talla, color);
                                Navigator.pop(context);
                              },
                        child: const Text('Comprar ahora', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  
                  // WhatsApp Share
                  Container(
                    height: 48,
                    width: 48,
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.share, color: Colors.green),
                      onPressed: () {
                        // Compartir WhatsApp
                        final msj = 'Mira este producto en Tecnomatic: ${widget.producto.nombre} por \$${widget.producto.precio.toStringAsFixed(0)}';
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Compartiendo: $msj')),
                        );
                      },
                    ),
                  )
                ],
              ),
              const SizedBox(height: 24),

              // Reseñas
              Row(
                children: [
                  const Text('Reseñas verificadas', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(6)),
                    child: const Text('100% real', style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (detalle.resenas.isEmpty)
                const Text('Aún no hay reseñas para este producto.', style: TextStyle(color: Colors.grey, fontSize: 12))
              else
                Column(
                  children: detalle.resenas.take(3).map((resena) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(10)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: List.generate(5, (index) {
                                  return Icon(
                                    index < resena.calificacion ? Icons.star : Icons.star_border,
                                    color: Colors.amber,
                                    size: 14,
                                  );
                                }),
                              ),
                              if (resena.verificada)
                                const Text('Compra verificada', style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(resena.comentario, style: const TextStyle(fontSize: 12.5, color: Colors.black87)),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 24),

              // También te puede interesar
              if (detalle.relacionados.isNotEmpty || detalle.juntos.isNotEmpty) ...[
                const Text('También te puede interesar:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 8),
                SizedBox(
                  height: 110,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      ...detalle.relacionados.map((p) => _buildRecomendadoCard(context, p)),
                      ...detalle.juntos.map((p) => _buildRecomendadoCard(context, p)),
                    ],
                  ),
                ),
              ]
            ],
          );
        },
      ),
    );
  }

  Widget _buildAttrRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildRecomendadoCard(BuildContext context, Producto p) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        // Abrir el detalle del nuevo producto
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) {
            return DraggableScrollableSheet(
              initialChildSize: 0.9,
              minChildSize: 0.5,
              maxChildSize: 0.95,
              builder: (context, scrollController) {
                return _VistaRapidaBottomSheet(
                  producto: p,
                  scrollController: scrollController,
                  productoService: widget.productoService,
                  onAgregarAlCarrito: widget.onAgregarAlCarrito,
                  onRegistrarAlerta: widget.onRegistrarAlerta,
                  resolverImagen: widget.resolverImagen,
                );
              },
            );
          },
        );
      },
      child: Container(
        width: 100,
        margin: const EdgeInsets.only(right: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
                child: widget.resolverImagen(p.imagen, p.nombre, width: double.infinity),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(4.0),
              child: Text(
                p.nombre,
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _mostrarGuiaTallas(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Guía de tallas'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mide el contorno de pecho y cintura sobre una prenda ligera.', style: TextStyle(fontSize: 13)),
            const SizedBox(height: 10),
            Table(
              border: TableBorder.all(color: Colors.grey.shade300),
              children: const [
                TableRow(
                  decoration: BoxDecoration(color: Color(0xFFF0F0F0)),
                  children: [
                    TableCell(child: Padding(padding: EdgeInsets.all(4.0), child: Text('Talla', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)))),
                    TableCell(child: Padding(padding: EdgeInsets.all(4.0), child: Text('Pecho (cm)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)))),
                    TableCell(child: Padding(padding: EdgeInsets.all(4.0), child: Text('Cintura (cm)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)))),
                  ],
                ),
                TableRow(children: [
                  TableCell(child: Padding(padding: EdgeInsets.all(4.0), child: Text('S', style: TextStyle(fontSize: 11)))),
                  TableCell(child: Padding(padding: EdgeInsets.all(4.0), child: Text('86–92', style: TextStyle(fontSize: 11)))),
                  TableCell(child: Padding(padding: EdgeInsets.all(4.0), child: Text('74–80', style: TextStyle(fontSize: 11)))),
                ]),
                TableRow(children: [
                  TableCell(child: Padding(padding: EdgeInsets.all(4.0), child: Text('M', style: TextStyle(fontSize: 11)))),
                  TableCell(child: Padding(padding: EdgeInsets.all(4.0), child: Text('93–100', style: TextStyle(fontSize: 11)))),
                  TableCell(child: Padding(padding: EdgeInsets.all(4.0), child: Text('81–88', style: TextStyle(fontSize: 11)))),
                ]),
                TableRow(children: [
                  TableCell(child: Padding(padding: EdgeInsets.all(4.0), child: Text('L', style: TextStyle(fontSize: 11)))),
                  TableCell(child: Padding(padding: EdgeInsets.all(4.0), child: Text('101–108', style: TextStyle(fontSize: 11)))),
                  TableCell(child: Padding(padding: EdgeInsets.all(4.0), child: Text('89–96', style: TextStyle(fontSize: 11)))),
                ]),
                TableRow(children: [
                  TableCell(child: Padding(padding: EdgeInsets.all(4.0), child: Text('XL', style: TextStyle(fontSize: 11)))),
                  TableCell(child: Padding(padding: EdgeInsets.all(4.0), child: Text('109–116', style: TextStyle(fontSize: 11)))),
                  TableCell(child: Padding(padding: EdgeInsets.all(4.0), child: Text('97–104', style: TextStyle(fontSize: 11)))),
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
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
  }
}