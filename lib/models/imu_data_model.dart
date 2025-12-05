/// Modèle représentant les données IMU (Inertial Measurement Unit) reçues du STM32
/// 
/// Ce modèle contient toutes les données du capteur ISM330DHCX :
/// - Température (en °C)
/// - Gyroscope 3 axes (en dps - degrés par seconde) [CALIBRÉ + FILTRÉ]
/// - Accéléromètre 3 axes (en g - gravité terrestre)
/// 
/// 📦 Format des données reçues (28 bytes, Little-Endian IEEE 754) :
/// - Bytes 0-3   : Température (float)
/// - Bytes 4-7   : Gyro X (float) - Calibré automatiquement au démarrage
/// - Bytes 8-11  : Gyro Y (float) - Filtrage moyenne mobile (5 échantillons)
/// - Bytes 12-15 : Gyro Z (float) - Valeurs proches de 0 quand immobile
/// - Bytes 16-19 : Accel X (float)
/// - Bytes 20-23 : Accel Y (float)
/// - Bytes 24-27 : Accel Z (float)
/// 
/// ⚙️ Améliorations du Gyroscope (03 Nov 2025) :
/// - ✅ Calibration automatique au démarrage (100 échantillons)
/// - ✅ Soustraction de l'offset pour chaque axe
/// - ✅ Filtre passe-bas (moyenne mobile sur 5 valeurs)
/// - ✅ Vérification du registre STATUS avant lecture
/// 
/// 📊 Valeurs attendues :
/// - Gyro immobile : ±0.2 dps (après calibration et filtrage)
/// - Gyro en rotation lente : ~15 dps
/// - Gyro en rotation rapide : ~100-300 dps
/// - Accel au repos (à plat) : X≈0, Y≈0, Z≈1g
class ImuDataModel {
  /// Température mesurée par le capteur ISM330DHCX (en degrés Celsius)
  final double temperature;
  
  /// Accélération sur l'axe X (en g)
  /// 1g = 9.81 m/s² (gravité terrestre)
  /// Au repos à plat : devrait être proche de 0g
  final double accelX;
  
  /// Accélération sur l'axe Y (en g)
  /// Au repos à plat : devrait être proche de 0g
  final double accelY;
  
  /// Accélération sur l'axe Z (en g)
  /// Au repos à plat : devrait être proche de 1g (gravité vers le bas)
  final double accelZ;
  
  /// Vitesse de rotation sur l'axe X (en degrés par seconde)
  /// Calibré automatiquement + filtré (moyenne mobile)
  /// Valeur typique au repos : ±0.2 dps
  final double gyroX;
  
  /// Vitesse de rotation sur l'axe Y (en degrés par seconde)
  /// Calibré automatiquement + filtré (moyenne mobile)
  /// Valeur typique au repos : ±0.2 dps
  final double gyroY;
  
  /// Vitesse de rotation sur l'axe Z (en degrés par seconde)
  /// Calibré automatiquement + filtré (moyenne mobile)
  /// Valeur typique au repos : ±0.2 dps
  final double gyroZ;
  
  /// Horodatage de la réception des données
  final DateTime timestamp;

  /// Constructeur du modèle ImuData
  ImuDataModel({
    required this.temperature,
    required this.accelX,
    required this.accelY,
    required this.accelZ,
    required this.gyroX,
    required this.gyroY,
    required this.gyroZ,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  /// Vérifie si toutes les valeurs sont valides (pas NaN ou Infinity)
  bool get isValid {
    final values = [
      temperature,
      accelX,
      accelY,
      accelZ,
      gyroX,
      gyroY,
      gyroZ,
    ];
    return values.every((v) => v.isFinite);
  }

  /// Retourne l'accélération totale (magnitude du vecteur)
  /// √(x² + y² + z²)
  double get totalAcceleration {
    return (accelX * accelX + accelY * accelY + accelZ * accelZ).abs();
  }

  /// Retourne la vitesse de rotation totale (magnitude du vecteur)
  /// √(x² + y² + z²)
  double get totalRotation {
    return (gyroX * gyroX + gyroY * gyroY + gyroZ * gyroZ).abs();
  }

  /// Détecte si le périphérique est en mouvement
  /// Basé sur un seuil de rotation de 5 dps
  /// 
  /// Avec la nouvelle calibration, les valeurs au repos sont ±0.2 dps
  /// Un seuil de 5 dps permet de détecter les mouvements réels
  /// tout en évitant les faux positifs dus au bruit résiduel
  bool get isMoving {
    const threshold = 5.0; // degrés par seconde (ajusté pour gyro calibré)
    return gyroX.abs() > threshold ||
           gyroY.abs() > threshold ||
           gyroZ.abs() > threshold;
  }

  @override
  String toString() {
    return 'ImuData(\n'
        '  Temp: ${temperature.toStringAsFixed(2)}°C\n'
        '  Accel: X=${accelX.toStringAsFixed(3)}g, Y=${accelY.toStringAsFixed(3)}g, Z=${accelZ.toStringAsFixed(3)}g\n'
        '  Gyro: X=${gyroX.toStringAsFixed(3)}dps, Y=${gyroY.toStringAsFixed(3)}dps, Z=${gyroZ.toStringAsFixed(3)}dps\n'
        ')';
  }
}

