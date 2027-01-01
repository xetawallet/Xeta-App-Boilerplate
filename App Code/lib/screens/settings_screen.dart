import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _apiKeyCtrl = TextEditingController();
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _apiKeyCtrl.text = prefs.getString('sheets_api_key') ?? '';
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sheets_api_key', _apiKeyCtrl.text.trim());
    setState(() => _saved = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _saved = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Google Sheets API Key',
              style: TextStyle(
                  color: Color(0xFFE94560), fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text(
            'Get from console.cloud.google.com → APIs → Credentials → API Key\nRestrict to Sheets API only.',
            style: TextStyle(color: Colors.white38, fontSize: 11),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _apiKeyCtrl,
            obscureText: true,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'AIza…',
              hintStyle: const TextStyle(color: Colors.white24),
              filled: true,
              fillColor: const Color(0xFF16213E),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: _saved
                    ? const Color(0xFF27AE60)
                    : const Color(0xFFE94560),
                foregroundColor: Colors.white,
              ),
              child: Text(_saved ? '✓ Saved' : 'Save'),
            ),
          ),
          const SizedBox(height: 24),
          const Divider(color: Colors.white12),
          const SizedBox(height: 12),
          const Text('Spreadsheet',
              style: TextStyle(color: Colors.white38, fontSize: 12)),
          const Text(
            'Android Apps - All (Public, Private) - Versions',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 4),
          const Text('ID: 1mPB1qmWIlH6q-9aq0Y9W-w57tJ1QT19ElAs4nzwhJ_Q',
              style: TextStyle(color: Colors.white38, fontSize: 10)),
        ]),
      ),
    );
  }
}
