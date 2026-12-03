import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/componentes_provider.dart';
import 'screens/home_screen.dart';
import 'services/local_storage_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalStorageService.instance.inicializar();
  runApp(const PromedioApp());
}

/// Widget raíz de la aplicación PromedioApp.
final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

class PromedioApp extends StatelessWidget {
  final bool firebaseInicializado;
  const PromedioApp({super.key, this.firebaseInicializado = false});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ComponentesProvider(),
      child: MaterialApp(
        scaffoldMessengerKey: scaffoldMessengerKey,
        title: 'Pondera',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        home: const HomeScreen(),
      ),
    );
  }
}
