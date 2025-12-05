import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import '../models/ble_device_model.dart';
import '../services/ble_service.dart';
import '../utils/constants.dart';

/// Écran de scan des périphériques BLE
///
/// Permet de :
/// - Démarrer/arrêter un scan BLE
/// - Afficher la liste des périphériques découverts
/// - Se connecter à un périphérique sélectionné
/// - Gérer les permissions Bluetooth et localisation
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  /// Service BLE (Singleton)
  final _bleService = BleService();

  /// Liste des périphériques découverts
  List<BleDeviceModel> _devices = [];

  /// Indique si un scan est en cours
  bool _isScanning = false;

  /// Message d'erreur si une erreur survient
  String? _errorMessage;

  @override
  void initState() {
    super.initState();

    // Écouter les périphériques scannés
    _bleService.scannedDevicesStream.listen((devices) {
      if (mounted) {
        setState(() {
          _devices = devices;
        });
      }
    });

    // Écouter l'état du scan
    _bleService.addListener(() {
      if (mounted) {
        setState(() {
          _isScanning = _bleService.isScanning;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ═══════════════════════════════════════════════════════════════════════
      // AppBar
      // ═══════════════════════════════════════════════════════════════════════
      appBar: AppBar(
        title: const Text('Scanner BLE'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/'),
        ),
        actions: [
          // Bouton d'aide
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () => _showHelpDialog(),
          ),
        ],
      ),

      // ═══════════════════════════════════════════════════════════════════════
      // Corps de l'écran
      // ═══════════════════════════════════════════════════════════════════════
      body: Column(
        children: [
          // ═══════════════════════════════════════════════════════════════════
          // Bannière d'information
          // ═══════════════════════════════════════════════════════════════════
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: AppTheme.info.withValues(alpha: 0.1),
            child: Row(
              children: [
                Icon(
                  _isScanning ? Icons.bluetooth_searching : Icons.bluetooth,
                  color: AppTheme.info,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _isScanning
                        ? 'Recherche en cours... (${_devices.length} trouvé${_devices.length > 1 ? 's' : ''})'
                        : 'Appuyez sur le bouton pour démarrer le scan',
                    style: TextStyle(
                      color: AppTheme.info,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ═══════════════════════════════════════════════════════════════════
          // Message d'erreur (si présent)
          // ═══════════════════════════════════════════════════════════════════
          if (_errorMessage != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: AppTheme.error.withValues(alpha: 0.1),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: AppTheme.error),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: AppTheme.error),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => setState(() => _errorMessage = null),
                  ),
                ],
              ),
            ),

          // ═══════════════════════════════════════════════════════════════════
          // Liste des périphériques
          // ═══════════════════════════════════════════════════════════════════
          Expanded(
            child: _devices.isEmpty ? _buildEmptyState() : _buildDeviceList(),
          ),
        ],
      ),

      // ═══════════════════════════════════════════════════════════════════════
      // Bouton flottant - Démarrer/Arrêter le scan
      // ═══════════════════════════════════════════════════════════════════════
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isScanning ? _stopScan : _startScan,
        icon: Icon(_isScanning ? Icons.stop : Icons.bluetooth_searching),
        label: Text(_isScanning ? 'Arrêter' : 'Scanner'),
        backgroundColor: _isScanning ? AppTheme.warning : AppTheme.primary,
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Widgets - État vide
  // ═══════════════════════════════════════════════════════════════════════════

  /// Affiche un message quand aucun périphérique n'est trouvé
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bluetooth_disabled, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 24),
            Text(
              _isScanning
                  ? 'Recherche en cours...'
                  : 'Aucun périphérique trouvé',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(color: Colors.grey[600]),
            ),
            const SizedBox(height: 12),
            Text(
              _isScanning
                  ? 'Assurez-vous que votre STM32 est allumé\net en mode advertising'
                  : 'Appuyez sur le bouton pour démarrer le scan',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
            if (_isScanning) ...[
              const SizedBox(height: 24),
              const CircularProgressIndicator(),
            ],
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Widgets - Liste des périphériques
  // ═══════════════════════════════════════════════════════════════════════════

  /// Affiche la liste des périphériques découverts
  Widget _buildDeviceList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _devices.length,
      itemBuilder: (context, index) {
        final device = _devices[index];
        return _buildDeviceCard(device);
      },
    );
  }

  /// Carte représentant un périphérique BLE
  Widget _buildDeviceCard(BleDeviceModel device) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _connectToDevice(device),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Icône Bluetooth
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.bluetooth,
                  color: AppTheme.primary,
                  size: 32,
                ),
              ),

              const SizedBox(width: 16),

              // Informations du périphérique
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Nom du périphérique
                    Text(
                      device.displayName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Adresse MAC
                    Text(
                      device.address,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Indicateur de signal
                    Text(
                      device.signalIcon,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),

              // Icône de connexion
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Méthodes - Actions
  // ═══════════════════════════════════════════════════════════════════════════

  /// Démarre le scan BLE après avoir vérifié les permissions
  Future<void> _startScan() async {
    try {
      setState(() => _errorMessage = null);

      // Vérifier que le Bluetooth est disponible
      if (!await FlutterBluePlus.isSupported) {
        setState(() {
          _errorMessage = AppConstants.errorBluetoothUnavailable;
        });
        return;
      }

      // Vérifier que le Bluetooth est activé
      final adapterState = await FlutterBluePlus.adapterState.first;
      if (adapterState != BluetoothAdapterState.on) {
        setState(() {
          _errorMessage = AppConstants.errorBluetoothDisabled;
        });
        // Sur Android, on peut demander d'activer le Bluetooth
        await FlutterBluePlus.turnOn();
        return;
      }

      // Note: flutter_blue_plus gère automatiquement les permissions
      // On n'a pas besoin de les demander explicitement

      // Démarrer le scan (flutter_blue_plus demandera les permissions si nécessaire)
      await _bleService.startScan();
    } catch (e) {
      setState(() {
        _errorMessage = 'Erreur: $e';
      });
      debugPrint('Erreur lors du scan: $e');
    }
  }

  /// Arrête le scan BLE
  Future<void> _stopScan() async {
    await _bleService.stopScan();
  }

  /// Se connecte à un périphérique
  ///
  /// Cette méthode :
  /// 1. Affiche un dialogue de chargement
  /// 2. Se connecte au périphérique
  /// 3. Navigue vers l'écran de données dès que la connexion est établie
  Future<void> _connectToDevice(BleDeviceModel device) async {
    try {
      // Arrêter le scan si en cours
      if (_isScanning) {
        await _bleService.stopScan();
      }

      setState(() => _errorMessage = null);

      debugPrint('🔄 Début de la connexion à ${device.address}');

      // Afficher un dialogue de chargement
      if (!mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext dialogContext) => PopScope(
          canPop: false,
          child: Center(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    const Text(
                      'Connexion en cours...',
                      style: TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      device.displayName,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      // Tenter la connexion
      await _bleService.connectToDevice(device.address);

      debugPrint('✅ Connexion établie !');

      // Fermer le dialogue
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();

        // Attendre un court instant pour que le dialogue se ferme
        await Future.delayed(const Duration(milliseconds: 300));

        // Naviguer vers l'écran de données
        if (mounted) {
          debugPrint('🚀 Navigation vers /data');
          context.go('/data');
        }
      }
    } catch (e) {
      debugPrint('❌ Erreur connexion: $e');

      // Fermer le dialogue si ouvert
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      // Afficher l'erreur
      if (mounted) {
        setState(() {
          _errorMessage = 'Échec de la connexion: ${e.toString()}';
        });

        // Afficher un snackbar
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Échec de la connexion: ${e.toString()}'),
            backgroundColor: AppTheme.error,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'OK',
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );
      }
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Méthodes - Permissions
  // ═══════════════════════════════════════════════════════════════════════════

  /// Demande les permissions nécessaires pour le BLE
  Future<bool> _requestPermissions() async {
    try {
      if (Theme.of(context).platform == TargetPlatform.android) {
        // Vérifier d'abord les statuts actuels
        final bluetoothScanStatus = await Permission.bluetoothScan.status;
        final bluetoothConnectStatus = await Permission.bluetoothConnect.status;
        final locationStatus = await Permission.location.status;

        // Si toutes les permissions sont déjà accordées
        if (bluetoothScanStatus.isGranted &&
            bluetoothConnectStatus.isGranted &&
            locationStatus.isGranted) {
          return true;
        }

        // Demander les permissions
        final statuses = await [
          Permission.bluetoothScan,
          Permission.bluetoothConnect,
          Permission.location,
        ].request();

        // Vérifier que toutes les permissions sont accordées
        return statuses.values.every(
          (status) => status.isGranted || status.isLimited,
        );
      } else if (Theme.of(context).platform == TargetPlatform.iOS) {
        final bluetooth = await Permission.bluetooth.request();
        return bluetooth.isGranted;
      }

      return false;
    } catch (e) {
      debugPrint('Erreur lors de la demande de permissions: $e');
      // En cas d'erreur, essayer quand même avec flutter_blue_plus
      return true; // Laisser flutter_blue_plus gérer les permissions
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Méthodes - Dialogues
  // ═══════════════════════════════════════════════════════════════════════════

  /// Affiche un dialogue d'aide
  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.help_outline, color: AppTheme.info),
            SizedBox(width: 8),
            Text('Aide'),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Comment utiliser le scanner :',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('1. Allumez votre STM32'),
              Text('2. Appuyez sur le bouton "Scanner"'),
              Text('3. Attendez que votre périphérique apparaisse'),
              Text('4. Touchez-le pour vous connecter'),
              SizedBox(height: 16),
              Text(
                'Problèmes courants :',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('• Assurez-vous que le Bluetooth est activé'),
              Text('• Activez la localisation (requis sur Android)'),
              Text('• Vérifiez que le STM32 est en mode advertising'),
              Text('• Rapprochez-vous du périphérique'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Compris'),
          ),
        ],
      ),
    );
  }
}
