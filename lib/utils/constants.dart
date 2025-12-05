import 'package:flutter/material.dart';

/// Constantes de l'application
/// 
/// Ce fichier centralise toutes les constantes utilisées dans l'application :
/// - UUIDs BLE pour la communication avec le STM32
/// - Durées et timeouts
/// - Constantes de données

class AppConstants {
  // ═══════════════════════════════════════════════════════════════════════════
  // UUIDs BLE - Identifiants uniques pour la communication avec le STM32
  // ═══════════════════════════════════════════════════════════════════════════
  
  /// UUID de la caractéristique contenant TOUTES les données (Temp + IMU)
  /// Format : 28 bytes = Température (4) + Accéléromètre (12) + Gyroscope (12)
  static const String charAllDataUuid = '0000abcd-8e22-4541-9d4c-21edae82ed19';
  
  /// UUID standard du descripteur CCCD (Client Characteristic Configuration Descriptor)
  /// Utilisé pour activer/désactiver les notifications BLE
  static const String cccdUuid = '00002902-0000-1000-8000-00805f9b34fb';

  // ═══════════════════════════════════════════════════════════════════════════
  // Durées et Timeouts
  // ═══════════════════════════════════════════════════════════════════════════
  
  /// Durée du scan BLE (en secondes)
  static const int scanDuration = 12;
  
  /// Timeout pour la connexion BLE (en secondes)
  static const int connectionTimeout = 15;
  
  /// Délai d'animation des transitions (en millisecondes)
  static const int animationDuration = 300;

  // ═══════════════════════════════════════════════════════════════════════════
  // Tailles de données BLE
  // ═══════════════════════════════════════════════════════════════════════════
  
  /// Taille attendue pour le format Temp + Accéléromètre (en bytes)
  /// 4 (temp) + 12 (accel X,Y,Z) = 16 bytes
  static const int dataSize20Bytes = 20;
  
  /// Taille attendue pour le format complet Temp + Accéléromètre + Gyroscope (en bytes)
  /// 4 (temp) + 12 (accel X,Y,Z) + 12 (gyro X,Y,Z) = 28 bytes
  static const int dataSize28Bytes = 28;

  // ═══════════════════════════════════════════════════════════════════════════
  // Messages d'erreur
  // ═══════════════════════════════════════════════════════════════════════════
  
  static const String errorBluetoothUnavailable = 
      'Bluetooth non disponible sur cet appareil';
  
  static const String errorBluetoothDisabled = 
      'Veuillez activer le Bluetooth';
  
  static const String errorLocationDisabled = 
      'Veuillez activer la localisation (requise pour le scan BLE)';
  
  static const String errorPermissionDenied = 
      'Permissions refusées. Veuillez les activer dans les paramètres';
  
  static const String errorConnectionFailed = 
      'Échec de la connexion au périphérique';
  
  static const String errorDataInvalid = 
      'Données reçues invalides ou corrompues';
}

/// Thème de l'application
/// 
/// Définit les couleurs et le style visuel de l'application
class AppTheme {
  // ═══════════════════════════════════════════════════════════════════════════
  // Couleurs principales
  // ═══════════════════════════════════════════════════════════════════════════
  
  /// Couleur primaire - Bleu moderne
  static const Color primary = Color(0xFF2196F3);
  
  /// Couleur secondaire - Bleu foncé
  static const Color secondary = Color(0xFF1976D2);
  
  /// Couleur d'accent - Orange vif
  static const Color accent = Color(0xFFFF9800);
  
  /// Couleur de succès - Vert
  static const Color success = Color(0xFF4CAF50);
  
  /// Couleur d'erreur - Rouge
  static const Color error = Color(0xFFF44336);
  
  /// Couleur d'avertissement - Orange foncé
  static const Color warning = Color(0xFFFF5722);
  
  /// Couleur d'information - Bleu clair
  static const Color info = Color(0xFF03A9F4);

  // ═══════════════════════════════════════════════════════════════════════════
  // Couleurs des cartes de données
  // ═══════════════════════════════════════════════════════════════════════════
  
  /// Couleur pour les données de température
  static const Color temperatureCard = Color(0xFFE3F2FD);
  
  /// Couleur pour les données de l'accéléromètre
  static const Color accelerometerCard = Color(0xFFF3E5F5);
  
  /// Couleur pour les données du gyroscope
  static const Color gyroscopeCard = Color(0xFFE8F5E9);

  // ═══════════════════════════════════════════════════════════════════════════
  // Thème Material
  // ═══════════════════════════════════════════════════════════════════════════
  
  /// Thème clair de l'application
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.light,
      ),
      
      // AppBar
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),
      
      // Cartes
      cardTheme: CardThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      
      // Boutons élevés
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      
      // Boutons texte
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
        ),
      ),
      
      // Bouton flottant
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),
    );
  }

  /// Thème sombre de l'application
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.dark,
      ),
      
      // AppBar
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
      ),
      
      // Cartes
      cardTheme: CardThemeData(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      
      // Boutons élevés
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      
      // Boutons texte
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
        ),
      ),
      
      // Bouton flottant
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),
    );
  }
}

