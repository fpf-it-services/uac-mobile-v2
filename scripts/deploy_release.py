"""
Script de publication automatique des releases (Windows Setup / Android APK) sur le VPS de production.
Usage:
    python scripts/deploy_release.py --platform windows
    python scripts/deploy_release.py --platform android
    python scripts/deploy_release.py --platform all
"""

import argparse
import json
import os
import re
import sys
import paramiko

VPS_HOST = "196.192.16.41"
VPS_USER = "partner"
VPS_PASS = "UacPartner@2025"
REMOTE_DOWNLOADS = "/var/www/partnership/media/downloads"

APP_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def get_version_info():
    pubspec_path = os.path.join(APP_DIR, "pubspec.yaml")
    with open(pubspec_path, "r", encoding="utf-8") as f:
        content = f.read()
    match = re.search(r"version:\s*([0-9\.]+)\+([0-9]+)", content)
    if not match:
        raise ValueError("Impossible d'extraire la version de pubspec.yaml")
    return match.group(1), int(match.group(2))


def deploy_windows(ssh, sftp, version, version_code):
    local_installer = os.path.join(APP_DIR, "installer", "output", "UAC-PartnerHub-Setup.exe")
    if not os.path.exists(local_installer):
        print(f"[-] Fichier introuvable: {local_installer}")
        print("    Veuillez compiler l'installeur Inno Setup d'abord.")
        return False

    print(f"\n[+] Upload de l'installeur Windows ({os.path.getsize(local_installer):,} bytes)...")
    remote_main = f"{REMOTE_DOWNLOADS}/UAC-PartnerHub-Setup.exe"
    remote_sub = f"{REMOTE_DOWNLOADS}/windows/UAC-PartnerHub-Setup.exe"

    sftp.put(local_installer, remote_main)
    print(f"    -> {remote_main}")
    sftp.put(local_installer, remote_sub)
    print(f"    -> {remote_sub}")

    # Mise a jour de windows-version.json
    version_file = f"{REMOTE_DOWNLOADS}/windows-version.json"
    version_data = {"version": version, "version_code": version_code}
    with sftp.open(version_file, "w") as f:
        json.dump(version_data, f)
    print(f"    -> {version_file}: {version_data}")

    ssh.exec_command(f"chmod 664 {remote_main} {remote_sub} {version_file}")
    print("[+] Windows release deployee avec succes !")
    return True


def deploy_android(ssh, sftp, version, version_code):
    local_apk = os.path.join(APP_DIR, "build", "app", "outputs", "flutter-apk", "app-release.apk")
    if not os.path.exists(local_apk):
        print(f"[-] Fichier introuvable: {local_apk}")
        print("    Veuillez lancer 'flutter build apk --release' d'abord.")
        return False

    print(f"\n[+] Upload de l'APK Android ({os.path.getsize(local_apk):,} bytes)...")
    remote_main = f"{REMOTE_DOWNLOADS}/uac-partnerhub.apk"
    remote_sub = f"{REMOTE_DOWNLOADS}/android/uac_partnerhub.apk"

    sftp.put(local_apk, remote_main)
    print(f"    -> {remote_main}")
    sftp.put(local_apk, remote_sub)
    print(f"    -> {remote_sub}")

    ssh.exec_command(f"chmod 664 {remote_main} {remote_sub}")
    print("[+] Android release deployee avec succes !")
    return True


def main():
    parser = argparse.ArgumentParser(description="Deploiement des releases UAC PartnerHub sur le VPS")
    parser.add_argument("--platform", choices=["windows", "android", "all"], default="windows")
    args = parser.parse_args()

    version, version_code = get_version_info()
    print(f"=== Deploiement Release UAC PartnerHub v{version}+{version_code} ===")

    print(f"Connexion au VPS {VPS_USER}@{VPS_HOST}...")
    ssh = paramiko.SSHClient()
    ssh.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    ssh.connect(VPS_HOST, username=VPS_USER, password=VPS_PASS)
    sftp = ssh.open_sftp()

    try:
        if args.platform in ("windows", "all"):
            deploy_windows(ssh, sftp, version, version_code)
        if args.platform in ("android", "all"):
            deploy_android(ssh, sftp, version, version_code)
    finally:
        sftp.close()
        ssh.close()

    print("\n=== Termine ! ===")


if __name__ == "__main__":
    main()
