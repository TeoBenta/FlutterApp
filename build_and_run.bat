@echo off
echo ================================================
echo  Nettoyage et compilation de l'application BLE
echo ================================================
echo.

REM Nettoyer le projet Flutter
echo [1/4] Nettoyage Flutter...
call flutter clean
if %errorlevel% neq 0 (
    echo ERREUR: flutter clean a echoue
    pause
    exit /b 1
)
echo OK - Flutter nettoye
echo.

REM Nettoyer le cache Gradle
echo [2/4] Nettoyage Gradle...
cd android
if exist ".gradle" (
    rmdir /s /q .gradle
    echo OK - Cache Gradle supprime
) else (
    echo OK - Pas de cache Gradle
)
cd ..
echo.

REM Installer les dependances
echo [3/4] Installation des dependances...
call flutter pub get
if %errorlevel% neq 0 (
    echo ERREUR: flutter pub get a echoue
    pause
    exit /b 1
)
echo OK - Dependances installees
echo.

REM Compiler et lancer
echo [4/4] Compilation et lancement...
call flutter run
if %errorlevel% neq 0 (
    echo ERREUR: flutter run a echoue
    pause
    exit /b 1
)

pause

