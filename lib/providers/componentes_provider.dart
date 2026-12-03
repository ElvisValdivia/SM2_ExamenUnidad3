import 'dart:async';
import 'package:flutter/material.dart';
import '../models/componente_evaluacion.dart';
import '../services/calculos_service.dart';

class ComponentesProvider extends ChangeNotifier {
  final List<ComponenteEvaluacion> _componentes = [];
  int _nextId = 1;
  final CalculosService _calculosService = CalculosService();
  Timer? _debounceTimer;

  String? get currentUid => 'local';

  ComponentesProvider() {
    _inicializarFilas();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    final guardados = await _calculosService.cargar('local');
    if (guardados.isNotEmpty) {
      _componentes.clear();
      _componentes.addAll(guardados);

      int maxId = 0;
      for (var c in guardados) {
        if (c.id.startsWith('comp_')) {
          final numId = int.tryParse(c.id.substring(5));
          if (numId != null && numId > maxId) {
            maxId = numId;
          }
        }
      }
      _nextId = maxId + 1;
      notifyListeners();
    }
  }

  void _guardarEnFirestore() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), () async {
      try {
        await _calculosService.guardar('local', _componentes);
      } catch (_) {}
    });
  }

  List<ComponenteEvaluacion> get componentes => List.unmodifiable(_componentes);

  double get sumaPesos =>
      _componentes.fold(0.0, (sum, item) => sum + item.peso);

  bool get esSumaPesosValida => (sumaPesos - 100.0).abs() <= 0.1;

  bool get puedeEliminar => _componentes.length > 2;

  void _inicializarFilas() {
    _componentes.add(
      ComponenteEvaluacion(
        id: _generarId(),
        nombre: 'Evaluación 1',
        nota: 0.0,
        peso: 50.0,
      ),
    );
    _componentes.add(
      ComponenteEvaluacion(
        id: _generarId(),
        nombre: 'Evaluación 2',
        nota: 0.0,
        peso: 50.0,
      ),
    );
  }

  String _generarId() {
    final id = 'comp_$_nextId';
    _nextId++;
    return id;
  }

  void agregarComponente() {
    _componentes.add(
      ComponenteEvaluacion(id: _generarId(), nombre: '', nota: 0.0, peso: 0.0),
    );
    notifyListeners();
    _guardarEnFirestore();
  }

  /// Vuelve a las 2 filas iniciales (accion "reiniciar" de la calculadora).
  void reiniciar() {
    _componentes.clear();
    _inicializarFilas();
    notifyListeners();
    _guardarEnFirestore();
  }

  /// Guarda los componentes actuales en la cuenta recien vinculada
  /// (por ejemplo, al verificar el correo desde la calculadora sin cuenta).
  void sincronizar() {
    _guardarEnFirestore();
  }

  void eliminarComponente(String id) {
    if (!puedeEliminar) return;
    _componentes.removeWhere((item) => item.id == id);
    notifyListeners();
    _guardarEnFirestore();
  }

  void actualizarComponente(
    String id, {
    String? nombre,
    double? nota,
    double? peso,
  }) {
    final index = _componentes.indexWhere((item) => item.id == id);
    if (index != -1) {
      _componentes[index] = _componentes[index].copyWith(
        nombre: nombre,
        nota: nota,
        peso: peso,
      );
      notifyListeners();
      _guardarEnFirestore();
    }
  }
}
