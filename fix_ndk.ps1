# Script PowerShell pour supprimer le NDK corrompu
# Exécutez ce script en tant qu'administrateur

Write-Host "================================================" -ForegroundColor Cyan
Write-Host "  Suppression du NDK corrompu Android" -ForegroundColor Cyan
Write-Host "================================================" -ForegroundColor Cyan
Write-Host ""

$ndkPath = "C:\Users\leovi\AppData\Local\Android\sdk\ndk\27.0.12077973"

# Vérifier si le dossier existe
if (Test-Path $ndkPath) {
    Write-Host "[1/2] Suppression du dossier NDK corrompu..." -ForegroundColor Yellow
    Write-Host "      Chemin: $ndkPath" -ForegroundColor Gray
    
    try {
        # Tenter de supprimer le dossier
        Remove-Item -Path $ndkPath -Recurse -Force -ErrorAction Stop
        Write-Host "      ✅ Dossier supprimé avec succès!" -ForegroundColor Green
    } catch {
        Write-Host "      ⚠️  Erreur lors de la suppression: $_" -ForegroundColor Red
        Write-Host ""
        Write-Host "      Solution: Exécutez PowerShell en tant qu'administrateur" -ForegroundColor Yellow
        Write-Host "                et relancez ce script." -ForegroundColor Yellow
        Write-Host ""
        pause
        exit 1
    }
} else {
    Write-Host "[1/2] ✅ Dossier NDK déjà supprimé ou n'existe pas" -ForegroundColor Green
}

Write-Host ""
Write-Host "[2/2] Nettoyage du cache Gradle..." -ForegroundColor Yellow

# Nettoyer le cache Gradle
$gradleCache = "$env:USERPROFILE\.gradle\caches"
if (Test-Path $gradleCache) {
    Write-Host "      Suppression du cache Gradle..." -ForegroundColor Gray
    Remove-Item -Path "$gradleCache\*" -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host "      ✅ Cache Gradle nettoyé" -ForegroundColor Green
} else {
    Write-Host "      ✅ Pas de cache Gradle à nettoyer" -ForegroundColor Green
}

Write-Host ""
Write-Host "================================================" -ForegroundColor Cyan
Write-Host "  ✅ Correction terminée!" -ForegroundColor Green
Write-Host "================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Prochaines étapes:" -ForegroundColor Yellow
Write-Host "  1. Lancez: flutter clean" -ForegroundColor White
Write-Host "  2. Lancez: flutter pub get" -ForegroundColor White
Write-Host "  3. Lancez: flutter run" -ForegroundColor White
Write-Host ""
pause

