class AppModel {
  final String name;
  final String category; // 'Public' or 'Private'
  final String githubUrl;
  final String releasesUrl;
  final List<ApkVersion> apks;
  final List<PromptEntry> prompts;

  AppModel({
    required this.name,
    required this.category,
    this.githubUrl = '',
    this.releasesUrl = '',
    this.apks = const [],
    this.prompts = const [],
  });

  factory AppModel.fromSheetRow(Map<String, dynamic> row, String name, String category) {
    return AppModel(
      name: name,
      category: category,
      githubUrl: row['GitHub URL'] ?? '',
      releasesUrl: row['GitHub URL'] != null && row['GitHub URL'].toString().isNotEmpty
          ? '${row['GitHub URL']}/releases'
          : '',
    );
  }
}

class ApkVersion {
  final String version;
  final String status;
  final String testApk;
  final String testApkLink;
  final String prodApk;
  final String prodApkLink;
  final String date;

  ApkVersion({
    required this.version,
    required this.status,
    this.testApk = '',
    this.testApkLink = '',
    this.prodApk = '',
    this.prodApkLink = '',
    this.date = '',
  });

  factory ApkVersion.fromRow(Map<String, dynamic> row) {
    return ApkVersion(
      version: row['Version']?.toString() ?? '',
      status: row['Status']?.toString() ?? '',
      testApk: row['Test APK']?.toString() ?? '',
      testApkLink: row['Test APK Drive Link']?.toString() ?? row['Test APK Link']?.toString() ?? '',
      prodApk: row['Prod APK']?.toString() ?? '',
      prodApkLink: row['Prod APK Drive Link']?.toString() ?? row['Prod APK Link']?.toString() ?? '',
      date: row['Date']?.toString() ?? '',
    );
  }
}

class PromptEntry {
  final String date;
  final String version;
  final String text;

  PromptEntry({
    required this.date,
    required this.version,
    required this.text,
  });

  factory PromptEntry.fromRow(Map<String, dynamic> row) {
    return PromptEntry(
      date: row['Date']?.toString() ?? '',
      version: row['Version']?.toString() ?? '',
      text: row['Prompt']?.toString() ?? '',
    );
  }
}
