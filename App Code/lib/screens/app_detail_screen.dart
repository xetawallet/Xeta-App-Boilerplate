import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/sheets_service.dart';
import '../models/app_model.dart';
import 'prompts_screen.dart';

class AppDetailScreen extends StatefulWidget {
  final String appName;
  final String category;
  const AppDetailScreen({super.key, required this.appName, required this.category});

  @override
  State<AppDetailScreen> createState() => _AppDetailScreenState();
}

class _AppDetailScreenState extends State<AppDetailScreen> {
  List<ApkVersion> _apks = [];
  List<PromptEntry> _prompts = [];
  bool _loading = true;
  String _githubUrl = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows = await SheetsService.getAppRows(widget.appName);
    final apks = rows
        .where((r) => r['Version']?.toString().isNotEmpty == true &&
                      !(r['Status']?.toString().contains('Prompt') ?? false))
        .map((r) => ApkVersion.fromRow(r))
        .toList();
    final prompts = rows
        .where((r) => r['Prompt']?.toString().isNotEmpty == true)
        .map((r) => PromptEntry.fromRow(r))
        .toList();
    // Get GitHub URL from first row that has one
    final ghRow = rows.firstWhere(
        (r) => r['GitHub URL']?.toString().isNotEmpty == true,
        orElse: () => {});
    setState(() {
      _apks = apks;
      _prompts = prompts;
      _githubUrl = ghRow['GitHub URL']?.toString() ?? '';
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.appName, style: const TextStyle(fontSize: 15)),
        actions: [
          if (_githubUrl.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.code),
              tooltip: 'GitHub',
              onPressed: () => launchUrl(Uri.parse(_githubUrl)),
            ),
          if (_githubUrl.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.download),
              tooltip: 'Releases',
              onPressed: () => launchUrl(Uri.parse('$_githubUrl/releases')),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFE94560)))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // GitHub links
                  if (_githubUrl.isNotEmpty) ...[
                    _sectionTitle('GitHub'),
                    _linkCard('Repository', _githubUrl, Icons.code),
                    _linkCard('Releases', '$_githubUrl/releases', Icons.download),
                    const SizedBox(height: 16),
                  ],

                  // APK versions
                  _sectionTitle('APK Versions (${_apks.length})'),
                  if (_apks.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: Text('No APKs recorded.',
                          style: TextStyle(color: Colors.white38)),
                    )
                  else
                    ..._apks.map((apk) => _apkCard(apk)),

                  const SizedBox(height: 16),

                  // Prompts
                  Row(children: [
                    Expanded(child: _sectionTitle('Prompts (${_prompts.length})')),
                    TextButton(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => PromptsScreen(
                                  appName: widget.appName,
                                  prompts: _prompts))),
                      child: const Text('View All',
                          style: TextStyle(color: Color(0xFFE94560))),
                    ),
                  ]),
                  if (_prompts.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF16213E),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _prompts.last.text.length > 200
                            ? '${_prompts.last.text.substring(0, 200)}…'
                            : _prompts.last.text,
                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(title,
            style: const TextStyle(
                color: Color(0xFFE94560),
                fontWeight: FontWeight.bold,
                fontSize: 15)),
      );

  Widget _linkCard(String label, String url, IconData icon) => Card(
        color: const Color(0xFF16213E),
        child: ListTile(
          leading: Icon(icon, color: const Color(0xFFE94560)),
          title: Text(label, style: const TextStyle(color: Colors.white)),
          subtitle: Text(url,
              style: const TextStyle(color: Colors.white38, fontSize: 11),
              overflow: TextOverflow.ellipsis),
          onTap: () => launchUrl(Uri.parse(url)),
        ),
      );

  Widget _apkCard(ApkVersion apk) => Card(
        color: const Color(0xFF16213E),
        margin: const EdgeInsets.only(bottom: 6),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('v${apk.version}',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              _statusChip(apk.status),
              const Spacer(),
              Text(apk.date,
                  style: const TextStyle(color: Colors.white38, fontSize: 11)),
            ]),
            if (apk.testApk.isNotEmpty) ...[
              const SizedBox(height: 6),
              _apkRow('Test', apk.testApk, apk.testApkLink),
            ],
            if (apk.prodApk.isNotEmpty) ...[
              const SizedBox(height: 4),
              _apkRow('Prod', apk.prodApk, apk.prodApkLink),
            ],
          ]),
        ),
      );

  Widget _apkRow(String label, String name, String link) => Row(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: label == 'Test'
                ? const Color(0xFFF39C12).withOpacity(0.2)
                : const Color(0xFF27AE60).withOpacity(0.2),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(label,
              style: TextStyle(
                  color: label == 'Test'
                      ? const Color(0xFFF39C12)
                      : const Color(0xFF27AE60),
                  fontSize: 11,
                  fontWeight: FontWeight.bold)),
        ),
        const SizedBox(width: 8),
        Expanded(
            child: Text(name,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
                overflow: TextOverflow.ellipsis)),
        if (link.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.download, size: 18, color: Color(0xFFE94560)),
            onPressed: () => launchUrl(Uri.parse(link)),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
      ]);

  Widget _statusChip(String status) {
    final color = status.contains('Uploaded')
        ? const Color(0xFF27AE60)
        : status.contains('Test')
            ? const Color(0xFFF39C12)
            : const Color(0xFF2980B9);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(status,
          style: TextStyle(color: color, fontSize: 10)),
    );
  }
}
