import 'producto_model.dart';

class ProductoImagen {
  final int id;
  final String url;

  ProductoImagen({required this.id, required this.url});

  factory ProductoImagen.fromJson(Map<String, dynamic> json) {
    return ProductoImagen(
      id: int.tryParse((json['idProductoImagen'] ?? json['id'] ?? 0).toString()) ?? 0,
      url: json['Url_Imagen']?.toString() ?? json['url']?.toString() ?? '',
    );
  }
}

class ProductoVariante {
  final int id;
  final String color;
  final String talla;
  final int stock;
  final String? imagen;

  ProductoVariante({
    required this.id,
    required this.color,
    required this.talla,
    required this.stock,
    this.imagen,
  });

  factory ProductoVariante.fromJson(Map<String, dynamic> json) {
    return ProductoVariante(
      id: int.tryParse((json['idProductoVariante'] ?? json['id'] ?? 0).toString()) ?? 0,
      color: json['Color']?.toString() ?? json['color']?.toString() ?? 'Único',
      talla: json['Talla']?.toString() ?? json['talla']?.toString() ?? 'M',
      stock: int.tryParse((json['Stock'] ?? json['stock'] ?? 0).toString()) ?? 0,
      imagen: json['Imagen']?.toString() ?? json['imagen']?.toString(),
    );
  }
}

class Resena {
  final int id;
  final int calificacion;
  final bool verificada;
  final String comentario;

  Resena({
    required this.id,
    required this.calificacion,
    required this.verificada,
    required this.comentario,
  });

  factory Resena.fromJson(Map<String, dynamic> json) {
    // Verificada puede venir como int (0 o 1) o bool
    final rawVerificada = json['Verificada'] ?? json['verificada'] ?? false;
    final isVerificada = rawVerificada is bool 
        ? rawVerificada 
        : (int.tryParse(rawVerificada.toString()) ?? 0) == 1;

    return Resena(
      id: int.tryParse((json['idResena'] ?? json['id'] ?? 0).toString()) ?? 0,
      calificacion: int.tryParse((json['Calificacion'] ?? json['calificacion'] ?? 5).toString()) ?? 5,
      verificada: isVerificada,
      comentario: json['Comentario']?.toString() ?? json['comentario']?.toString() ?? 'Sin comentario',
    );
  }
}

class CatalogoDetalle {
  final List<ProductoImagen> imagenes;
  final List<ProductoVariante> variantes;
  final List<Resena> resenas;
  final Map<String, String> atributos;
  final List<Producto> relacionados;
  final List<Producto> juntos;

  CatalogoDetalle({
    required this.imagenes,
    required this.variantes,
    required this.resenas,
    required this.atributos,
    required this.relacionados,
    required this.juntos,
  });

  factory CatalogoDetalle.fromJson(Map<String, dynamic> json, {
    List<dynamic>? relacionadosRaw,
    List<dynamic>? juntosRaw,
  }) {
    final imagenesList = (json['imagenes'] as List?)
            ?.map((item) => ProductoImagen.fromJson(item))
            .toList() ?? [];

    final variantesList = (json['variantes'] as List?)
            ?.map((item) => ProductoVariante.fromJson(item))
            .toList() ?? [];

    final resenasList = (json['resenas'] as List?)
            ?.map((item) => Resena.fromJson(item))
            .toList() ?? [];

    final rawAtributos = json['atributos'] as Map?;
    final Map<String, String> atributosMap = {};
    if (rawAtributos != null) {
      rawAtributos.forEach((key, value) {
        atributosMap[key.toString()] = value?.toString() ?? '';
      });
    }

    final relacionadosList = relacionadosRaw
            ?.map((item) => Producto.fromJson(item))
            .toList() ?? [];

    final juntosList = juntosRaw
            ?.map((item) => Producto.fromJson(item))
            .toList() ?? [];

    return CatalogoDetalle(
      imagenes: imagenesList,
      variantes: variantesList,
      resenas: resenasList,
      atributos: atributosMap,
      relacionados: relacionadosList,
      juntos: juntosList,
    );
  }

  factory CatalogoDetalle.empty() {
    return CatalogoDetalle(
      imagenes: [],
      variantes: [],
      resenas: [],
      atributos: {},
      relacionados: [],
      juntos: [],
    );
  }
}
