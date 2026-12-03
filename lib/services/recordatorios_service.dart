import 'dart:async';
import '../models/recordatorio_evaluacion.dart';
import 'local_storage_service.dart';

/// Servicio para la gestión persistente del CRUD de recordatorios de evaluaciones (H26).
///
/// Gestiona la persistencia de forma local y reactiva mediante [LocalStorageService].
class RecordatoriosService {
  final LocalStorageService _storage = LocalStorageService.instance;

  RecordatoriosService({dynamic firestore});

  /// Obtiene todos los recordatorios del usuario ordenados por fecha de evaluación.
  Stream<List<RecordatorioEvaluacion>> obtenerRecordatorios([dynamic uid]) {
    return _storage.streamRecordatorios();
  }

  /// Obtiene los recordatorios de un curso específico.
  Stream<List<RecordatorioEvaluacion>> obtenerRecordatoriosPorCurso(
    dynamic uid,
    String cursoId,
  ) {
    return _storage.streamRecordatoriosPorCurso(cursoId);
  }

  /// Registra un nuevo recordatorio de evaluación.
  Future<String> crearRecordatorio({
    dynamic uid,
    required String titulo,
    required String cursoId,
    required String cursoNombre,
    String? unidadId,
    String? unidadNombre,
    required DateTime fecha,
    String descripcion = '',
  }) async {
    final id = 'rec_${DateTime.now().microsecondsSinceEpoch}';
    final rec = RecordatorioEvaluacion(
      id: id,
      titulo: titulo.trim(),
      cursoId: cursoId,
      cursoNombre: cursoNombre.trim(),
      unidadId: unidadId,
      unidadNombre: unidadNombre,
      fecha: fecha,
      descripcion: descripcion.trim(),
      completado: false,
    );
    await _storage.crearRecordatorio(rec);
    return id;
  }

  /// Actualiza los datos de un recordatorio existente.
  Future<void> actualizarRecordatorio({
    dynamic uid,
    required String id,
    String? titulo,
    String? cursoId,
    String? cursoNombre,
    String? unidadId,
    String? unidadNombre,
    DateTime? fecha,
    String? descripcion,
    bool? completado,
  }) async {
    final todos = await _storage.streamRecordatorios().first;
    final idx = todos.indexWhere((r) => r.id == id);
    if (idx != -1) {
      final actual = todos[idx];
      final nuevo = actual.copyWith(
        titulo: titulo,
        cursoId: cursoId,
        cursoNombre: cursoNombre,
        unidadId: unidadId,
        unidadNombre: unidadNombre,
        fecha: fecha,
        descripcion: descripcion,
        completado: completado,
      );
      await _storage.actualizarRecordatorio(nuevo);
    }
  }

  /// Marca o desmarca un recordatorio como completado/rendido.
  Future<void> cambiarEstadoCompletado(
    dynamic uid,
    String id,
    bool completado,
  ) {
    return _storage.toggleRecordatorio(id, completado);
  }

  /// Elimina un recordatorio de evaluación.
  Future<void> eliminarRecordatorio(dynamic uid, String id) {
    return _storage.eliminarRecordatorio(id);
  }

  /// Limpia la memoria local (útil para pruebas unitarias y de widgets).
  static void limpiarMemoriaParaPruebas() {
    LocalStorageService.instance.limpiarRecordatorios();
  }
}
