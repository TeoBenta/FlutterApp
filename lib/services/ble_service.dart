import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import '../models/ble_device_model.dart';
import '../models/imu_data_model.dart';
import '../utils/constants.dart';

/// Service BLE - Gère toute la communication Bluetooth avec le STM32
///
/// Ce service est un Singleton qui gère :
/// - Le scan des périphériques BLE
/// - La connexion/déconnexion à un périphérique
/// - La découverte des services et caractéristiques
/// - L'activation des notifications
/// - La réception et le parsing des données IMU
///
/// Utilisation :
/// ```dart
/// final bleService = BleService();
/// await bleService.startScan();
/// await bleService.connectToDevice(device);
/// ```
class BleService extends ChangeNotifier {
  // ═══════════════════════════════════════════════════════════════════════════
  // Variables privées
  // ═══════════════════════════════════════════════════════════════════════════

  /// Périphérique actuellement connecté
  BluetoothDevice? _connectedDevice;

  /// Contrôleur de stream pour les périphériques scannés
  final _scannedDevicesController =
      StreamController<List<BleDeviceModel>>.broadcast();

  /// Contrôleur de stream pour les données IMU reçues
  final _imuDataController = StreamController<ImuDataModel>.broadcast();

  /// Contrôleur de stream pour l'état de connexion
  final _connectionStateController =
      StreamController<BluetoothConnectionState>.broadcast();

  /// Contrôleur de stream pour les logs de débogage
  final _debugLogController = StreamController<String>.broadcast();

  /// Liste des périphériques découverts (Map pour éviter les doublons)
  final Map<String, BleDeviceModel> _discoveredDevices = {};

  /// Abonnement au scan BLE
  StreamSubscription<List<ScanResult>>? _scanSubscription;

  /// Abonnement aux notifications BLE
  StreamSubscription? _notificationSubscription;

  /// Abonnement à l'état de connexion
  StreamSubscription<BluetoothConnectionState>? _connectionSubscription;

  /// Indique si un scan est en cours
  bool _isScanning = false;

  /// Dernières données IMU reçues
  ImuDataModel? _latestIMUData;

  // ═══════════════════════════════════════════════════════════════════════════
  // Singleton Pattern
  // ═══════════════════════════════════════════════════════════════════════════

  static final BleService _instance = BleService._internal();
  factory BleService() => _instance;
  BleService._internal();

  // ═══════════════════════════════════════════════════════════════════════════
  // Getters publics
  // ═══════════════════════════════════════════════════════════════════════════

  /// Dernières données IMU reçues
  ImuDataModel? get latestIMUData => _latestIMUData;

  /// Stream des données IMU reçues
  Stream<ImuDataModel> get imuDataStream => _imuDataController.stream;

  /// Stream des périphériques scannés
  Stream<List<BleDeviceModel>> get scannedDevicesStream =>
      _scannedDevicesController.stream;

  /// Stream de l'état de connexion
  Stream<BluetoothConnectionState> get connectionStateStream =>
      _connectionStateController.stream;

  /// Stream des logs de débogage
  Stream<String> get debugLogStream => _debugLogController.stream;

  /// Périphérique actuellement connecté (null si aucun)
  BluetoothDevice? get connectedDevice => _connectedDevice;

  /// Indique si un scan est en cours
  bool get isScanning => _isScanning;

  /// Indique si un périphérique est connecté
  bool get isConnected => _connectedDevice != null;

  // ═══════════════════════════════════════════════════════════════════════════
  // Méthodes publiques - SCAN
  // ═══════════════════════════════════════════════════════════════════════════

  /// Démarre le scan BLE pour trouver les périphériques à proximité
  ///
  /// Lance un scan de [AppConstants.scanDuration] secondes.
  /// Les périphériques trouvés sont émis via [scannedDevicesStream].
  ///
  /// Throws:
  /// - Exception si le Bluetooth n'est pas activé
  /// - Exception si les permissions ne sont pas accordées
  Future<void> startScan() async {
    try {
      _addLog('🔍 Démarrage du scan BLE...');

      // Vérifier que le Bluetooth est disponible
      if (!await FlutterBluePlus.isSupported) {
        throw Exception(AppConstants.errorBluetoothUnavailable);
      }

      // Vérifier que le Bluetooth est activé
      final adapterState = await FlutterBluePlus.adapterState.first;
      if (adapterState != BluetoothAdapterState.on) {
        throw Exception(AppConstants.errorBluetoothDisabled);
      }

      // Nettoyer la liste précédente
      _discoveredDevices.clear();
      _scannedDevicesController.add([]);

      // Arrêter le scan précédent si existant
      await stopScan();

      // Démarrer le scan
      await FlutterBluePlus.startScan(
        timeout: Duration(seconds: AppConstants.scanDuration),
      );

      _isScanning = true;
      notifyListeners();

      // Écouter les résultats du scan
      _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
        for (ScanResult result in results) {
          final device = BleDeviceModel(
            name: result.device.platformName.isNotEmpty
                ? result.device.platformName
                : null,
            address: result.device.remoteId.toString(),
            rssi: result.rssi,
          );

          // Ajouter à la map (évite les doublons par adresse)
          _discoveredDevices[device.address] = device;
        }

        // Émettre la liste mise à jour
        _scannedDevicesController.add(_discoveredDevices.values.toList());
      });

      _addLog('✅ Scan démarré (${AppConstants.scanDuration}s)');

      // Arrêter automatiquement après le timeout
      Future.delayed(Duration(seconds: AppConstants.scanDuration), () {
        stopScan();
      });
    } catch (e) {
      _addLog('❌ Erreur scan: $e');
      _isScanning = false;
      notifyListeners();
      rethrow;
    }
  }

  /// Arrête le scan BLE en cours
  Future<void> stopScan() async {
    try {
      await _scanSubscription?.cancel();
      _scanSubscription = null;

      final isScanning = await FlutterBluePlus.isScanning.first;
      if (isScanning) {
        await FlutterBluePlus.stopScan();
      }

      _isScanning = false;
      notifyListeners();

      _addLog('🛑 Scan arrêté');
    } catch (e) {
      _addLog('⚠️ Erreur arrêt scan: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Méthodes publiques - CONNEXION
  // ═══════════════════════════════════════════════════════════════════════════

  /// Se connecte à un périphérique BLE
  ///
  /// Établit une connexion GATT avec le périphérique spécifié,
  /// découvre les services et caractéristiques, et active les notifications.
  ///
  /// [deviceAddress] : Adresse MAC du périphérique (ex: "12:34:56:78:9A:BC")
  ///
  /// Throws:
  /// - Exception si la connexion échoue
  /// - Exception si les services ne sont pas découverts
  /// - Exception si la caractéristique ALL DATA n'est pas trouvée
  Future<void> connectToDevice(String deviceAddress) async {
    try {
      _addLog('🔄 Connexion à $deviceAddress...');

      // Arrêter le scan si en cours
      await stopScan();

      // Trouver le périphérique dans la liste des scans
      final device = FlutterBluePlus.lastScanResults
          .firstWhere((r) => r.device.remoteId.toString() == deviceAddress)
          .device;

      _connectedDevice = device;

      // Écouter les changements d'état de connexion
      _connectionSubscription = device.connectionState.listen((state) {
        _connectionStateController.add(state);
        _addLog('📡 État connexion: ${_connectionStateToString(state)}');

        if (state == BluetoothConnectionState.disconnected) {
          _handleDisconnection();
        }
      });

      // Se connecter avec timeout
      await device.connect(
        timeout: Duration(seconds: AppConstants.connectionTimeout),
        autoConnect: false,
      );

      _addLog('✅ Connecté !');

      // Découvrir les services
      _addLog('🔍 Découverte des services...');
      final services = await device.discoverServices();
      _addLog('✅ ${services.length} service(s) découvert(s)');

      // Afficher tous les services et caractéristiques pour le débogage
      _addLog('=== LISTE DES SERVICES ET CARACTÉRISTIQUES ===');
      for (var service in services) {
        _addLog(
          '📦 Service: ${service.uuid} (${service.uuid.toString().toUpperCase()})',
        );

        for (var characteristic in service.characteristics) {
          _addLog(
            '  📋 Caractéristique: ${characteristic.uuid} (${characteristic.uuid.toString().toUpperCase()})',
          );
          _addLog('     Propriétés: ${characteristic.properties}');

          // Afficher les descripteurs
          for (var descriptor in characteristic.descriptors) {
            _addLog('     - Descripteur: ${descriptor.uuid}');
          }
        }
      }
      _addLog('==========================================');

      // Trouver la caractéristique ALL DATA
      BluetoothCharacteristic? targetChar;

      for (var service in services) {
        for (var characteristic in service.characteristics) {
          // Vérifier si c'est la caractéristique ALL DATA (comparaison insensible à la casse)
          if (characteristic.uuid.toString().toLowerCase() ==
              AppConstants.charAllDataUuid.toLowerCase()) {
            targetChar = characteristic;
            _addLog(
              '✅ Caractéristique ALL DATA trouvée: ${characteristic.uuid}',
            );
            _addLog('    Propriétés: ${characteristic.properties}');
            break;
          }
        }

        if (targetChar != null) break;
      }

      if (targetChar == null) {
        throw Exception('Caractéristique ALL DATA non trouvée');
      }

      // Activer les notifications
      await _enableNotifications(targetChar);

      notifyListeners();
    } catch (e) {
      _addLog('❌ Erreur connexion: $e');
      await disconnect();
      rethrow;
    }
  }

  /// Se déconnecte du périphérique actuel
  Future<void> disconnect() async {
    try {
      _addLog('🔌 Déconnexion...');

      // Annuler les abonnements
      await _notificationSubscription?.cancel();
      _notificationSubscription = null;

      await _connectionSubscription?.cancel();
      _connectionSubscription = null;

      // Déconnecter le périphérique
      if (_connectedDevice != null) {
        await _connectedDevice!.disconnect();
      }

      _handleDisconnection();

      _addLog('✅ Déconnecté');
    } catch (e) {
      _addLog('⚠️ Erreur déconnexion: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Méthodes privées - NOTIFICATIONS
  // ═══════════════════════════════════════════════════════════════════════════

  // Clé ChaCha20 256 bits (doit correspondre exactement à celle du STM32)
  static const List<int> _chacha20Key = [
    0x1a,
    0x2b,
    0x3c,
    0x4d,
    0x5e,
    0x6f,
    0x70,
    0x81,
    0x92,
    0xa3,
    0xb4,
    0xc5,
    0xd6,
    0xe7,
    0xf8,
    0x09,
    0x0a,
    0x1b,
    0x2c,
    0x3d,
    0x4e,
    0x5f,
    0x60,
    0x71,
    0x82,
    0x93,
    0xa4,
    0xb5,
    0xc6,
    0xd7,
    0xe8,
    0xf9,
  ];

  // Rotation gauche 32 bits
  static int _rotl32(int v, int n) {
    return ((v << n) | (v >> (32 - n))) & 0xFFFFFFFF;
  }

  // Quarter round ChaCha20
  void _qr(List<int> s, int a, int b, int c, int d) {
    s[a] = (s[a] + s[b]) & 0xFFFFFFFF;
    s[d] ^= s[a];
    s[d] = _rotl32(s[d], 16);

    s[c] = (s[c] + s[d]) & 0xFFFFFFFF;
    s[b] ^= s[c];
    s[b] = _rotl32(s[b], 12);

    s[a] = (s[a] + s[b]) & 0xFFFFFFFF;
    s[d] ^= s[a];
    s[d] = _rotl32(s[d], 8);

    s[c] = (s[c] + s[d]) & 0xFFFFFFFF;
    s[b] ^= s[c];
    s[b] = _rotl32(s[b], 7);
  }

  /// Génère un bloc ChaCha20 (64 octets)
  Uint8List _chacha20Block(Uint8List key, Uint8List nonce, int counter) {
    final state = List<int>.filled(16, 0);
    final working = List<int>.filled(16, 0);

    // Constantes "expand 32-byte k"
    state[0] = 0x61707865;
    state[1] = 0x3320646e;
    state[2] = 0x79622d32;
    state[3] = 0x6b206574;

    // Clé 256 bits
    for (int i = 0; i < 8; i++) {
      state[4 + i] =
          (key[i * 4 + 0] << 0) |
          (key[i * 4 + 1] << 8) |
          (key[i * 4 + 2] << 16) |
          (key[i * 4 + 3] << 24);
    }

    // Compteur de bloc
    state[12] = counter & 0xFFFFFFFF;

    // Nonce 96 bits
    for (int i = 0; i < 3; i++) {
      state[13 + i] =
          (nonce[i * 4 + 0] << 0) |
          (nonce[i * 4 + 1] << 8) |
          (nonce[i * 4 + 2] << 16) |
          (nonce[i * 4 + 3] << 24);
    }

    for (int i = 0; i < 16; i++) {
      working[i] = state[i];
    }

    // 20 rounds (10 double-rounds)
    for (int i = 0; i < 10; i++) {
      // Colonnes
      _qr(working, 0, 4, 8, 12);
      _qr(working, 1, 5, 9, 13);
      _qr(working, 2, 6, 10, 14);
      _qr(working, 3, 7, 11, 15);

      // Diagonales
      _qr(working, 0, 5, 10, 15);
      _qr(working, 1, 6, 11, 12);
      _qr(working, 2, 7, 8, 13);
      _qr(working, 3, 4, 9, 14);
    }

    for (int i = 0; i < 16; i++) {
      working[i] = (working[i] + state[i]) & 0xFFFFFFFF;
    }

    final out = Uint8List(64);
    for (int i = 0; i < 16; i++) {
      final v = working[i];
      out[i * 4 + 0] = v & 0xFF;
      out[i * 4 + 1] = (v >> 8) & 0xFF;
      out[i * 4 + 2] = (v >> 16) & 0xFF;
      out[i * 4 + 3] = (v >> 24) & 0xFF;
    }

    return out;
  }

  /// Chiffre/déchiffre des données avec ChaCha20 (XOR avec le keystream)
  Uint8List _chacha20Encrypt(
    Uint8List key,
    Uint8List nonce,
    int counter,
    Uint8List data,
  ) {
    final output = Uint8List(data.length);
    int i = 0;

    while (i < data.length) {
      final keystream = _chacha20Block(key, nonce, counter);
      counter++;

      final blockLen = (data.length - i) < 64 ? (data.length - i) : 64;
      for (int j = 0; j < blockLen; j++) {
        output[i + j] = data[i + j] ^ keystream[j];
      }

      i += blockLen;
    }

    return output;
  }

  /// Active les notifications BLE sur une caractéristique
  Future<void> _enableNotifications(
    BluetoothCharacteristic characteristic,
  ) async {
    try {
      _addLog('🔔 Activation des notifications...');

      // Vérifier si la caractéristique supporte les notifications
      if (!characteristic.properties.notify) {
        throw Exception('La caractéristique ne supporte pas les notifications');
      }

      // Activer les notifications
      _addLog(
        'Activation des notifications pour la caractéristique: ${characteristic.uuid}',
      );
      await characteristic.setNotifyValue(true);

      // Vérifier si les notifications sont activées
      final isNotifying = await characteristic.isNotifying;
      _addLog('Notifications activées: $isNotifying');

      if (!isNotifying) {
        throw Exception('Échec de l\'activation des notifications');
      }

      // Écouter les notifications
      _notificationSubscription = characteristic.onValueReceived.listen(
        (value) {
          _addLog('📩 Données reçues (${value.length} octets)');
          _handleNotification(value);
        },
        onError: (error) {
          _addLog('❌ Erreur notification: $error');
        },
        cancelOnError: false,
      );

      _addLog('✅ Notifications activées avec succès');
    } catch (e) {
      _addLog('❌ Erreur activation notifications: $e');
      rethrow;
    }
  }

  /// Gère la réception d'une notification BLE
  void _handleNotification(List<int> value) {
    try {
      final bytes = Uint8List.fromList(value);
      _addLog('📩 Données reçues: ${bytes.length} bytes');

      // STM32 envoie 40 bytes : 12 (nonce) + 28 (données chiffrées)
      if (bytes.length == 40) {
        final nonce = bytes.sublist(0, 12);
        final encryptedData = bytes.sublist(12); // 28 octets

        try {
          final key = Uint8List.fromList(_chacha20Key);
          final decrypted = _chacha20Encrypt(
            key,
            Uint8List.fromList(nonce),
            0,
            Uint8List.fromList(encryptedData),
          );

          _addLog('🔓 Données déchiffrées: ${decrypted.length} bytes');

          if (decrypted.length == 28) {
            _processIMUData(decrypted);
          } else {
            _addLog('⚠️ Taille des données déchiffrées incorrecte');
          }
        } catch (e) {
          _addLog('❌ Erreur lors du déchiffrement ChaCha20: $e');
        }
      } else {
        _addLog('⚠️ Taille de données non supportée: ${bytes.length} bytes');
      }
    } catch (e) {
      _addLog(' Erreur traitement notification: $e');
    }
  }

  /// Traite les données IMU déchiffrées
  void _processIMUData(List<int> data) {
    try {
      final buffer = Uint8List.fromList(data).buffer.asByteData();

      // Créez un nouvel objet ImuDataModel avec les données déchiffrées
      final imuData = ImuDataModel(
        temperature: buffer.getFloat32(0, Endian.little),
        accelX: buffer.getFloat32(4, Endian.little),
        accelY: buffer.getFloat32(8, Endian.little),
        accelZ: buffer.getFloat32(12, Endian.little),
        gyroX: buffer.getFloat32(16, Endian.little),
        gyroY: buffer.getFloat32(20, Endian.little),
        gyroZ: buffer.getFloat32(24, Endian.little),
      );

      // Mettre à jour les données
      _latestIMUData = imuData;
      _imuDataController.add(imuData);

      _addLog(' Données IMU mises à jour');
    } catch (e) {
      _addLog(' Erreur traitement données IMU: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Méthodes privées - PARSING DES DONNÉES
  // ═══════════════════════════════════════════════════════════════════════════

  // ═══════════════════════════════════════════════════════════════════════════
  // Méthodes privées - HELPERS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Ajoute un message au log de débogage
  void _addLog(String message) {
    if (kDebugMode) {
      print('BLE Service: $message');
    }
    _debugLogController.add(message);
  }

  /// Convertit un état de connexion en chaîne lisible
  String _connectionStateToString(BluetoothConnectionState state) {
    switch (state) {
      case BluetoothConnectionState.connected:
        return 'Connecté';
      case BluetoothConnectionState.disconnected:
        return 'Déconnecté';
      case BluetoothConnectionState.connecting:
        return 'Connexion en cours...';
      case BluetoothConnectionState.disconnecting:
        return 'Déconnexion en cours...';
      default:
        return 'État inconnu';
    }
  }

  /// Gère la déconnexion du périphérique
  void _handleDisconnection() {
    _connectedDevice = null;
    notifyListeners();
  }
}
