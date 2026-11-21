# 📦 Guide de Build, Installation et Déploiement - UAC PartnerHub v2

## 🎯 Objectif
Compiler l'application UAC PartnerHub v2 pour **Windows** (installeur .exe autonome) et **Android** (APK), et déployer automatiquement les releases sur le serveur VPS de production (`https://partnership.uac.bj/download/`).

---

## ⚠️ Important : Erreur VCRUNTIME140_1.dll sur Windows

### Pourquoi cette erreur survient-elle sur certains PC ?
L'exécutable Windows Flutter est compilé en C++ natif avec Visual Studio (MSVC). Il nécessite les bibliothèques d'exécution C++ (`vcruntime140.dll`, `vcruntime140_1.dll`, `msvcp140.dll`).
- **Sur les PC où ça marche** : Visual Studio, Office, un jeu ou un autre logiciel a déjà installé le runtime Microsoft.
- **Sur les PC neufs ou réinstallés** : Le runtime Microsoft Visual C++ n'est pas présent, d'où le pop-up `VCRUNTIME140_1.dll introuvable`.

### Comment la résoudre :
1. **Pour un client déjà bloqué immédiatement** :
   Faire installer le redistribuable officiel Microsoft (30 secondes) :
   👉 **Lien direct officiel :** https://aka.ms/vs/17/release/vc_redist.x64.exe

2. **Dans l'application (DÉJÀ RÉSOLU)** :
   L'installeur Inno Setup (`installer/uac_partnerhub_setup.iss`) embarque désormais directement les DLLs VC++ (`vcruntime140.dll`, `vcruntime140_1.dll`, `msvcp140.dll`) aux côtés de `uac_app.exe`. Ainsi, l'application fonctionne immédiatement sur **n'importe quel PC Windows**, même sans le redistribuable installé !

---

## 🛠️ Outils Requis

1. **Flutter SDK** : `3.9.2+`
2. **Inno Setup 6** : Installé dans `%LOCALAPPDATA%\Programs\Inno Setup 6\`
3. **Python 3** avec `paramiko` : pour le script de déploiement automatique sur le VPS

---

## 🚀 Procédure Complète de Build & Déploiement

### 1. Incrémenter la version
Dans `pubspec.yaml` :
```yaml
version: 2.0.1+6
```

### 2. Build Windows & Création de l'installeur
Depuis le dossier `uac-app-v2` :
```powershell
# 1. Compiler Flutter Windows en Release
flutter build windows --release

# 2. Copier les DLLs VC++ Runtime dans le dossier Release
Copy-Item "C:\Windows\System32\vcruntime140_1.dll" -Destination "build\windows\x64\runner\Release\" -Force
Copy-Item "C:\Windows\System32\vcruntime140.dll" -Destination "build\windows\x64\runner\Release\" -Force
Copy-Item "C:\Windows\System32\msvcp140.dll" -Destination "build\windows\x64\runner\Release\" -Force

# 3. Compiler l'installeur Inno Setup
& "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe" installer\uac_partnerhub_setup.iss
```
✅ Résultat : `installer/output/UAC-PartnerHub-Setup.exe`

### 3. Build Android (Optionnel)
```powershell
flutter build apk --release
```
✅ Résultat : `build/app/outputs/flutter-apk/app-release.apk`

### 4. Déploiement sur le Serveur VPS (Production)
Un script dédié s'occupe de transférer les fichiers et de mettre à jour le fichier `windows-version.json` sur le VPS :

```powershell
# Déployer uniquement Windows
python scripts/deploy_release.py --platform windows

# Déployer uniquement Android
python scripts/deploy_release.py --platform android

# Déployer les deux
python scripts/deploy_release.py --platform all
```

---

## 🌐 URLs de Téléchargement Public

Une fois déployés, les fichiers sont immédiatement accessibles :
- **Page de téléchargement** : `https://partnership.uac.bj/download/`
- **Installeur Windows** : `https://partnership.uac.bj/download/windows/`
- **APK Android** : `https://partnership.uac.bj/download/apk/`
- **API Vérification Version** : `https://partnership.uac.bj/download/version/`
