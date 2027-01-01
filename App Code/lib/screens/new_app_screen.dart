import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../services/sheets_service.dart';

class NewAppScreen extends StatefulWidget {
  final String category;
  const NewAppScreen({super.key, required this.category});
  @override
  State<NewAppScreen> createState() => _NewAppScreenState();
}

class _NewAppScreenState extends State<NewAppScreen> {
  final SpeechToText _speech = SpeechToText();
  bool _listening = false;
  bool _speechAvailable = false;
  String _liveText = '';
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _ideaCtrl = TextEditingController();
  late String _category;
  bool _saving = false;
  String _status = '';

  @override
  void initState() {
    super.initState();
    _category = widget.category;
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    _speechAvailable = await _speech.initialize();
    setState(() {});
  }

  void _startListening() async {
    if (!_speechAvailable) return;
    setState(() {
      _listening = true;
      _liveText = '';
    });
    await _speech.listen(
      onResult: (r) => setState(() {
        _liveText = r.recognizedWords;
        _ideaCtrl.text = r.recognizedWords;
      }),
      listenFor: const Duration(minutes: 3),
      pauseFor: const Duration(seconds: 5),
    );
  }

  void _stopListening() async {
    await _speech.stop();
    setState(() => _listening = false);
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final idea = _ideaCtrl.text.trim();
    if (name.isEmpty || idea.isEmpty) {
      setState(() => _status = 'Enter app name and idea.');
      return;
    }
    setState(() {
      _saving = true;
      _status = 'Saving…';
    });

    final cloudSaved = await SheetsService.saveIdea(name, idea, _category);

    if (!mounted) return;
    setState(() {
      _saving = false;
      _status = cloudSaved
          ? '✅ Saved on this phone and in Google Sheets.'
          : '✅ Saved on this phone. Google Sheets is not reachable yet.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New App Idea')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'App Name',
              style: TextStyle(
                color: Color(0xFFE94560),
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _nameCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco('e.g. Xeta Weather App'),
            ),
            const SizedBox(height: 16),

            // Category toggle
            const Text(
              'Category',
              style: TextStyle(
                color: Color(0xFFE94560),
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                _catChip('Public', const Color(0xFF0F3460)),
                const SizedBox(width: 8),
                _catChip('Private', const Color(0xFF533483)),
              ],
            ),
            const SizedBox(height: 16),

            // Idea / prompt
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'App Idea / Prompt',
                    style: TextStyle(
                      color: Color(0xFFE94560),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _speechAvailable
                      ? (_listening ? _stopListening : _startListening)
                      : null,
                  icon: Icon(
                    _listening ? Icons.stop : Icons.mic,
                    color: _listening ? Colors.red : const Color(0xFFE94560),
                  ),
                  tooltip: _listening ? 'Stop' : 'Speak idea',
                ),
              ],
            ),
            if (_listening)
              Text(
                _liveText.isNotEmpty ? _liveText : 'Listening…',
                style: const TextStyle(
                  color: Colors.white38,
                  fontStyle: FontStyle.italic,
                ),
              ),
            const SizedBox(height: 4),
            TextField(
              controller: _ideaCtrl,
              maxLines: 8,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco(
                'Describe the app idea in detail. This will be used as context for AI code generation from the boilerplate.',
              ),
            ),
            const SizedBox(height: 20),

            if (_status.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _status,
                  style: TextStyle(
                    color: _status.startsWith('✅')
                        ? const Color(0xFF27AE60)
                        : Colors.orange,
                  ),
                ),
              ),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save),
                label: Text(_saving ? 'Saving…' : 'Save Idea'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE94560),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Your idea and full prompt stay here. The desktop app can use it to create the app.',
              style: TextStyle(color: Colors.white38, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _catChip(String label, Color color) {
    final sel = _category == label;
    return GestureDetector(
      onTap: () => setState(() => _category = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: sel ? color : color.withOpacity(0.3),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontWeight: sel ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDeco(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Colors.white24, fontSize: 12),
    filled: true,
    fillColor: const Color(0xFF16213E),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide.none,
    ),
    contentPadding: const EdgeInsets.all(12),
  );
}
