// Pruebas unitarias del Examen Práctico U3 (Tipo 1).
// Verifican la lógica de negocio propia de Pondera, sin emulador.
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_moviles2_grupo03/models/componente_evaluacion.dart';
import 'package:proyecto_moviles2_grupo03/models/nota.dart';
import 'package:proyecto_moviles2_grupo03/models/tipo_evaluacion.dart';
import 'package:proyecto_moviles2_grupo03/models/unidad.dart';
import 'package:proyecto_moviles2_grupo03/services/calculadora_promedio.dart';
import 'package:proyecto_moviles2_grupo03/services/calculos_multinivel.dart';

ComponenteEvaluacion _componente(String id, double nota, double peso) =>
    ComponenteEvaluacion(
      id: id,
      nombre: 'Evaluación $id',
      nota: nota,
      peso: peso,
    );

EstructuraUnidad _unidad(String id, double peso, List<double> notas) =>
    EstructuraUnidad(
      unidad: Unidad(
        id: id,
        nombre: 'Unidad $id',
        cursoId: 'c1',
        porcentaje: peso,
      ),
      tipos: [
        EstructuraTipoEvaluacion(
          tipo: TipoEvaluacion(id: 't$id', nombre: 'Examen', porcentaje: 100),
          notas: [
            for (var i = 0; i < notas.length; i++)
              Nota(id: 'n$id$i', valor: notas[i], tipoEvaluacionId: 't$id'),
          ],
        ),
      ],
    );

void main() {
  group('Examen U3 - lógica de negocio de Pondera', () {
    test(
      'CalculadoraPromedio pondera las notas y marca aprobado desde 10.5',
      () {
        final componentes = [
          _componente('1', 12, 30),
          _componente('2', 15, 30),
          _componente('3', 9, 40),
        ];

        // 12*0.30 + 15*0.30 + 9*0.40 = 3.6 + 4.5 + 3.6 = 11.7
        final promedio = CalculadoraPromedio.calcularPromedio(componentes);

        expect(promedio, closeTo(11.7, 1e-9));
        expect(CalculadoraPromedio.esAprobado(promedio!), isTrue);
        expect(CalculadoraPromedio.esAprobado(10.4), isFalse);
      },
    );

    test('CalculadoraPromedio rechaza notas fuera de 0-20 y pesos que no suman '
        '100 %', () {
      final notaInvalida = [_componente('1', 21, 50), _componente('2', 14, 50)];
      final pesosIncompletos = [
        _componente('1', 14, 40),
        _componente('2', 16, 40),
      ];

      expect(CalculadoraPromedio.validarRangos(notaInvalida), isFalse);
      expect(CalculadoraPromedio.calcularPromedio(notaInvalida), isNull);
      expect(CalculadoraPromedio.validarSumaPesos(pesosIncompletos), isFalse);
      expect(CalculadoraPromedio.calcularPromedio(pesosIncompletos), isNull);
    });

    test('CalculosMultinivel calcula la nota final del curso por unidades', () {
      // Unidad 1 (30 %): promedio de 14 y 16 = 15
      // Unidad 2 (30 %): 12
      // Unidad 3 (40 %): 17
      // Final = 15*0.30 + 12*0.30 + 17*0.40 = 4.5 + 3.6 + 6.8 = 14.9
      final resultado = CalculosMultinivel.calcular([
        _unidad('1', 30, [14, 16]),
        _unidad('2', 30, [12]),
        _unidad('3', 40, [17]),
      ]);

      expect(resultado.estado, EstadoCalculoCurso.completo);
      expect(resultado.notaFinal, 14.9);
      expect(resultado.notasPorUnidad['1'], closeTo(15, 1e-9));
    });
  });
}
