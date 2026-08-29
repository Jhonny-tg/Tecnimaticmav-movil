import 'package:flutter/material.dart';
import '../core/network/api_client.dart';
import '../models/producto_model.dart';

const List<String> kDefaultTallas = ['S', 'M', 'L', 'XL'];

class ProductoCard extends StatelessWidget {
  final Producto producto;
  final String tallaSeleccionada;
  final bool esFavorito;
  final bool enComparacion;
  final Function(String) onSeleccionarTalla;
  final VoidCallback onAlternarFavorito;
  final VoidCallback onAlternarComparacion;
  final VoidCallback onAbrirVistaRapida;
  final VoidCallback onAgregarAlCarrito;
  final VoidCallback onRegistrarAlerta;

  const ProductoCard({
    super.key,
    required this.producto,
    required this.tallaSeleccionada,
    required this.esFavorito,
    required this.enComparacion,
    required this.onSeleccionarTalla,
    required this.onAlternarFavorito,
    required this.onAlternarComparacion,
    required this.onAbrirVistaRapida,
    required this.onAgregarAlCarrito,
    required this.onRegistrarAlerta,
  });

  bool get esOferta => producto.id % 3 == 0;
  double get precioOriginal => (producto.precio * 1.25).roundToDouble();

  Widget _resolverImagen(String? imagen, String nombre) {
    final nameLower = nombre.toLowerCase();
    if (imagen != null && imagen.startsWith('http')) {
      return Image.network(
        imagen,
        fit: BoxFit.cover,
        errorBuilder: (ctx, err, stack) => _fallbackLocal(nameLower),
      );
    }
    if (imagen != null && imagen.isNotEmpty && !imagen.contains('/') && !imagen.endsWith('.jpg') && !imagen.endsWith('.png')) {
      final serverUrl = '${ApiClient.baseUrl}/uploads/$imagen';
      return Image.network(
        serverUrl,
        fit: BoxFit.cover,
        errorBuilder: (ctx, err, stack) => _fallbackLocal(nameLower),
      );
    }
    return _fallbackLocal(nameLower);
  }

  Widget _fallbackLocal(String nameLower) {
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
      fit: BoxFit.cover,
      errorBuilder: (ctx, err, stack) => const Icon(Icons.shield_outlined, size: 36, color: Color(0xFF20B2AA)),
    );
  }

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
          Stack(
            children: [
              SizedBox(
                height: 140,
                width: double.infinity,
                child: _resolverImagen(producto.imagen, producto.nombre),
              ),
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
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFF20B2AA), width: 3)),
              ),
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    producto.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0047AB)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    producto.descripcion.isNotEmpty ? producto.descripcion : 'Dotación industrial.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10, color: Colors.grey.shade600, height: 1.3),
                  ),
                  const SizedBox(height: 6),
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
                  Row(
                    children: [
                      const Text('Talla: ', style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                      Expanded(
                        child: SizedBox(
                          height: 22,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: kDefaultTallas.length,
                            itemBuilder: (context, index) {
                              final talla = kDefaultTallas[index];
                              final isSelected = tallaSeleccionada == talla;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 3),
                                  child: InkWell(
                                    onTap: () => onSeleccionarTalla(talla),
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
                              },
                            ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      if (esOferta)
                        Padding(
                          padding: const EdgeInsets.only(right: 4.0),
                          child: Text(
                            r'$' + precioOriginal.toStringAsFixed(0),
                            style: TextStyle(
                              decoration: TextDecoration.lineThrough,
                              color: Colors.grey.shade500,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                      Text(
                        r'$' + producto.precio.toStringAsFixed(0),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: esOferta ? const Color(0xFFE11D48) : const Color(0xFF0047AB),
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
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
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: enComparacion ? const Color(0xFF0047AB) : Colors.grey.shade700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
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
