import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'dart:async';
import '../models/imu_data_model.dart';
import '../services/ble_service.dart';
import '../utils/constants.dart';

/// Écran d'affichage des données IMU en temps réel
/// 
/// Affiche :
/// - Température du capteur
/// - Accéléromètre (3 axes)
/// - Gyroscope (3 axes)
/// - Logs de débogage
/// 
/// Les données sont mises à jour en temps réel via le service BLE
class DataScreen extends StatefulWidget {
  const DataScreen({super.key});

  @override
  State<DataScreen> createState() => _DataScreenState();
}

class _DataScreenState extends State<DataScreen> with SingleTickerProviderStateMixin {
  /// Service BLE (Singleton)
  final _bleService = BleService();
  
  /// Dernières données IMU reçues
  ImuDataModel? _latestData;
  
  /// Logs de débogage
  final List<String> _debugLogs = [];
  
  /// Indique si les données sont reçues
  bool _isReceivingData = false;
  
  /// Timer pour détecter l'absence de données
  Timer? _dataTimeoutTimer;
  
  /// Contrôleur pour l'animation du bouton de déconnexion
  late AnimationController _animationController;
  
  /// Contrôleur de scroll pour les logs
  final ScrollController _logScrollController = ScrollController();
  
  /// Abonnement au stream des données IMU
  StreamSubscription? _imuDataSubscription;
  
  /// Abonnement au stream des logs
  StreamSubscription? _debugLogSubscription;
  
  /// Abonnement au stream de l'état de connexion
  StreamSubscription? _connectionStateSubscription;

  @override
  void initState() {
    super.initState();
    
    debugPrint('📱 DataScreen - initState()');
    
    // Initialiser l'animation AVANT tout le reste
    // (pour éviter l'erreur LateInitializationError dans dispose)
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);
    
    debugPrint('✅ DataScreen - Configuration des écouteurs...');
    
    // Écouter l'état de connexion pour détecter les déconnexions
    _connectionStateSubscription = _bleService.connectionStateStream.listen(
      (state) {
        debugPrint('📡 DataScreen - État connexion: $state');
        if (state == BluetoothConnectionState.disconnected) {
          debugPrint('⚠️ DataScreen - Déconnexion détectée');
          if (mounted) {
            context.go('/scanner');
          }
        }
      },
      onError: (error) {
        debugPrint('❌ DataScreen - Erreur stream connexion: $error');
      },
      cancelOnError: false,
    );
    
    // Écouter les données IMU
    _imuDataSubscription = _bleService.imuDataStream.listen(
      (data) {
        debugPrint('📊 DataScreen - Données reçues');
        if (mounted) {
          setState(() {
            _latestData = data;
            _isReceivingData = true;
          });
        }
        
        // Réinitialiser le timer de timeout
        _resetDataTimeout();
      },
      onError: (error) {
        debugPrint('❌ DataScreen - Erreur stream données: $error');
      },
      cancelOnError: false,
    );
    
    // Écouter les logs de débogage
    _debugLogSubscription = _bleService.debugLogStream.listen(
      (log) {
        if (mounted) {
          setState(() {
            _debugLogs.add(log);
            
            // Limiter à 100 logs
            if (_debugLogs.length > 100) {
              _debugLogs.removeAt(0);
            }
          });
        }
        
        // Auto-scroll vers le bas
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_logScrollController.hasClients) {
            _logScrollController.animateTo(
              _logScrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });
      },
      onError: (error) {
        debugPrint('❌ DataScreen - Erreur stream logs: $error');
      },
      cancelOnError: false,
    );
    
    // Démarrer le timer de timeout
    _resetDataTimeout();
    
    debugPrint('✅ DataScreen - Initialisation terminée');
  }

  /// Réinitialise le timer de timeout des données
  void _resetDataTimeout() {
    _dataTimeoutTimer?.cancel();
    _dataTimeoutTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        setState(() {
          _isReceivingData = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _dataTimeoutTimer?.cancel();
    // L'animation controller est toujours initialisé en début de initState()
    _animationController.dispose();
    _logScrollController.dispose();
    _imuDataSubscription?.cancel();
    _debugLogSubscription?.cancel();
    _connectionStateSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ═══════════════════════════════════════════════════════════════════════
      // AppBar
      // ═══════════════════════════════════════════════════════════════════════
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Données en direct'),
            Text(
              _bleService.connectedDevice?.platformName ?? 'STM32',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => _disconnect(),
        ),
        actions: [
          // Indicateur de réception
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: AnimatedOpacity(
                opacity: _isReceivingData ? 1.0 : 0.3,
                duration: const Duration(milliseconds: 500),
                child: Row(
                  children: [
                    Icon(
                      Icons.circle,
                      size: 12,
                      color: _isReceivingData ? AppTheme.success : Colors.grey,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _isReceivingData ? 'Actif' : 'En attente',
                      style: TextStyle(
                        fontSize: 12,
                        color: _isReceivingData ? AppTheme.success : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),

      // ═══════════════════════════════════════════════════════════════════════
      // Corps de l'écran
      // ═══════════════════════════════════════════════════════════════════════
      body: _latestData == null
          ? _buildWaitingState()
          : _buildDataDisplay(),

      // ═══════════════════════════════════════════════════════════════════════
      // Bouton flottant - Déconnexion
      // ═══════════════════════════════════════════════════════════════════════
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _disconnect,
        icon: const Icon(Icons.bluetooth_disabled),
        label: const Text('Déconnecter'),
        backgroundColor: AppTheme.error,
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Widgets - État d'attente
  // ═══════════════════════════════════════════════════════════════════════════

  /// Affiche un message en attendant les premières données
  Widget _buildWaitingState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FadeTransition(
              opacity: _animationController,
              child: Icon(
                Icons.bluetooth_connected,
                size: 80,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Connecté !',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'En attente des données IMU...',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.grey[700],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Les données vont apparaître automatiquement',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            const CircularProgressIndicator(),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.info.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.info.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: AppTheme.info,
                    size: 32,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Assurez-vous que votre STM32\nenvoie les données IMU',
                    style: TextStyle(
                      color: AppTheme.info,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Widgets - Affichage des données
  // ═══════════════════════════════════════════════════════════════════════════

  /// Affiche les données IMU
  Widget _buildDataDisplay() {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          // Onglets
          const TabBar(
            labelColor: AppTheme.primary,
            unselectedLabelColor: Colors.grey,
            indicatorColor: AppTheme.primary,
            tabs: [
              Tab(icon: Icon(Icons.assessment), text: 'Données'),
              Tab(icon: Icon(Icons.terminal), text: 'Logs'),
            ],
          ),
          
          // Contenu des onglets
          Expanded(
            child: TabBarView(
              children: [
                _buildDataTab(),
                _buildLogsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Onglet des données décryptées
  Widget _buildDataTab() {
    if (_latestData == null) return const SizedBox();
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Carte Température
          _buildTemperatureCard(_latestData!),
          const SizedBox(height: 16),
          
          // Carte Accéléromètre
          _buildAccelerometerCard(_latestData!),
          const SizedBox(height: 16),
          
          // Carte Gyroscope
          _buildGyroscopeCard(_latestData!),
          const SizedBox(height: 80), // Espace pour le FAB
        ],
      ),
    );
  }

  /// Onglet des logs de débogage
  Widget _buildLogsTab() {
    return Container(
      color: Colors.black87,
      child: ListView.builder(
        controller: _logScrollController,
        padding: const EdgeInsets.all(16),
        itemCount: _debugLogs.length,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              _debugLogs[index],
              style: const TextStyle(
                color: Colors.greenAccent,
                fontFamily: 'monospace',
                fontSize: 12,
              ),
            ),
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Widgets - Cartes de données
  // ═══════════════════════════════════════════════════════════════════════════

  /// Carte de température
  Widget _buildTemperatureCard(ImuDataModel data) {
    return Card(
      color: AppTheme.temperatureCard,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.thermostat, color: AppTheme.accent, size: 32),
                const SizedBox(width: 12),
                Text(
                  'TEMPÉRATURE',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              '${data.temperature.toStringAsFixed(2)}°C',
              style: Theme.of(context).textTheme.displayMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Carte d'accéléromètre
  Widget _buildAccelerometerCard(ImuDataModel data) {
    return Card(
      color: AppTheme.accelerometerCard,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.speed, color: Colors.purple, size: 32),
                const SizedBox(width: 12),
                Text(
                  'ACCÉLÉROMÈTRE',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.purple,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _buildAxisRow('X', data.accelX, 'g', Colors.red),
            const SizedBox(height: 12),
            _buildAxisRow('Y', data.accelY, 'g', Colors.green),
            const SizedBox(height: 12),
            _buildAxisRow('Z', data.accelZ, 'g', Colors.blue),
          ],
        ),
      ),
    );
  }

  /// Carte de gyroscope
  Widget _buildGyroscopeCard(ImuDataModel data) {
    return Card(
      color: AppTheme.gyroscopeCard,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.rotate_right, color: AppTheme.success, size: 32),
                const SizedBox(width: 12),
                Text(
                  'GYROSCOPE',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.success,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _buildAxisRow('X', data.gyroX, 'dps', Colors.red),
            const SizedBox(height: 12),
            _buildAxisRow('Y', data.gyroY, 'dps', Colors.green),
            const SizedBox(height: 12),
            _buildAxisRow('Z', data.gyroZ, 'dps', Colors.blue),
          ],
        ),
      ),
    );
  }

  /// Ligne d'affichage d'un axe
  Widget _buildAxisRow(String axis, double value, String unit, Color color) {
    // Calculer la largeur de la barre (max 100%)
    final barWidth = (value.abs() * 0.3).clamp(0.0, 1.0);
    
    return Row(
      children: [
        // Label de l'axe
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text(
              axis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ),
        
        const SizedBox(width: 12),
        
        // Barre de progression
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Valeur numérique
              Text(
                '${value >= 0 ? '+' : ''}${value.toStringAsFixed(3)} $unit',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(height: 4),
              // Barre
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: barWidth,
                  backgroundColor: Colors.grey[300],
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                  minHeight: 8,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Méthodes - Actions
  // ═══════════════════════════════════════════════════════════════════════════

  /// Déconnecte du périphérique et retourne au scanner
  Future<void> _disconnect() async {
    // Afficher une confirmation
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Déconnecter'),
          ),
        ],
      ),
    );
    
    if (confirmed == true) {
      await _bleService.disconnect();
      if (mounted) {
        context.go('/scanner');
      }
    }
  }
}

