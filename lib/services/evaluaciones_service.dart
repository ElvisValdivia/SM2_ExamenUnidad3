import '../models/nota.dart';
import '../models/tipo_evaluacion.dart';
import 'local_storage_service.dart';

class EvaluacionesService {
  final LocalStorageService _storage = LocalStorageService.instance;

  // --- CRUD TIPOS DE EVALUACIÓN ---

  Stream<List<TipoEvaluacion>> obtenerTiposEvaluacion(
    dynamic uid,
    String cursoId,
    String unidadId,
  ) {
    return _storage.streamTiposEvaluacion(cursoId, unidadId);
  }

  Future<void> crearTipoEvaluacion(
    dynamic uid,
    String cursoId,
    String unidadId,
    String nombre,
    double porcentaje,
  ) {
    return _storage.crearTipoEvaluacion(cursoId, unidadId, nombre, porcentaje);
  }

  Future<void> guardarComponente(
    dynamic uid,
    String cursoId,
    String unidadId, {
    TipoEvaluacion? tipo,
    required String nombre,
    required double porcentaje,
    Nota? notaActual,
    double? nota,
    bool conNota = true,
  }) {
    return _storage.guardarComponente(
      cursoId,
      unidadId,
      tipo: tipo,
      nombre: nombre,
      porcentaje: porcentaje,
      notaActual: notaActual,
      nota: nota,
      conNota: conNota,
    );
  }

  Future<void> actualizarTipoEvaluacion(
    dynamic uid,
    String cursoId,
    String unidadId,
    TipoEvaluacion tipo,
    String nombre,
    double porcentaje,
  ) {
    return _storage.actualizarTipoEvaluacion(
      cursoId,
      unidadId,
      tipo.id,
      nombre,
      porcentaje,
    );
  }

  Future<void> eliminarTipoEvaluacion(
    dynamic uid,
    String cursoId,
    String unidadId,
    String tipoId,
  ) {
    return _storage.eliminarTipoEvaluacion(cursoId, unidadId, tipoId);
  }

  // --- CRUD NOTAS ---

  Stream<List<Nota>> obtenerNotas(
    dynamic uid,
    String cursoId,
    String unidadId,
    String tipoId,
  ) {
    return _storage.streamNotas(cursoId, unidadId, tipoId);
  }

  Future<void> crearNota(
    dynamic uid,
    String cursoId,
    String unidadId,
    String tipoId,
    double valor, {
    String nombre = '',
    DateTime? fecha,
  }) {
    return _storage.crearNota(
      cursoId,
      unidadId,
      tipoId,
      valor,
      nombre: nombre,
      fecha: fecha,
    );
  }

  Future<void> actualizarNota(
    dynamic uid,
    String cursoId,
    String unidadId,
    String tipoId,
    String notaId,
    double valor, {
    String? nombre,
    DateTime? fecha,
  }) {
    return _storage.actualizarNota(
      cursoId,
      unidadId,
      tipoId,
      notaId,
      valor,
      nombre: nombre,
      fecha: fecha,
    );
  }

  Future<void> eliminarNota(
    dynamic uid,
    String cursoId,
    String unidadId,
    String tipoId,
    String notaId,
  ) {
    return _storage.eliminarNota(cursoId, unidadId, tipoId, notaId);
  }
}
