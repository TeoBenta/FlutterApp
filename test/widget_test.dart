// Test de base de l'application BLE Monitor
//
// Ce test vérifie que l'application se lance correctement
// et affiche les éléments principaux de l'écran d'accueil

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:projet_be/main.dart';

void main() {
  testWidgets('App launches and shows home screen', (WidgetTester tester) async {
    // Lance l'application
    await tester.pumpWidget(const BleMonitorApp());
    await tester.pumpAndSettle();

    // Vérifie que le titre de l'app est présent
    expect(find.text('STM32 BLE Monitor'), findsOneWidget);

    // Vérifie que le bouton de scan est présent
    expect(find.text('Scanner les périphériques'), findsOneWidget);
    
    // Vérifie que l'icône Bluetooth est présente
    expect(find.byIcon(Icons.bluetooth), findsWidgets);
  });
}
