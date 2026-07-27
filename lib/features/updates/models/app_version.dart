class AppVersionInfo {
  const AppVersionInfo({
    required this.version,
    required this.versionCode,
    required this.releaseNotes,
    required this.isForced,
    required this.downloadUrl,
  });

  final String version;
  final int versionCode;
  final String releaseNotes;
  final bool isForced;
  final String downloadUrl;
}
