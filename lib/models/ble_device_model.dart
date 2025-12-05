/// Modèle représentant un périphérique BLE découvert lors du scan
/// 
/// Ce modèle encapsule les informations d'un périphérique Bluetooth détecté :
/// - Nom du périphérique (peut être null si non disponible)
/// - Adresse MAC unique du périphérique
/// - Intensité du signal (RSSI) en dBm
class BleDeviceModel {
  /// Nom du périphérique (ex: "STM32_BLE", "Device_123")
  /// Peut être null si le périphérique n'a pas de nom
  final String? name;
  
  /// Adresse MAC unique du périphérique (ex: "12:34:56:78:9A:BC")
  /// Cette adresse est utilisée pour identifier et se connecter au périphérique
  final String address;
  
  /// Indicateur d'intensité du signal reçu (Received Signal Strength Indicator)
  /// Valeur en dBm, généralement entre -100 (très faible) et -30 (très fort)
  final int rssi;

  /// Constructeur du modèle BleDevice
  BleDeviceModel({
    this.name,
    required this.address,
    required this.rssi,
  });

  /// Retourne le nom d'affichage du périphérique
  /// Si le nom est null ou vide, retourne "Périphérique inconnu"
  String get displayName => name?.isNotEmpty == true ? name! : "Périphérique inconnu";

  /// Retourne un indicateur visuel de la qualité du signal
  /// 📶 Excellent : > -60 dBm
  /// 📶 Bon : > -70 dBm
  /// 📶 Moyen : > -80 dBm
  /// 📶 Faible : <= -80 dBm
  String get signalIcon {
    if (rssi > -60) return '📶 Excellent';
    if (rssi > -70) return '📶 Bon';
    if (rssi > -80) return '📶 Moyen';
    return '📶 Faible';
  }

  @override
  String toString() => 'BleDevice($displayName, $address, RSSI: $rssi dBm)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BleDeviceModel &&
          runtimeType == other.runtimeType &&
          address == other.address;

  @override
  int get hashCode => address.hashCode;
}

