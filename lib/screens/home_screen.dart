import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/componentes_provider.dart';
import '../widgets/app_bar_nivel.dart';
import '../widgets/boton_punteado.dart';
import '../widgets/card_resultado.dart';
import '../widgets/fila_componente.dart';
import '../widgets/linea_pesos.dart';
import '../services/calculadora_promedio.dart';
import '../services/auth_service.dart';

import 'ciclos_screen.dart';
import 'historial_notas_screen.dart';
import 'recordatorios_screen.dart';

/// Pantalla principal: calculadora rapida de promedio ponderado.
/// Funciona de forma 100% local y offline en el dispositivo.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _confirmarReinicio(BuildContext context) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Reiniciar la calculadora?'),
        content: const Text(
          'Se borrarán los componentes actuales y volverás a 2 filas vacías.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reiniciar'),
          ),
        ],
      ),
    );

    if (confirmar == true && context.mounted) {
      context.read<ComponentesProvider>().reiniciar();
    }
  }

  Future<void> _confirmarEliminarCuenta(BuildContext context) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Restablecer todos los datos?'),
        content: const Text(
          'Esta acción es permanente. Se borrarán todos tus datos guardados en este dispositivo (ciclos, cursos, notas y recordatorios).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Restablecer'),
          ),
        ],
      ),
    );

    if (confirmar != true || !context.mounted) return;

    try {
      await AuthService().eliminarCuenta();
      if (context.mounted) {
        context.read<ComponentesProvider>().reiniciar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Tus datos locales han sido restablecidos con éxito.',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudieron restablecer los datos.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final reiniciar = IconButton(
      icon: const Icon(Icons.restart_alt_rounded),
      tooltip: 'Reiniciar calculadora',
      onPressed: () => _confirmarReinicio(context),
    );

    return Scaffold(
      appBar: AppBarNivel(
        padre: 'Pondera',
        titulo: 'Calculadora rápida',
        mostrarAtras: false,
        acciones: [
          // H33 - Historial de notas
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: 'Historial de notas',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HistorialNotasScreen()),
              );
            },
          ),

          // H10 - Acceso a gestión de ciclos
          IconButton(
            icon: const Icon(Icons.school_rounded),
            tooltip: 'Mis ciclos',
            onPressed: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const CiclosScreen()));
            },
          ),

          // H26 - Acceso a recordatorios de evaluaciones
          IconButton(
            icon: const Icon(Icons.event_note_rounded),
            tooltip: 'Recordatorios',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const RecordatoriosScreen()),
              );
            },
          ),

          reiniciar,

          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            tooltip: 'Opciones',
            onSelected: (value) async {
              if (value == 'restablecer_datos') {
                await _confirmarEliminarCuenta(context);
              } else if (value == 'acerca_de') {
                showAboutDialog(
                  context: context,
                  applicationName: 'Pondera',
                  applicationVersion: '1.0.0',
                  applicationLegalese:
                      '© 2026 Elvis Mamani Valdivia\nTus datos se almacenan 100% de forma local y privada en tu dispositivo.',
                );
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'acerca_de',
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded),
                    SizedBox(width: 8),
                    Text('Acerca de Pondera'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'restablecer_datos',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_sweep_rounded,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Restablecer datos',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),

      body: Consumer<ComponentesProvider>(
        builder: (context, provider, child) {
          final componentes = provider.componentes;
          final promedio = CalculadoraPromedio.calcularPromedio(componentes);

          String textoSinNota = 'Sin notas aún';
          String? subtituloSinNota;

          if (promedio == null) {
            if (!provider.esSumaPesosValida) {
              textoSinNota = 'Completa los pesos';
              subtituloSinNota = 'Deben sumar 100% para calcular';
            } else {
              textoSinNota = 'Revisa los datos';
              subtituloSinNota = 'Notas de 0 a 20 y pesos mayores a 0';
            }
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              CardResultado(
                nota: promedio,
                titulo: 'Promedio final',
                subtitulo: promedio == null ? subtituloSinNota : null,
                textoSinNota: textoSinNota,
              ),

              const SizedBox(height: 16),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: LineaPesos(suma: provider.sumaPesos),
              ),

              const SizedBox(height: 16),

              const _EncabezadoTabla(),

              const SizedBox(height: 8),

              for (final item in componentes) ...[
                FilaComponente(
                  key: ValueKey(item.id),
                  componente: item,
                  puedeEliminar: provider.puedeEliminar,
                ),
                const SizedBox(height: 8),
              ],

              const SizedBox(height: 4),

              BotonPunteado(
                texto: 'Agregar componente',
                onPressed: provider.agregarComponente,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EncabezadoTabla extends StatelessWidget {
  const _EncabezadoTabla();

  @override
  Widget build(BuildContext context) {
    final estilo = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );

    return ExcludeSemantics(
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text('Componente', style: estilo),
            ),
          ),
          const SizedBox(width: ColumnasComponente.separacion),
          SizedBox(
            width: ColumnasComponente.nota,
            child: Text('Nota', textAlign: TextAlign.center, style: estilo),
          ),
          const SizedBox(width: ColumnasComponente.separacion),
          SizedBox(
            width: ColumnasComponente.peso,
            child: Text('Peso %', textAlign: TextAlign.center, style: estilo),
          ),
          const SizedBox(width: ColumnasComponente.borrar + 8),
        ],
      ),
    );
  }
}
