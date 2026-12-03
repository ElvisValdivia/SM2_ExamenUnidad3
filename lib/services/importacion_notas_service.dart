import 'lector_reporte_notas.dart';
import 'local_storage_service.dart';

/// H19 - Guarda un reporte leido por la camara en la estructura existente:
/// curso -> unidades -> tipos de evaluacion -> notas.
class ImportacionNotasService {
  final LocalStorageService _storage = LocalStorageService.instance;

  /// Normaliza un nombre para comparar cursos (sin tildes, mayusculas ni espacios extra).
  static String normalizar(String nombre) => nombre
      .toLowerCase()
      .replaceAll(RegExp('[áà]'), 'a')
      .replaceAll(RegExp('[éè]'), 'e')
      .replaceAll(RegExp('[íì]'), 'i')
      .replaceAll(RegExp('[óò]'), 'o')
      .replaceAll(RegExp('[úù]'), 'u')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// Busca en el ciclo un curso con el mismo nombre (para no duplicarlo).
  Future<({String id, String nombre})?> buscarCursoExistente(
    dynamic uid,
    String cicloId,
    String nombre,
  ) async {
    final cursos = await _storage.obtenerCursosDeCiclo(cicloId);
    final buscado = normalizar(nombre);
    for (final c in cursos) {
      if (normalizar(c.nombre) == buscado) return (id: c.id, nombre: c.nombre);
    }
    return null;
  }

  /// Guarda el reporte y devuelve el id del curso.
  /// Si [reemplazarCursoId] no es null, se reemplazan las unidades de ese curso.
  Future<String> guardar({
    dynamic uid,
    required String cicloId,
    required String nombreCurso,
    required List<UnidadDetectada> unidades,
    String? reemplazarCursoId,
  }) async {
    final String cursoId;
    if (reemplazarCursoId != null) {
      cursoId = reemplazarCursoId;
      await _storage.actualizarCurso(cursoId, nombreCurso);
      final anteriores = await _storage.obtenerUnidadesDeCurso(cursoId);
      for (final u in anteriores) {
        await _storage.eliminarUnidad(cursoId, u.id, guardar: false);
      }
    } else {
      cursoId = await _storage.crearCurso(cicloId, nombreCurso);
    }

    await _agregarUnidadesInterno(cursoId, unidades);
    return cursoId;
  }

  /// Agrega unidades escaneadas a un curso existente, sin tocar las que ya tiene.
  Future<void> agregarUnidades({
    dynamic uid,
    required String cursoId,
    required List<UnidadDetectada> unidades,
  }) async {
    await _agregarUnidadesInterno(cursoId, unidades);
  }

  Future<void> _agregarUnidadesInterno(
    String cursoId,
    List<UnidadDetectada> unidades,
  ) async {
    for (final u in unidades) {
      final uId = await _storage.crearUnidad(cursoId, u.nombre, u.peso ?? 0.0);
      for (final c in u.criterios) {
        final tId = await _storage.crearTipoEvaluacion(
          cursoId,
          uId,
          c.descripcion,
          c.peso ?? 0.0,
        );
        if (c.nota != null) {
          await _storage.crearNota(
            cursoId,
            uId,
            tId,
            c.nota!,
            nombre: 'Evaluación 01',
          );
        }
      }
    }
  }

  /// Guarda los criterios escaneados dentro de una unidad que ya existe.
  Future<void> llenarUnidad({
    dynamic uid,
    required String cursoId,
    required String unidadId,
    required UnidadDetectada unidad,
    Map<String, List<String>> tiposAnteriores = const {},
  }) async {
    for (final tipoId in tiposAnteriores.keys) {
      await _storage.eliminarTipoEvaluacion(
        cursoId,
        unidadId,
        tipoId,
        guardar: false,
      );
    }

    for (final c in unidad.criterios) {
      final tId = await _storage.crearTipoEvaluacion(
        cursoId,
        unidadId,
        c.descripcion,
        c.peso ?? 0.0,
      );
      if (c.nota != null) {
        await _storage.crearNota(
          cursoId,
          unidadId,
          tId,
          c.nota!,
          nombre: 'Evaluación 01',
        );
      }
    }
  }
}
