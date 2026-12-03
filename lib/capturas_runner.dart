import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/componentes_provider.dart';
import 'screens/ciclos_screen.dart';
import 'screens/cursos_screen.dart';
import 'screens/home_screen.dart';
import 'screens/recordatorios_screen.dart';
import 'screens/simulador_screen.dart';
import 'screens/unidades_screen.dart';
import 'services/local_storage_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalStorageService.instance.inicializar();
  runApp(const CapturasApp());
}

class CapturasApp extends StatefulWidget {
  const CapturasApp({super.key});

  @override
  State<CapturasApp> createState() => _CapturasAppState();
}

class _CapturasAppState extends State<CapturasApp> {
  int _step = 0;

  @override
  void initState() {
    super.initState();
    _startScreenshots();
  }

  Future<void> _startScreenshots() async {
    // Esperar a que la primera pantalla monte y estabilice
    await Future.delayed(const Duration(seconds: 4));
    debugPrint('===SCREEN_READY_01===');

    await Future.delayed(const Duration(seconds: 4));
    if (!mounted) return;
    setState(() => _step = 1);
    await Future.delayed(const Duration(seconds: 2));
    debugPrint('===SCREEN_READY_02===');

    await Future.delayed(const Duration(seconds: 4));
    if (!mounted) return;
    setState(() => _step = 2);
    await Future.delayed(const Duration(seconds: 2));
    debugPrint('===SCREEN_READY_03===');

    await Future.delayed(const Duration(seconds: 4));
    if (!mounted) return;
    setState(() => _step = 3);
    await Future.delayed(const Duration(seconds: 2));
    debugPrint('===SCREEN_READY_04===');

    await Future.delayed(const Duration(seconds: 4));
    if (!mounted) return;
    setState(() => _step = 4);
    await Future.delayed(const Duration(seconds: 2));
    debugPrint('===SCREEN_READY_05===');

    await Future.delayed(const Duration(seconds: 4));
    if (!mounted) return;
    setState(() => _step = 5);
    await Future.delayed(const Duration(seconds: 2));
    debugPrint('===SCREEN_READY_06===');

    await Future.delayed(const Duration(seconds: 4));
    debugPrint('===SCREEN_ALL_DONE===');
  }

  Widget _getScreen() {
    switch (_step) {
      case 0:
        return const HomeScreen(key: ValueKey('step_0'));
      case 1:
        return const CiclosScreen(key: ValueKey('step_1'));
      case 2:
        return const CursosScreen(
          key: ValueKey('step_2'),
          cicloId: 'ciclo_1',
          cicloNombre: '2025-I',
        );
      case 3:
        return const UnidadesScreen(
          key: ValueKey('step_3'),
          cursoId: 'curso_1',
          cursoNombre: 'Desarrollo Móvil II',
        );
      case 4:
        return const SimuladorScreen(
          key: ValueKey('step_4'),
          cursoId: 'curso_1',
          cursoNombre: 'Desarrollo Móvil II',
          cicloNombre: '2025-I',
        );
      case 5:
        return const RecordatoriosScreen(key: ValueKey('step_5'));
      default:
        return const HomeScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ComponentesProvider(),
      child: MaterialApp(
        title: 'Pondera',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        home: _getScreen(),
      ),
    );
  }
}
