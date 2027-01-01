import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: const Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Spreadsheet',
              style: TextStyle(
                color: Color(0xFFE94560),
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Android Apps - All (Public, Private) - Versions',
              style: TextStyle(color: Colors.white70),
            ),
            SizedBox(height: 4),
            SelectableText(
              'ID: 1mPB1qmWIlH6q-9aq0Y9W-w57tJ1QT19ElAs4nzwhJ_Q',
              style: TextStyle(color: Colors.white38, fontSize: 10),
            ),
            SizedBox(height: 16),
            Text(
              'Ideas save on this phone and sync to this sheet when online.',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
