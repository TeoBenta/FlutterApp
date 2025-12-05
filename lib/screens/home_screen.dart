import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../utils/constants.dart';

/// Écran d'accueil de l'application
/// 
/// Présente l'application et ses fonctionnalités principales.
/// Affiche un carrousel de fonctionnalités avec des illustrations.
/// Bouton principal pour accéder au scanner BLE.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// Contrôleur du PageView pour le carrousel
  final PageController _pageController = PageController();
  
  /// Index de la page actuelle du carrousel
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // ═══════════════════════════════════════════════════════════════
            // En-tête avec logo et titre
            // ═══════════════════════════════════════════════════════════════
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  // Icône principale
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.bluetooth,
                      size: 48,
                      color: AppTheme.primary,
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Titre de l'application
                  Text(
                    'STM32 BLE Monitor',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primary,
                    ),
                  ),
                  
                  const SizedBox(height: 8),
                  
                  // Sous-titre
                  Text(
                    'Monitoring des données IMU en temps réel',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

            // ═══════════════════════════════════════════════════════════════
            // Carrousel des fonctionnalités
            // ═══════════════════════════════════════════════════════════════
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                  });
                },
                children: [
                  _buildFeaturePage(
                    icon: Icons.bluetooth_searching,
                    title: 'Scan BLE',
                    description: 'Recherchez et détectez automatiquement les '
                        'périphériques STM32 à proximité',
                    color: AppTheme.info,
                  ),
                  _buildFeaturePage(
                    icon: Icons.thermostat,
                    title: 'Température',
                    description: 'Surveillez la température du capteur en '
                        'temps réel avec précision',
                    color: AppTheme.accent,
                  ),
                  _buildFeaturePage(
                    icon: Icons.speed,
                    title: 'Accéléromètre',
                    description: 'Visualisez les données d\'accélération sur '
                        'les 3 axes (X, Y, Z) en g',
                    color: Colors.purple,
                  ),
                  _buildFeaturePage(
                    icon: Icons.rotate_right,
                    title: 'Gyroscope',
                    description: 'Mesurez la vitesse de rotation sur les 3 axes '
                        'en degrés par seconde',
                    color: AppTheme.success,
                  ),
                ],
              ),
            ),

            // ═══════════════════════════════════════════════════════════════
            // Indicateurs de page (dots)
            // ═══════════════════════════════════════════════════════════════
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (index) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _currentPage == index ? 32 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _currentPage == index
                          ? AppTheme.primary
                          : Colors.grey[300],
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ),

            // ═══════════════════════════════════════════════════════════════
            // Bouton principal - Scanner
            // ═══════════════════════════════════════════════════════════════
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    // Navigation vers l'écran de scan
                    context.go('/scanner');
                  },
                  icon: const Icon(Icons.bluetooth_searching, size: 24),
                  label: const Text(
                    'Scanner les périphériques',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Construit une page de fonctionnalité pour le carrousel
  Widget _buildFeaturePage({
    required IconData icon,
    required String title,
    required String description,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icône de la fonctionnalité
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 64,
              color: color,
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Titre de la fonctionnalité
          Text(
            title,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 16),
          
          // Description de la fonctionnalité
          Text(
            description,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Colors.grey[600],
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

