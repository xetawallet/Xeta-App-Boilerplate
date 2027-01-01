import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_model.dart';

const String kSheetsApiBase = 'https://sheets.googleapis.com/v4/spreadsheets';
const String kSpreadsheetId = '1mPB1qmWIlH6q-9aq0Y9W-w57tJ1QT19ElAs4nzwhJ_Q';
const List<String> _scopes = ['https://www.googleapis.com/auth/spreadsheets'];

class SheetsService {
  static Future<http.Client> _authorizedClient() async {
    final raw = await rootBundle.loadString('assets/service_account.json');
    final credentials = ServiceAccountCredentials.fromJson(raw);
    return clientViaServiceAccount(credentials, _scopes);
  }

  static Future<List<Map<String, dynamic>>> getLocalApps() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList('local_apps') ?? [])
        .map((value) => jsonDecode(value) as Map<String, dynamic>)
        .toList();
  }

  static Future<List<String>> listAppNames() async {
    await _flushPending();
    final localApps = await getLocalApps();
    final names = <String>{};
    try {
      final client = await _authorizedClient();
      try {
        final url =
            '$kSheetsApiBase/$kSpreadsheetId?fields=sheets.properties.title';
        final response = await client.get(Uri.parse(url));
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          final sheets = data['sheets'] as List? ?? [];
          names.addAll(
            sheets
                .map((sheet) => sheet['properties']['title'].toString())
                .where((name) => name != 'Sheet1'),
          );
        }
      } finally {
        client.close();
      }
    } catch (_) {}
    names.addAll(localApps.map((app) => app['name'].toString()));
    return names.toList()..sort();
  }

  static Future<List<Map<String, dynamic>>> getAppRows(String appName) async {
    final rows = <Map<String, dynamic>>[];
    try {
      final client = await _authorizedClient();
      try {
        final range = Uri.encodeComponent('$appName!A1:I200');
        final url = '$kSheetsApiBase/$kSpreadsheetId/values/$range';
        final response = await client.get(Uri.parse(url));
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          final values = data['values'] as List? ?? [];
          if (values.isNotEmpty) {
            final headers = (values.first as List)
                .map((item) => item.toString())
                .toList();
            for (final row in values.skip(1)) {
              final mapped = <String, dynamic>{};
              for (var i = 0; i < headers.length; i++) {
                mapped[headers[i]] = i < (row as List).length ? row[i] : '';
              }
              rows.add(mapped);
            }
          }
        }
      } finally {
        client.close();
      }
    } catch (_) {}

    final localApps = await getLocalApps();
    for (final app in localApps.where((item) => item['name'] == appName)) {
      if (app['cloud'] != true &&
          (app['prompt']?.toString().isNotEmpty ?? false)) {
        rows.add({
          'Date': app['date'] ?? '',
          'Version': 'v1.0.0-idea',
          'Status': 'Prompt Added · Local',
          'Prompt': app['prompt'],
          'Category': app['category'] ?? '',
        });
      }
    }

    final localPromptTexts = localApps
        .where((item) => item['name'] == appName && item['cloud'] != true)
        .map((item) => item['prompt']?.toString() ?? '')
        .toSet();
    final prefs = await SharedPreferences.getInstance();
    final pending = (prefs.getStringList('pending_prompts') ?? [])
        .map((value) => jsonDecode(value) as Map<String, dynamic>)
        .where(
          (item) =>
              item['app'] == appName &&
              !localPromptTexts.contains(item['prompt']?.toString() ?? ''),
        );
    for (final item in pending) {
      rows.add({
        'Date': item['date'] ?? '',
        'Version': item['version'] ?? '',
        'Status': 'Prompt Added · Local',
        'Prompt': item['prompt'] ?? '',
        'Category': item['category'] ?? '',
      });
    }
    return rows;
  }

  static Future<List<ApkVersion>> getApkVersions(String appName) async {
    final rows = await getAppRows(appName);
    return rows
        .where(
          (row) =>
              !row['Status'].toString().contains('Prompt') &&
              (row['Version']?.toString().isNotEmpty ?? false),
        )
        .map(ApkVersion.fromRow)
        .toList();
  }

  static Future<List<PromptEntry>> getPrompts(String appName) async {
    final rows = await getAppRows(appName);
    return rows
        .where((row) => row['Prompt']?.toString().isNotEmpty ?? false)
        .map(PromptEntry.fromRow)
        .toList();
  }

  static Future<bool> _appendCloud(
    String appName,
    String prompt,
    String version,
    String category,
  ) async {
    final client = await _authorizedClient();
    try {
      final metadata = await client.get(
        Uri.parse(
          '$kSheetsApiBase/$kSpreadsheetId?fields=sheets.properties.title',
        ),
      );
      if (metadata.statusCode != 200) return false;
      final data = jsonDecode(metadata.body) as Map<String, dynamic>;
      final sheets = data['sheets'] as List? ?? [];
      final exists = sheets.any(
        (sheet) => sheet['properties']['title'].toString() == appName,
      );
      if (!exists) {
        final created = await client.post(
          Uri.parse('$kSheetsApiBase/$kSpreadsheetId:batchUpdate'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'requests': [
              {
                'addSheet': {
                  'properties': {'title': appName},
                },
              },
            ],
          }),
        );
        if (created.statusCode < 200 || created.statusCode >= 300) return false;
        final headerRange = Uri.encodeComponent('$appName!A1:I1');
        await client.put(
          Uri.parse(
            '$kSheetsApiBase/$kSpreadsheetId/values/$headerRange?valueInputOption=RAW',
          ),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'values': [
              [
                'Date',
                'Version',
                'Status',
                'Test APK',
                'Prod APK',
                'GitHub URL',
                'Notes',
                'Prompt',
                'Category',
              ],
            ],
          }),
        );
      } else {
        final headerRange = Uri.encodeComponent('$appName!I1');
        await client.put(
          Uri.parse(
            '$kSheetsApiBase/$kSpreadsheetId/values/$headerRange?valueInputOption=RAW',
          ),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'values': [
              ['Category'],
            ],
          }),
        );
      }

      final range = Uri.encodeComponent('$appName!A:I');
      final response = await client.post(
        Uri.parse(
          '$kSheetsApiBase/$kSpreadsheetId/values/$range:append?valueInputOption=USER_ENTERED&insertDataOption=INSERT_ROWS',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'values': [
            [
              DateTime.now().toIso8601String().split('T').first,
              version,
              'Prompt Added',
              '',
              '',
              '',
              '',
              prompt,
              category,
            ],
          ],
        }),
      );
      return response.statusCode >= 200 && response.statusCode < 300;
    } finally {
      client.close();
    }
  }

  static Future<bool> saveIdea(
    String appName,
    String prompt,
    String category,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final apps = await getLocalApps();
    final date = DateTime.now().toIso8601String().split('T').first;
    final index = apps.indexWhere((app) => app['name'] == appName);
    final record = <String, dynamic>{
      'name': appName,
      'category': category,
      'prompt': prompt,
      'date': date,
      'cloud': false,
    };
    if (index >= 0) {
      apps[index] = record;
    } else {
      apps.add(record);
    }
    await prefs.setStringList(
      'local_apps',
      apps.map((app) => jsonEncode(app)).toList(),
    );

    var cloudSaved = false;
    try {
      cloudSaved = await _appendCloud(appName, prompt, 'v1.0.0-idea', category);
    } catch (_) {}
    if (cloudSaved) {
      final updated = await getLocalApps();
      final savedIndex = updated.indexWhere((app) => app['name'] == appName);
      if (savedIndex >= 0) {
        updated[savedIndex]['cloud'] = true;
        await prefs.setStringList(
          'local_apps',
          updated.map((app) => jsonEncode(app)).toList(),
        );
      }
      return true;
    }

    final pending = prefs.getStringList('pending_prompts') ?? [];
    pending.add(
      jsonEncode({
        'app': appName,
        'prompt': prompt,
        'version': 'v1.0.0-idea',
        'category': category,
        'date': date,
      }),
    );
    await prefs.setStringList('pending_prompts', pending);
    return false;
  }

  static Future<void> _flushPending() async {
    final prefs = await SharedPreferences.getInstance();
    final pending = prefs.getStringList('pending_prompts') ?? [];
    if (pending.isEmpty) return;

    final remaining = <String>[];
    final localApps = await getLocalApps();
    for (final value in pending) {
      final item = jsonDecode(value) as Map<String, dynamic>;
      var saved = false;
      try {
        saved = await _appendCloud(
          item['app'].toString(),
          item['prompt'].toString(),
          item['version']?.toString() ?? '',
          item['category']?.toString() ?? '',
        );
      } catch (_) {}
      if (!saved) {
        remaining.add(value);
        continue;
      }
      final index = localApps.indexWhere(
        (app) => app['name'] == item['app'] && app['prompt'] == item['prompt'],
      );
      if (index >= 0) localApps[index]['cloud'] = true;
    }
    await prefs.setStringList('pending_prompts', remaining);
    await prefs.setStringList(
      'local_apps',
      localApps.map((app) => jsonEncode(app)).toList(),
    );
  }

  static Future<bool> appendPrompt(
    String appName,
    String prompt,
    String version, {
    String category = '',
  }) async {
    var cloudSaved = false;
    try {
      cloudSaved = await _appendCloud(appName, prompt, version, category);
    } catch (_) {}
    if (cloudSaved) return true;
    final prefs = await SharedPreferences.getInstance();
    final pending = prefs.getStringList('pending_prompts') ?? [];
    pending.add(
      jsonEncode({
        'app': appName,
        'prompt': prompt,
        'version': version,
        'category': category,
        'date': DateTime.now().toIso8601String().split('T').first,
      }),
    );
    await prefs.setStringList('pending_prompts', pending);
    return false;
  }
}
