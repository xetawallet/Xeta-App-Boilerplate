import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_model.dart';

const String kSheetsApiBase = 'https://sheets.googleapis.com/v4/spreadsheets';
const String kSpreadsheetId = '1mPB1qmWIlH6q-9aq0Y9W-w57tJ1QT19ElAs4nzwhJ_Q';

class SheetsService {
  static Future<String?> _getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('sheets_api_key');
  }

  /// List all sheet tab names (= app names)
  static Future<List<String>> listAppNames() async {
    final apiKey = await _getApiKey();
    if (apiKey == null || apiKey.isEmpty) return [];

    final url = '$kSheetsApiBase/$kSpreadsheetId?key=$apiKey&fields=sheets.properties.title';
    final res = await http.get(Uri.parse(url));
    if (res.statusCode != 200) return [];

    final data = jsonDecode(res.body);
    final sheets = data['sheets'] as List;
    return sheets
        .map((s) => s['properties']['title'].toString())
        .where((t) => t != 'Sheet1')
        .toList();
  }

  /// Get all rows for an app sheet
  static Future<List<Map<String, dynamic>>> getAppRows(String appName) async {
    final apiKey = await _getApiKey();
    if (apiKey == null || apiKey.isEmpty) return [];

    final range = Uri.encodeComponent("$appName!A1:J200");
    final url = '$kSheetsApiBase/$kSpreadsheetId/values/$range?key=$apiKey';
    final res = await http.get(Uri.parse(url));
    if (res.statusCode != 200) return [];

    final data = jsonDecode(res.body);
    final values = data['values'] as List?;
    if (values == null || values.isEmpty) return [];

    final headers = (values[0] as List).map((h) => h.toString()).toList();
    return values.skip(1).map((row) {
      final map = <String, dynamic>{};
      for (var i = 0; i < headers.length; i++) {
        map[headers[i]] = i < row.length ? row[i] : '';
      }
      return map;
    }).toList();
  }

  /// Get APK versions for an app
  static Future<List<ApkVersion>> getApkVersions(String appName) async {
    final rows = await getAppRows(appName);
    return rows
        .where((r) => r['Status']?.toString() != 'Prompt Added' &&
                      r['Status']?.toString() != 'Prompt Imported' &&
                      (r['Version']?.toString().isNotEmpty ?? false))
        .map((r) => ApkVersion.fromRow(r))
        .toList();
  }

  /// Get prompts for an app
  static Future<List<PromptEntry>> getPrompts(String appName) async {
    final rows = await getAppRows(appName);
    return rows
        .where((r) => r['Prompt']?.toString().isNotEmpty ?? false)
        .map((r) => PromptEntry.fromRow(r))
        .toList();
  }

  /// Append a prompt row via API (requires OAuth — uses API key for read, needs service account for write)
  /// For now, writes are done via the desktop app. This is read-only.
  static Future<bool> appendPrompt(String appName, String prompt, String version) async {
    // Write requires OAuth token, not just API key.
    // Store locally and sync via desktop app.
    final prefs = await SharedPreferences.getInstance();
    final key = 'pending_prompts';
    final existing = prefs.getStringList(key) ?? [];
    existing.add(jsonEncode({
      'app': appName,
      'prompt': prompt,
      'version': version,
      'date': DateTime.now().toIso8601String().split('T')[0],
    }));
    await prefs.setStringList(key, existing);
    return true;
  }

  static Future<List<Map<String, dynamic>>> getPendingPrompts() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('pending_prompts') ?? [];
    return list.map((s) => jsonDecode(s) as Map<String, dynamic>).toList();
  }
}
