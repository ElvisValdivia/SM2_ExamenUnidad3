import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/ciclo.dart';
import '../models/curso.dart';
import '../models/nota.dart';
import '../models/recordatorio_evaluacion.dart';
import '../models/tipo_evaluacion.dart';
import '../models/unidad.dart';

/// Motor de persistencia local y offline para Pondera.
///
/// Gestiona todos los datos académicos (ciclos, cursos, unidades, tipos de
/// evaluación, notas y recordatorios) almacenándolos de forma segura y privada
/// en el almacenamiento interno del dispositivo (JSON local).
///
/// Es reactivo: expone Streams idénticos a los de Firestore para que las pantallas
/// se actualicen al instante sin requerir conexión a internet ni servidores.
class LocalStorageService {
  static final LocalStorageService instance = LocalStorageService._internal();

  LocalStorageService._internal();

  bool _inicializado = false;

  // Almacén en memoria indexado por ID
  final Map<String, Map<String, dynamic>> _ciclos = {};
  final Map<String, Map<String, dynamic>> _cursos = {};
  final Map<String, Map<String, dynamic>> _unidades = {};
  final Map<String, Map<String, dynamic>> _tipos = {};
  final Map<String, Map<String, dynamic>> _notas = {};
  final Map<String, Map<String, dynamic>> _recordatorios = {};
  Map<String, dynamic> _calculosRapidos = {};

  // Controladores reactivos (Broadcast)
  final _ciclosController = StreamController<List<Ciclo>>.broadcast();
  final _cursosController = StreamController<List<Curso>>.broadcast();
  final _unidadesController = StreamController<List<Unidad>>.broadcast();
  final _tiposController = StreamController<List<TipoEvaluacion>>.broadcast();
  final _notasController = StreamController<List<Nota>>.broadcast();
  final _recordatoriosController =
      StreamController<List<RecordatorioEvaluacion>>.broadcast();

  int _secuenciaId = DateTime.now().millisecondsSinceEpoch;

  String _generarId(String prefijo) {
    _secuenciaId++;
    return '${prefijo}_$_secuenciaId';
  }

  /// Inicializa el almacén cargando los datos guardados en disco.
  Future<void> inicializar() async {
    if (_inicializado) return;
    _inicializado = true;
    await _cargarDesdeDisco();
  }

  Future<File?> _obtenerArchivoDB() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      return File('${dir.path}/pondera_local_database.json');
    } catch (_) {
      // En pruebas unitarias o entornos sin platform channel
      return null;
    }
  }

  Future<void> _cargarDesdeDisco() async {
    try {
      final archivo = await _obtenerArchivoDB();
      if (archivo != null && await archivo.exists()) {
        final contenido = await archivo.readAsString();
        if (contenido.trim().isNotEmpty) {
          final data = jsonDecode(contenido) as Map<String, dynamic>;

          _cargarMapa(_ciclos, data['ciclos']);
          _cargarMapa(_cursos, data['cursos']);
          _cargarMapa(_unidades, data['unidades']);
          _cargarMapa(_tipos, data['tipos']);
          _cargarMapa(_notas, data['notas']);
          _cargarMapa(_recordatorios, data['recordatorios']);
          if (data['calculosRapidos'] is Map<String, dynamic>) {
            _calculosRapidos = Map<String, dynamic>.from(
              data['calculosRapidos'],
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Error al cargar base de datos local: $e');
    }
  }

  void _cargarMapa(Map<String, Map<String, dynamic>> destino, dynamic fuente) {
    destino.clear();
    if (fuente is Map) {
      fuente.forEach((key, value) {
        if (value is Map) {
          destino[key.toString()] = Map<String, dynamic>.from(value);
        }
      });
    }
  }

  Future<void> _guardarEnDisco() async {
    try {
      final archivo = await _obtenerArchivoDB();
      if (archivo == null) return;

      final data = {
        'version': 1,
        'actualizadoEn': DateTime.now().toIso8601String(),
        'ciclos': _ciclos,
        'cursos': _cursos,
        'unidades': _unidades,
        'tipos': _tipos,
        'notas': _notas,
        'recordatorios': _recordatorios,
        'calculosRapidos': _calculosRapidos,
      };

      final jsonStr = jsonEncode(data);
      final temp = File('${archivo.path}.tmp');
      await temp.writeAsString(jsonStr, flush: true);
      await temp.rename(archivo.path);
    } catch (e) {
      debugPrint('Error al persistir base de datos local: $e');
    }
  }

  // ===========================================================================
  // CICLOS
  // ===========================================================================

  Stream<List<Ciclo>> streamCiclos() async* {
    await inicializar();
    yield _obtenerListaCiclos();
    yield* _ciclosController.stream;
  }

  List<Ciclo> _obtenerListaCiclos() {
    final lista = _ciclos.entries
        .map((e) => Ciclo.fromMap(e.key, e.value))
        .toList();
    lista.sort((a, b) => b.fechaInicio.compareTo(a.fechaInicio));
    return lista;
  }

  void _notificarCiclos() {
    _ciclosController.add(_obtenerListaCiclos());
  }

  Future<void> crearCiclo(String nombre) async {
    await inicializar();
    final id = _generarId('ciclo');
    final ciclo = Ciclo(
      id: id,
      nombre: nombre.trim(),
      fechaInicio: DateTime.now(),
    );
    _ciclos[id] = ciclo.toMap();
    _notificarCiclos();
    await _guardarEnDisco();
  }

  Future<void> eliminarCiclo(String cicloId) async {
    await inicializar();
    // Cascada: eliminar cursos asociados
    final cursosAEliminar = _cursos.entries
        .where((e) => e.value['cicloId'] == cicloId)
        .map((e) => e.key)
        .toList();

    for (final cursoId in cursosAEliminar) {
      await eliminarCurso(cursoId, guardar: false);
    }

    _ciclos.remove(cicloId);
    _notificarCiclos();
    await _guardarEnDisco();
  }

  // ===========================================================================
  // CURSOS
  // ===========================================================================

  Stream<List<Curso>> streamCursos([String? cicloId]) async* {
    await inicializar();
    yield _obtenerListaCursos(cicloId);
    yield* _cursosController.stream.map((_) => _obtenerListaCursos(cicloId));
  }

  List<Curso> _obtenerListaCursos([String? cicloId]) {
    final entries = (cicloId != null && cicloId.isNotEmpty)
        ? _cursos.entries.where((e) => e.value['cicloId'] == cicloId)
        : _cursos.entries;
    return entries.map((e) => Curso.fromMap(e.key, e.value)).toList();
  }

  void _notificarCursos() {
    _cursosController.add(
      _cursos.entries.map((e) => Curso.fromMap(e.key, e.value)).toList(),
    );
  }

  Future<Curso?> obtenerCurso(String cursoId) async {
    await inicializar();
    final map = _cursos[cursoId];
    return map == null ? null : Curso.fromMap(cursoId, map);
  }

  Future<List<Curso>> obtenerCursosDeCiclo(String cicloId) async {
    await inicializar();
    return _obtenerListaCursos(cicloId);
  }

  Future<String> crearCurso(
    String cicloId,
    String nombre, {
    int creditos = 3,
  }) async {
    await inicializar();
    final id = _generarId('curso');
    final curso = Curso(
      id: id,
      nombre: nombre.trim(),
      cicloId: cicloId,
      creditos: creditos,
    );
    _cursos[id] = curso.toMap();
    _notificarCursos();
    await _guardarEnDisco();
    return id;
  }

  Future<void> actualizarCurso(
    String cursoId,
    String nombre, {
    int? creditos,
  }) async {
    await inicializar();
    final actual = _cursos[cursoId];
    if (actual != null) {
      actual['nombre'] = nombre.trim();
      if (creditos != null) actual['creditos'] = creditos;
      _notificarCursos();
      await _guardarEnDisco();
    }
  }

  Future<void> eliminarCurso(String cursoId, {bool guardar = true}) async {
    await inicializar();
    // Cascada: unidades asociadas
    final unidadesAEliminar = _unidades.entries
        .where((e) => e.value['cursoId'] == cursoId)
        .map((e) => e.key)
        .toList();

    for (final unidadId in unidadesAEliminar) {
      await eliminarUnidad(cursoId, unidadId, guardar: false);
    }

    // Eliminar recordatorios del curso
    _recordatorios.removeWhere((_, r) => r['cursoId'] == cursoId);
    _notificarRecordatorios();

    _cursos.remove(cursoId);
    _notificarCursos();
    if (guardar) await _guardarEnDisco();
  }

  // ===========================================================================
  // UNIDADES
  // ===========================================================================

  Stream<List<Unidad>> streamUnidades(String cursoId) async* {
    await inicializar();
    yield _obtenerListaUnidades(cursoId);
    yield* _unidadesController.stream.map(
      (_) => _obtenerListaUnidades(cursoId),
    );
  }

  List<Unidad> _obtenerListaUnidades(String cursoId) {
    final lista = _unidades.entries
        .where((e) => e.value['cursoId'] == cursoId)
        .map((e) => Unidad.fromMap(e.key, e.value))
        .toList();
    lista.sort((a, b) => _compararNatural(a.nombre, b.nombre));
    return lista;
  }

  static int _compararNatural(String a, String b) {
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

  void _notificarUnidades() {
    _unidadesController.add(
      _unidades.entries.map((e) => Unidad.fromMap(e.key, e.value)).toList(),
    );
  }

  Future<List<Unidad>> obtenerUnidadesDeCurso(String cursoId) async {
    await inicializar();
    return _obtenerListaUnidades(cursoId);
  }

  Future<String> crearUnidad(
    String cursoId,
    String nombre,
    double porcentaje,
  ) async {
    await inicializar();
    final id = _generarId('unidad');
    final unidad = Unidad(
      id: id,
      nombre: nombre.trim(),
      cursoId: cursoId,
      porcentaje: porcentaje,
    );
    _unidades[id] = unidad.toMap();
    _notificarUnidades();
    await _guardarEnDisco();
    return id;
  }

  Future<void> actualizarUnidad(
    String cursoId,
    String unidadId,
    String nombre,
    double porcentaje,
  ) async {
    await inicializar();
    final actual = _unidades[unidadId];
    if (actual != null) {
      actual['nombre'] = nombre.trim();
      actual['porcentaje'] = porcentaje;
      _notificarUnidades();
      await _guardarEnDisco();
    }
  }

  Future<void> eliminarUnidad(
    String cursoId,
    String unidadId, {
    bool guardar = true,
  }) async {
    await inicializar();
    // Cascada: tipos de evaluacion
    final tiposAEliminar = _tipos.entries
        .where((e) => e.value['unidadId'] == unidadId)
        .map((e) => e.key)
        .toList();

    for (final tipoId in tiposAEliminar) {
      await eliminarTipoEvaluacion(cursoId, unidadId, tipoId, guardar: false);
    }

    _unidades.remove(unidadId);
    _notificarUnidades();
    if (guardar) await _guardarEnDisco();
  }

  // ===========================================================================
  // TIPOS DE EVALUACIÓN
  // ===========================================================================

  Stream<List<TipoEvaluacion>> streamTiposEvaluacion(
    String cursoId,
    String unidadId,
  ) async* {
    await inicializar();
    yield _obtenerListaTipos(unidadId);
    yield* _tiposController.stream.map((_) => _obtenerListaTipos(unidadId));
  }

  List<TipoEvaluacion> _obtenerListaTipos(String unidadId) {
    return _tipos.entries
        .where((e) => e.value['unidadId'] == unidadId)
        .map((e) => TipoEvaluacion.fromMap(e.key, e.value))
        .toList();
  }

  void _notificarTipos() {
    _tiposController.add(
      _tipos.entries
          .map((e) => TipoEvaluacion.fromMap(e.key, e.value))
          .toList(),
    );
  }

  Future<List<TipoEvaluacion>> obtenerTiposDeUnidad(
    String cursoId,
    String unidadId,
  ) async {
    await inicializar();
    return _obtenerListaTipos(unidadId);
  }

  Future<String> crearTipoEvaluacion(
    String cursoId,
    String unidadId,
    String nombre,
    double porcentaje,
  ) async {
    await inicializar();
    final id = _generarId('tipo');
    final tipo = TipoEvaluacion(
      id: id,
      nombre: nombre.trim(),
      porcentaje: porcentaje,
    );
    final map = tipo.toMap();
    map['cursoId'] = cursoId;
    map['unidadId'] = unidadId;
    _tipos[id] = map;
    _notificarTipos();
    await _guardarEnDisco();
    return id;
  }

  Future<void> actualizarTipoEvaluacion(
    String cursoId,
    String unidadId,
    String tipoId,
    String nombre,
    double porcentaje,
  ) async {
    await inicializar();
    final actual = _tipos[tipoId];
    if (actual != null) {
      actual['nombre'] = nombre.trim();
      actual['porcentaje'] = porcentaje;
      _notificarTipos();
      await _guardarEnDisco();
    }
  }

  Future<void> guardarComponente(
    String cursoId,
    String unidadId, {
    TipoEvaluacion? tipo,
    required String nombre,
    required double porcentaje,
    Nota? notaActual,
    double? nota,
    bool conNota = true,
  }) async {
    await inicializar();
    final String tipoId;
    if (tipo == null) {
      tipoId = await crearTipoEvaluacion(cursoId, unidadId, nombre, porcentaje);
    } else {
      tipoId = tipo.id;
      await actualizarTipoEvaluacion(
        cursoId,
        unidadId,
        tipoId,
        nombre,
        porcentaje,
      );
    }

    if (conNota) {
      if (nota == null) {
        if (notaActual != null) {
          await eliminarNota(cursoId, unidadId, tipoId, notaActual.id);
        }
      } else if (notaActual == null) {
        await crearNota(cursoId, unidadId, tipoId, nota);
      } else if (nota != notaActual.valor) {
        await actualizarNota(cursoId, unidadId, tipoId, notaActual.id, nota);
      }
    }
  }

  Future<void> eliminarTipoEvaluacion(
    String cursoId,
    String unidadId,
    String tipoId, {
    bool guardar = true,
  }) async {
    await inicializar();
    // Cascada: notas
    _notas.removeWhere((_, n) => n['tipoEvaluacionId'] == tipoId);
    _notificarNotas();

    _tipos.remove(tipoId);
    _notificarTipos();
    if (guardar) await _guardarEnDisco();
  }

  // ===========================================================================
  // NOTAS
  // ===========================================================================

  Stream<List<Nota>> streamNotas(
    String cursoId,
    String unidadId,
    String tipoId,
  ) async* {
    await inicializar();
    yield _obtenerListaNotas(tipoId);
    yield* _notasController.stream.map((_) => _obtenerListaNotas(tipoId));
  }

  List<Nota> _obtenerListaNotas(String tipoId) {
    return _notas.entries
        .where((e) => e.value['tipoEvaluacionId'] == tipoId)
        .map((e) => Nota.fromMap(e.key, e.value))
        .toList();
  }

  void _notificarNotas() {
    _notasController.add(
      _notas.entries.map((e) => Nota.fromMap(e.key, e.value)).toList(),
    );
  }

  Future<List<Nota>> obtenerNotasDeTipo(
    String cursoId,
    String unidadId,
    String tipoId,
  ) async {
    await inicializar();
    return _obtenerListaNotas(tipoId);
  }

  Future<String> crearNota(
    String cursoId,
    String unidadId,
    String tipoId,
    double valor, {
    String nombre = '',
    DateTime? fecha,
  }) async {
    await inicializar();
    final id = _generarId('nota');
    final nota = Nota(
      id: id,
      valor: valor,
      nombre: nombre.trim(),
      fecha: fecha ?? DateTime.now(),
      tipoEvaluacionId: tipoId,
    );
    final map = nota.toMap();
    map['cursoId'] = cursoId;
    map['unidadId'] = unidadId;
    _notas[id] = map;
    _notificarNotas();
    await _guardarEnDisco();
    return id;
  }

  Future<void> actualizarNota(
    String cursoId,
    String unidadId,
    String tipoId,
    String notaId,
    double valor, {
    String? nombre,
    DateTime? fecha,
  }) async {
    await inicializar();
    final actual = _notas[notaId];
    if (actual != null) {
      actual['valor'] = valor;
      if (nombre != null) actual['nombre'] = nombre.trim();
      if (fecha != null) actual['fecha'] = fecha.toIso8601String();
      _notificarNotas();
      await _guardarEnDisco();
    }
  }

  Future<void> eliminarNota(
    String cursoId,
    String unidadId,
    String tipoId,
    String notaId,
  ) async {
    await inicializar();
    _notas.remove(notaId);
    _notificarNotas();
    await _guardarEnDisco();
  }

  /// Devuelve el historial completo de notas agrupadas con nombres de curso y unidad.
  Future<List<Map<String, dynamic>>> obtenerHistorialCompleto() async {
    await inicializar();
    final resultado = <Map<String, dynamic>>[];

    for (final notaEntry in _notas.entries) {
      final notaMap = notaEntry.value;
      final cursoId = notaMap['cursoId'] as String? ?? '';
      final unidadId = notaMap['unidadId'] as String? ?? '';
      final tipoId = notaMap['tipoEvaluacionId'] as String? ?? '';

      final cursoNombre = _cursos[cursoId]?['nombre'] as String? ?? 'Curso';
      final unidadNombre =
          _unidades[unidadId]?['nombre'] as String? ?? 'Unidad';
      final tipoNombre = _tipos[tipoId]?['nombre'] as String? ?? 'Evaluación';

      DateTime? fecha;
      final f = notaMap['fecha'];
      if (f is String) {
        fecha = DateTime.tryParse(f);
      }

      resultado.add({
        'curso': cursoNombre,
        'unidad': unidadNombre,
        'tipo': tipoNombre,
        'nombre': notaMap['nombre'] ?? '',
        'valor': (notaMap['valor'] as num?)?.toDouble() ?? 0.0,
        'fecha': fecha,
      });
    }

    resultado.sort((a, b) {
      final fa = a['fecha'] as DateTime?;
      final fb = b['fecha'] as DateTime?;
      if (fa == null && fb == null) return 0;
      if (fa == null) return 1;
      if (fb == null) return -1;
      return fb.compareTo(fa);
    });

    return resultado;
  }

  // ===========================================================================
  // RECORDATORIOS
  // ===========================================================================

  Stream<List<RecordatorioEvaluacion>> streamRecordatorios() async* {
    await inicializar();
    yield _obtenerListaRecordatorios();
    yield* _recordatoriosController.stream;
  }

  Stream<List<RecordatorioEvaluacion>> streamRecordatoriosPorCurso(
    String cursoId,
  ) async* {
    await inicializar();
    yield _obtenerListaRecordatorios()
        .where((r) => r.cursoId == cursoId)
        .toList();
    yield* _recordatoriosController.stream.map(
      (list) => list.where((r) => r.cursoId == cursoId).toList(),
    );
  }

  List<RecordatorioEvaluacion> _obtenerListaRecordatorios() {
    final list = _recordatorios.entries
        .map((e) => RecordatorioEvaluacion.fromMap(e.key, e.value))
        .toList();
    list.sort((a, b) => a.fecha.compareTo(b.fecha));
    return list;
  }

  void _notificarRecordatorios() {
    _recordatoriosController.add(_obtenerListaRecordatorios());
  }

  Future<void> crearRecordatorio(RecordatorioEvaluacion recordatorio) async {
    await inicializar();
    final id = recordatorio.id.isEmpty ? _generarId('rec') : recordatorio.id;
    _recordatorios[id] = recordatorio.toMap();
    _notificarRecordatorios();
    await _guardarEnDisco();
  }

  Future<void> actualizarRecordatorio(
    RecordatorioEvaluacion recordatorio,
  ) async {
    await inicializar();
    _recordatorios[recordatorio.id] = recordatorio.toMap();
    _notificarRecordatorios();
    await _guardarEnDisco();
  }

  Future<void> toggleRecordatorio(String id, bool completado) async {
    await inicializar();
    final actual = _recordatorios[id];
    if (actual != null) {
      actual['completado'] = completado;
      _notificarRecordatorios();
      await _guardarEnDisco();
    }
  }

  Future<void> eliminarRecordatorio(String id) async {
    await inicializar();
    _recordatorios.remove(id);
    _notificarRecordatorios();
    await _guardarEnDisco();
  }

  void limpiarRecordatorios() {
    _recordatorios.clear();
    _notificarRecordatorios();
  }

  // ===========================================================================
  // CALCULADORA RÁPIDA
  // ===========================================================================

  Future<void> guardarCalculoRapido(
    List<Map<String, dynamic>> componentes,
  ) async {
    await inicializar();
    _calculosRapidos = {'componentes': componentes};
    await _guardarEnDisco();
  }

  Future<List<Map<String, dynamic>>> cargarCalculoRapido() async {
    await inicializar();
    final comp = _calculosRapidos['componentes'];
    if (comp is List) {
      return comp.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return [];
  }

  // ===========================================================================
  // RESTABLECER DATOS
  // ===========================================================================

  Future<void> restablecerDatos() async {
    await inicializar();
    _ciclos.clear();
    _cursos.clear();
    _unidades.clear();
    _tipos.clear();
    _notas.clear();
    _recordatorios.clear();
    _calculosRapidos.clear();

    _notificarCiclos();
    _notificarCursos();
    _notificarUnidades();
    _notificarTipos();
    _notificarNotas();
    _notificarRecordatorios();

    final archivo = await _obtenerArchivoDB();
    if (archivo != null && await archivo.exists()) {
      await archivo.delete();
    }
  }
}
