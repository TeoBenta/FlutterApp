# 🔧 Instructions pour corriger le problème NDK

## ✅ Solution en 3 étapes

### Étape 1 : Exécuter le script de correction ⭐

**Clic droit** sur `fix_ndk.ps1` → **Exécuter avec PowerShell**

OU

Ouvrez PowerShell **en tant qu'administrateur** et exécutez :

```powershell
cd D:\Cours\ISEN5\ProjetBE2\AppAndroid\Projet_BE
.\fix_ndk.ps1
```

Ce script va :
- ✅ Supprimer le dossier NDK corrompu
- ✅ Nettoyer le cache Gradle

---

### Étape 2 : Nettoyer le projet Flutter

```bash
flutter clean
flutter pub get
```

---

### Étape 3 : Lancer l'application

```bash
flutter run
```

---

## 🔍 Si le problème persiste

### Solution manuelle : Supprimer le NDK manuellement

1. **Fermez** Android Studio et VS Code
2. Ouvrez l'**Explorateur de fichiers**
3. Naviguez vers :
   ```
   C:\Users\leovi\AppData\Local\Android\sdk\ndk
   ```
4. **Supprimez** le dossier `27.0.12077973`
5. Si vous ne pouvez pas le supprimer :
   - Clic droit → **Propriétés** → **Sécurité**
   - Modifiez les permissions pour vous donner un contrôle total
   - Supprimez ensuite

### Alternative : Désinstaller le NDK via Android Studio

1. Ouvrez **Android Studio**
2. **Tools** → **SDK Manager**
3. Onglet **SDK Tools**
4. **Décochez** "NDK (Side by side)"
5. Cliquez **Apply** pour désinstaller
6. Fermez Android Studio
7. Relancez `flutter run`

---

## 📝 Modifications apportées

### Fichiers modifiés :

1. **`android/gradle.properties`**
   ```properties
   android.builder.sdkDownload=false
   android.ndkVersion=
   ```

2. **`android/app/build.gradle.kts`**
   ```kotlin
   ndkVersion = null
   ndkPath = null
   ```

3. **`android/build.gradle.kts`**
   - Suppression de `evaluationDependsOn(":app")`

---

## ✅ Vérification

Après avoir exécuté le script, vérifiez que :

```powershell
# Vérifier que le dossier NDK n'existe plus
Test-Path "C:\Users\leovi\AppData\Local\Android\sdk\ndk\27.0.12077973"
```

**Résultat attendu :** `False` (le dossier n'existe plus)

---

## 🚀 Commandes complètes

```bash
# 1. Exécuter le script (PowerShell admin)
.\fix_ndk.ps1

# 2. Nettoyer
flutter clean

# 3. Installer les dépendances
flutter pub get

# 4. Lancer
flutter run
```

---

## ⚠️ Note importante

**Le NDK n'est PAS nécessaire** pour cette application BLE car :
- ✅ Aucun code natif C/C++ n'est utilisé
- ✅ Toute la logique est en Dart/Flutter
- ✅ Les plugins BLE sont déjà compilés

---

**Suivez ces instructions étape par étape et le problème sera résolu ! 🎯**

