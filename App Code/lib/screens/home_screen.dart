import 'package:flutter/material.dart';
import '../services/sheets_service.dart';
import 'app_detail_screen.dart';
import 'new_app_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _category = 'Public';
  List<String> _allApps = [];
  Map<String, Map<String, dynamic>> _localApps = {};
  bool _loading = true;

  // Hardcoded split — matches folder names
  static const _privateApps = [
    'Anirudh-Photo-Organizer',
    'Anirudh-Tasks-Tracker',
    'Bangalore Near Metro Plot or Villa',
    'VP Family health Calendar - Flutter',
    'VPN Family Health Calendar',
    'Xeta Property Hunt',
    'Xetaflix',
    'Xeta App Manager',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final local = await SheetsService.getLocalApps();
    final apps = await SheetsService.listAppNames();
    setState(() {
      _localApps = {for (final app in local) app['name'].toString(): app};
      _allApps = apps;
      _loading = false;
    });
  }

  List<String> get _filtered => _allApps.where((a) {
    final localCategory = _localApps[a]?['category']?.toString();
    final isPrivate =
        localCategory == 'Private' ||
        (localCategory == null && _privateApps.contains(a));
    return _category == 'Private' ? isPrivate : !isPrivate;
  }).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: const [
            Icon(Icons.bolt_rounded, color: Color(0xFFE94560)),
            SizedBox(width: 6),
            Text(
              'Xeta App Manager',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFFE94560),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Category toggle
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _catBtn('Public', const Color(0xFF0F3460)),
                const SizedBox(width: 8),
                _catBtn('Private', const Color(0xFF533483)),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => NewAppScreen(category: _category),
                    ),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text('New App'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE94560),
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          // App list
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFFE94560)),
                  )
                : _filtered.isEmpty
                ? Center(
                    child: Text(
                      'No apps found. Save an idea to start.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white38),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.builder(
                      itemCount: _filtered.length,
                      itemBuilder: (ctx, i) {
                        final app = _filtered[i];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _category == 'Private'
                                ? const Color(0xFF533483)
                                : const Color(0xFF0F3460),
                            child: Text(
                              app[0].toUpperCase(),
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                          title: Text(
                            app,
                            style: const TextStyle(color: Colors.white),
                          ),
                          subtitle: Text(
                            _localApps[app]?['cloud'] == true
                                ? 'Phone + Google Sheets'
                                : _localApps.containsKey(app)
                                ? 'Phone only'
                                : 'Google Sheets',
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 11,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right,
                            color: Colors.white38,
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AppDetailScreen(
                                appName: app,
                                category: _category,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _catBtn(String label, Color color) {
    final selected = _category == label;
    return GestureDetector(
      onTap: () => setState(() => _category = label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? color : color.withOpacity(0.3),
          borderRadius: BorderRadius.circular(8),
          border: selected ? Border.all(color: Colors.white30) : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
