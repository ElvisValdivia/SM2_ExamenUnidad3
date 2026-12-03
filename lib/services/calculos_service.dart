import '../models/componente_evaluacion.dart';
import 'local_storage_service.dart';

class CalculosService {
  final LocalStorageService _storage = LocalStorageService.instance;

  Future<void> guardar(
    dynamic uid,
    List<ComponenteEvaluacion> componentes,
  ) async {
    final data = componentes.map((c) => c.toMap()).toList();
    await _storage.guardarCalculoRapido(data);
  }

  Future<List<ComponenteEvaluacion>> cargar([dynamic uid]) async {
    try {
      final data = await _storage.cargarCalculoRapido();
      if (data.isNotEmpty) {
        return data.map((e) => ComponenteEvaluacion.fromMap(e)).toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }
}
