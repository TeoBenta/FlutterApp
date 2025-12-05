import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'screens/home_screen.dart';
import 'screens/scanner_screen.dart';
import 'screens/data_screen.dart';
import 'utils/constants.dart';

/// Point d'entrée de l'application
/// 
/// Configure et lance l'application Flutter avec :
/// - Le routing (GoRouter)
/// - Le thème Material 3
/// - Les écrans principaux
void main() {
  // S'assurer que Flutter est initialisé
  WidgetsFlutterBinding.ensureInitialized();
  
  runApp(const BleMonitorApp());
}

/// Widget racine de l'application BLE Monitor
/// 
/// Configure :
/// - Le thème visuel (Material 3)
/// - La navigation (GoRouter)
/// - Les routes de l'application
class BleMonitorApp extends StatelessWidget {
  const BleMonitorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      // ═══════════════════════════════════════════════════════════════════════
      // Configuration générale
      // ═══════════════════════════════════════════════════════════════════════
      
      title: 'STM32 BLE Monitor',
      debugShowCheckedModeBanner: false,
      
      // ═══════════════════════════════════════════════════════════════════════
      // Thème de l'application
      // ═══════════════════════════════════════════════════════════════════════
      
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system, // Suit le thème système
      
      // ═══════════════════════════════════════════════════════════════════════
      // Configuration du routing (GoRouter)
      // ═══════════════════════════════════════════════════════════════════════
      
      routerConfig: _router,
    );
  }

  /// Configuration des routes de l'application
  /// 
  /// Routes disponibles :
  /// - `/` : Écran d'accueil avec présentation
  /// - `/scanner` : Scanner BLE pour trouver les périphériques
  /// - `/data` : Affichage des données IMU en temps réel
  static final GoRouter _router = GoRouter(
    // Route initiale au démarrage
    initialLocation: '/',
    
    // Définition des routes
    routes: [
      // ═══════════════════════════════════════════════════════════════════════
      // Route : Écran d'accueil
      // ═══════════════════════════════════════════════════════════════════════
      GoRoute(
        path: '/',
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),
      
      // ═══════════════════════════════════════════════════════════════════════
      // Route : Scanner BLE
      // ═══════════════════════════════════════════════════════════════════════
      GoRoute(
        path: '/scanner',
        name: 'scanner',
        builder: (context, state) => const ScannerScreen(),
      ),
      
      // ═══════════════════════════════════════════════════════════════════════
      // Route : Affichage des données
      // ═══════════════════════════════════════════════════════════════════════
      GoRoute(
        path: '/data',
        name: 'data',
        builder: (context, state) => const DataScreen(),
      ),
    ],
    
    // ═══════════════════════════════════════════════════════════════════════
    // Gestion des erreurs de navigation
    // ═══════════════════════════════════════════════════════════════════════
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(
        title: const Text('Erreur'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: AppTheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Page introuvable',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              state.uri.toString(),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => context.go('/'),
              icon: const Icon(Icons.home),
              label: const Text('Retour à l\'accueil'),
            ),
          ],
        ),
      ),
    ),
  );
}
