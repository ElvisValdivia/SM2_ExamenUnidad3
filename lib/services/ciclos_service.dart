import '../models/ciclo.dart';
import 'local_storage_service.dart';

class CiclosService {
  final LocalStorageService _storage = LocalStorageService.instance;

  /// Obtiene todos los ciclos del usuario,
  /// ordenados del más reciente al más antiguo.
  Stream<List<Ciclo>> obtenerCiclos([dynamic uid]) {
    return _storage.streamCiclos();
  }

  /// Crea un nuevo ciclo.
  Future<void> crearCiclo(dynamic uid, String nombre) {
    return _storage.crearCiclo(nombre);
  }

  /// Elimina un ciclo y todos los cursos asociados, con sus unidades,
  /// tipos de evaluacion y notas.
  Future<void> eliminarCiclo(dynamic uid, String cicloId) {
    return _storage.eliminarCiclo(cicloId);
  }
}
