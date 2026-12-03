import '../models/unidad.dart';
import 'local_storage_service.dart';

class UnidadesService {
  final LocalStorageService _storage = LocalStorageService.instance;

  Stream<List<Unidad>> obtenerUnidades(dynamic uid, String cursoId) {
    return _storage.streamUnidades(cursoId);
  }

  /// Orden natural: "Unidad 2" va antes que "Unidad 10".
  static int compararNatural(String a, String b) {
    final re = RegExp(r'(\d+)|(\D+)');
    final pa = re.allMatches(a.toLowerCase()).map((m) => m.group(0)!).toList();
    final pb = re.allMatches(b.toLowerCase()).map((m) => m.group(0)!).toList();
    for (var i = 0; i < pa.length && i < pb.length; i++) {
      final na = int.tryParse(pa[i]);
      final nb = int.tryParse(pb[i]);
      final c = (na != null && nb != null)
          ? na.compareTo(nb)
          : pa[i].compareTo(pb[i]);
      if (c != 0) return c;
    }
    return pa.length.compareTo(pb.length);
  }

  Future<void> crearUnidad(
    dynamic uid,
    String cursoId,
    String nombre,
    double porcentaje,
  ) {
    return _storage.crearUnidad(cursoId, nombre, porcentaje);
  }

  Future<void> actualizarUnidad(
    dynamic uid,
    String cursoId,
    Unidad unidad,
    String nombre,
    double porcentaje,
  ) {
    return _storage.actualizarUnidad(cursoId, unidad.id, nombre, porcentaje);
  }

  Future<void> eliminarUnidad(dynamic uid, String cursoId, String unidadId) {
    return _storage.eliminarUnidad(cursoId, unidadId);
  }
}
