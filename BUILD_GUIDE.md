# 📦 Guide de Build et Installation - UAC PartnerHub v2 Windows

## 🎯 Objectif
Créer un installeur Windows (.exe) pour distribuer l'application UAC PartnerHub v2 à des clients.

---

## 🛠️ Prérequis

### 1. **Flutter SDK**
- Flutter 3.9.2+ installé
- Channel stable recommandé

### 2. **Inno Setup** (pour créer l'installeur)
- Télécharger : https://jrsoftware.org/isdl.php
- Installer la version Unicode (recommandé)

### 3. **Visual Studio Build Tools** (si pas déjà installé)
- Nécessaire pour compiler l'app Windows
- Télécharger : https://visualstudio.microsoft.com/downloads/

---

## 📝 Étapes de Build

### **Étape 1 : Vérifier la configuration de l'API**

Édite `lib/core/constants/api_constants.dart` pour pointer vers le VPS production :

```dart
class ApiConstants {
  // URL de base de l'API (VPS PRODUCTION)
  static const String baseUrl = 'https://partnership.uac.bj/api/v1';
  
  // Ou utiliser l'IP du VPS si pas de domaine
  // static const String baseUrl = 'http://72.62.179.222:7999/api/v1';
  
  // ...
}
```

### **Étape 2 : Build l'application en mode Release**

```bash
cd uac-app-v2
flutter clean
flutter pub get
flutter build windows --release
```

✅ **Résultat** : L'app compilée sera dans `build/windows/x64/runner/Release/`

### **Étape 3 : Vérifier le build**

Le dossier `build/windows/x64/runner/Release/` doit contenir :
- `uac_app.exe` (l'exécutable principal)
- `flutter_windows.dll`
- Dossier `data/` (assets, fonts, etc.)
- Autres DLLs nécessaires

### **Étape 4 : Créer l'installeur avec Inno Setup**

1. Ouvre **Inno Setup Compiler**
2. File → Open → Sélectionne `installer/uac_partnerhub_setup.iss`
3. Build → Compile (ou appuie sur F9)

✅ **Résultat** : Un fichier `UAC_PartnerHub_Setup_v2.0.0.exe` sera créé dans `installer/output/`

---

## 📤 Distribution

### **Fichier à distribuer au client**
```
installer/output/UAC_PartnerHub_Setup_v2.0.0.exe
```

### **Taille approximative**
- Installeur : ~80-120 MB (compressé)
- Installation finale : ~200-300 MB

---

## 💻 Installation chez le client

### **Prérequis client**
- Windows 10/11 (64-bit)
- Pas besoin de Flutter SDK ni Visual Studio
- Connexion internet (pour accéder à l'API backend)

### **Procédure d'installation**

1. **Télécharger** `UAC_PartnerHub_Setup_v2.0.0.exe`
2. **Double-cliquer** sur le fichier
3. **Suivre l'assistant** d'installation :
   - Accepter la licence
   - Choisir le dossier d'installation (par défaut : `C:\Program Files\UAC PartnerHub`)
   - Créer un raccourci sur le bureau (coché par défaut)
4. **Lancer** l'application via le raccourci

---

## ⚙️ Configuration Post-Installation

### **1. Vérifier l'URL de l'API**

Si l'app ne se connecte pas au backend :
1. Ouvrir le fichier de config (si implémenté)
2. Ou recompiler avec la bonne URL

### **2. Tester la connexion**

Se connecter avec :
- Email : `superadmin@uac.bj`
- Mot de passe : (le mot de passe configuré sur le VPS)

---

## 🔄 Mises à jour

### **Pour déployer une nouvelle version** :

1. Incrémenter le numéro de version dans `pubspec.yaml`
2. Rebuild l'app : `flutter build windows --release`
3. Recompiler l'installeur avec Inno Setup
4. Distribuer le nouvel installeur

### **Versioning recommandé** :
- `2.0.1` → Correctifs mineurs
- `2.1.0` → Nouvelles fonctionnalités
- `3.0.0` → Changements majeurs

---

## 🐛 Troubleshooting

### **Erreur : "flutter_windows.dll manquant"**
→ Le dossier `Release/` n'est pas complet. Rebuild avec `flutter build windows --release`

### **Erreur de connexion API**
→ Vérifier l'URL dans `api_constants.dart` et rebuild

### **L'app ne démarre pas**
→ Vérifier que le client a Windows 10+ 64-bit

### **Build échoue**
→ Lancer `flutter doctor` et résoudre les problèmes signalés

---

## 📋 Checklist avant distribution

- [ ] URL API correcte dans `api_constants.dart`
- [ ] Version incrémentée dans `pubspec.yaml`
- [ ] `flutter clean` exécuté
- [ ] `flutter build windows --release` réussi
- [ ] Installeur compilé avec Inno Setup
- [ ] Installeur testé sur une machine propre
- [ ] Documentation utilisateur fournie (optionnel)

---

## 🚀 Commandes Rapides

```bash
# Build complet + installeur (PowerShell)
cd uac-app-v2
flutter clean
flutter pub get
flutter build windows --release
& "C:\Program Files (x86)\Inno Setup 6\ISCC.exe" installer\uac_partnerhub_setup.iss
```

✅ **Résultat final** : `installer/output/UAC_PartnerHub_Setup_v2.0.0.exe`

---

## 📞 Support

Pour toute question ou problème, contacter l'équipe de développement.

**Version du guide** : 1.0  
**Dernière mise à jour** : Janvier 2026
