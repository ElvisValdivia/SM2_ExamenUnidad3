import '../models/curso.dart';
import 'calculos_multinivel.dart';
import 'local_storage_service.dart';

class ResumenCiclo {
  final int cantidadCursos;
  final int cursosConNotas;
  final int totalCreditos;
  final int creditosEvaluados;
  final double? promedio;

  const ResumenCiclo({
    required this.cantidadCursos,
    required this.cursosConNotas,
    this.totalCreditos = 0,
    this.creditosEvaluados = 0,
    required this.promedio,
  });
}

class CalculoCursoService {
  final LocalStorageService _storage = LocalStorageService.instance;

  /// Calcula las notas de todas las unidades del curso.
  Future<ResultadoCalculoCurso> obtenerCalculoCurso(
    dynamic uid,
    String cursoId,
  ) async {
    final unidades = await _storage.obtenerUnidadesDeCurso(cursoId);

    final estructurasUnidad = await Future.wait(
      unidades.map((unidad) async {
        final tipos = await _storage.obtenerTiposDeUnidad(cursoId, unidad.id);

        final estructurasTipos = await Future.wait(
          tipos.map((tipo) async {
            final notas = await _storage.obtenerNotasDeTipo(
              cursoId,
              unidad.id,
              tipo.id,
            );

            return EstructuraTipoEvaluacion(tipo: tipo, notas: notas);
          }),
        );

        return EstructuraUnidad(unidad: unidad, tipos: estructurasTipos);
      }),
    );

    return CalculosMultinivel.calcular(estructurasUnidad);
  }

  /// Obtiene los pesos porcentuales de las unidades para H16.
  Future<Map<String, double>> obtenerPesosUnidades(
    dynamic uid,
    String cursoId,
  ) async {
    final unidades = await _storage.obtenerUnidadesDeCurso(cursoId);
    return {for (final u in unidades) u.id: u.porcentaje};
  }

  /// Calcula los resultados de varios cursos en paralelo.
  Future<Map<String, ResultadoCalculoCurso>> obtenerCalculosCursos(
    dynamic uid,
    List<Curso> cursos,
  ) async {
    final resultados = await Future.wait(
      cursos.map((curso) => obtenerCalculoCurso(uid, curso.id)),
    );

    return {
      for (var i = 0; i < cursos.length; i++) cursos[i].id: resultados[i],
    };
  }

  /// Promedio ponderado por créditos de los cursos que tienen notas (H21).
  /// Si un curso no tiene créditos especificados o es <= 0, toma 3 por defecto.
  /// Retorna null si no hay cursos con notas.
  static double? promedioPonderadoCiclo({
    required List<Curso> cursos,
    required Map<String, ResultadoCalculoCurso> resultados,
  }) {
    double sumaPonderada = 0.0;
    int sumaCreditos = 0;

    for (final curso in cursos) {
      final res = resultados[curso.id];
      final nota = res?.notaActual;
      if (nota != null) {
        final cr = curso.creditosEfectivos;
        sumaPonderada += (nota * cr);
        sumaCreditos += cr;
      }
    }

    if (sumaCreditos == 0) return null;
    return CalculosMultinivel.redondearUnDecimal(sumaPonderada / sumaCreditos);
  }

  /// Suma de los créditos matriculados de los cursos (H21).
  static int totalCreditos(Iterable<Curso> cursos) =>
      cursos.fold<int>(0, (acc, c) => acc + c.creditosEfectivos);

  /// Promedio acumulado de varios ciclos, ponderado por los créditos
  /// evaluados de cada uno (H21). Retorna null si ningún ciclo tiene notas.
  static double? promedioAcumulado(Iterable<ResumenCiclo> resumenes) {
    double sumaPonderada = 0.0;
    int sumaCreditos = 0;

    for (final r in resumenes) {
      final promedio = r.promedio;
      if (promedio != null && r.creditosEvaluados > 0) {
        sumaPonderada += promedio * r.creditosEvaluados;
        sumaCreditos += r.creditosEvaluados;
      }
    }

    if (sumaCreditos == 0) return null;
    return CalculosMultinivel.redondearUnDecimal(sumaPonderada / sumaCreditos);
  }

  /// Obtiene el resumen de un ciclo con promedio ponderado por créditos.
  Future<ResumenCiclo> obtenerResumenCiclo(dynamic uid, String cicloId) async {
    final cursos = await _storage.obtenerCursosDeCiclo(cicloId);
    final resultados = await obtenerCalculosCursos(uid, cursos);

    return ResumenCiclo(
      cantidadCursos: cursos.length,
      cursosConNotas: resultados.values
          .where((r) => r.notaActual != null)
          .length,
      totalCreditos: totalCreditos(cursos),
      creditosEvaluados: totalCreditos(
        cursos.where((c) => resultados[c.id]?.notaActual != null),
      ),
      promedio: promedioPonderadoCiclo(cursos: cursos, resultados: resultados),
    );
  }
}
