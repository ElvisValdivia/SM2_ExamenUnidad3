import '../models/curso.dart';
import 'local_storage_service.dart';

class CursosService {
  final LocalStorageService _storage = LocalStorageService.instance;

  Stream<List<Curso>> obtenerCursos(dynamic uid, String cicloId) {
    return _storage.streamCursos(cicloId);
  }

  /// Lee un curso por su id (null si no existe).
  Future<Curso?> obtenerCurso(dynamic uid, String cursoId) {
    return _storage.obtenerCurso(cursoId);
  }

  Future<void> crearCurso(
    dynamic uid,
    String cicloId,
    String nombre, {
    int creditos = 3,
  }) {
    return _storage.crearCurso(cicloId, nombre, creditos: creditos);
  }

  Future<void> actualizarCurso(
    dynamic uid,
    Curso curso,
    String nombre, {
    int? creditos,
  }) {
    return _storage.actualizarCurso(curso.id, nombre, creditos: creditos);
  }

  Future<void> eliminarCurso(dynamic uid, String cursoId) {
    return _storage.eliminarCurso(cursoId);
  }
}
