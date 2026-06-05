import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import 'ai_report_screen.dart';

class IncidentScreen extends StatefulWidget {
  final String officerName;
  const IncidentScreen({super.key, required this.officerName});

  @override
  State<IncidentScreen> createState() => _IncidentScreenState();
}

class _IncidentScreenState extends State<IncidentScreen> {
  static const _bg = Color(0xFF0A0A0F);
  static const _panel = Color(0xFF0D0D18);
  static const _border = Color(0xFF1E1E2E);
  static const _text = Color(0xFFC0C0D8);
  static const _muted = Color(0xFF5A5A7A);
  static const _red = Color(0xFFDC2626);
  static const _green = Color(0xFF22C55E);

  final _titleCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _level = 'Medium';
  bool _loading = false;
  String? _incidentRef;
  String? _photoPath;
  String? _photoUrl;
  bool _uploadingPhoto = false;

  final List<Map<String, dynamic>> _levels = [
    {'label': 'High',   'color': const Color(0xFFDC2626), 'bg': const Color(0xFF1A0808), 'border': const Color(0xFF4A1A1A)},
    {'label': 'Medium', 'color': const Color(0xFFF59E0B), 'bg': const Color(0xFF1A1200), 'border': const Color(0xFF4A3A00)},
    {'label': 'Low',    'color': const Color(0xFF22C55E), 'bg': const Color(0xFF0A1A0A), 'border': const Color(0xFF1A4A1A)},
    {'label': 'Info',   'color': const Color(0xFF4F8EF7), 'bg': const Color(0xFF0A0F1A), 'border': const Color(0xFF1A2A4A)},
  ];

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.camera, imageQuality: 70, maxWidth: 1280);
    if (picked == null) return;
    setState(() { _photoPath = picked.path; _uploadingPhoto = true; });
    final url = await ApiService().uploadPhoto(picked.path);
    setState(() { _photoUrl = url; _uploadingPhoto = false; });
  }

  Future<void> _submit() async {
    if (_titleCtrl.text.trim().isEmpty || _locationCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: _panel, content: Text('Enter title and location', style: GoogleFonts.dmSans(color: _text))),
      );
      return;
    }
    setState(() => _loading = true);
    final result = await ApiService().submitIncident(
      _titleCtrl.text.trim(),
      _locationCtrl.text.trim(),
      _level,
      _notesCtrl.text,
      photoUrl: _photoUrl,
    );
    setState(() => _loading = false);
    if (result != null) {
      final ref = result['ref'] as String? ?? '';
      setState(() => _incidentRef = ref);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AiReportScreen(
            title: _titleCtrl.text.trim(),
            location: _locationCtrl.text.trim(),
            level: _level,
            officer: widget.officerName,
            notes: _notesCtrl.text,
            ref: ref,
          ),
        ),
      );
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: const Color(0xFF1A0808), content: Text('Submit failed', style: GoogleFonts.dmSans(color: _red))),
      );
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _locationCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _panel, elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: _text), onPressed: () => Navigator.pop(context)),
        title: Text('Log Incident', style: GoogleFonts.dmSans(color: _text, fontWeight: FontWeight.w700, fontSize: 16)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Container(height: 1, color: _border)),
      ),
      body: _incidentRef != null ? _buildSuccess() : _buildForm(),
    );
  }

  Widget _buildSuccess() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(color: _green.withOpacity(0.1), shape: BoxShape.circle, border: Border.all(color: _green, width: 2)),
              child: const Icon(Icons.check, color: _green, size: 36),
            ),
            const SizedBox(height: 24),
            Text('Incident Logged', style: GoogleFonts.dmSans(color: _text, fontSize: 22, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(10), border: Border.all(color: _border)),
              child: Column(
                children: [
                  Text('Reference', style: GoogleFonts.dmSans(color: _muted, fontSize: 11, letterSpacing: 0.8)),
                  const SizedBox(height: 6),
                  Text(_incidentRef!, style: GoogleFonts.dmSans(color: _red, fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 2)),
                ],
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity, height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(backgroundColor: _panel, side: const BorderSide(color: _border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                child: Text('Back to Dashboard', style: GoogleFonts.dmSans(color: _text, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('INCIDENT TITLE *'),
          const SizedBox(height: 8),
          _input(controller: _titleCtrl, hint: 'e.g. Unauthorised access — North gate'),
          const SizedBox(height: 16),
          _label('LOCATION *'),
          const SizedBox(height: 8),
          _input(controller: _locationCtrl, hint: 'e.g. North gate, Car park B'),
          const SizedBox(height: 20),
          _label('PRIORITY LEVEL'),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 3.2,
            children: _levels.map((l) {
              final selected = _level == l['label'];
              return GestureDetector(
                onTap: () => setState(() => _level = l['label'] as String),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? (l['bg'] as Color) : _panel,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: selected ? (l['border'] as Color) : _border, width: selected ? 1.5 : 1),
                  ),
                  child: Text(l['label'] as String,
                      style: GoogleFonts.dmSans(color: selected ? (l['color'] as Color) : _muted, fontWeight: selected ? FontWeight.w700 : FontWeight.normal, fontSize: 14)),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          _label('ASSIGNED OFFICER'),
          const SizedBox(height: 8),
          Container(
            width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: const Color(0xFF0A0A14), borderRadius: BorderRadius.circular(8), border: Border.all(color: _border)),
            child: Text(widget.officerName, style: GoogleFonts.dmSans(color: _muted, fontSize: 14)),
          ),
          const SizedBox(height: 16),
          _label('NOTES'),
          const SizedBox(height: 8),
          TextField(
            controller: _notesCtrl, maxLines: 3,
            style: GoogleFonts.dmSans(color: _text, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Additional details...',
              hintStyle: GoogleFonts.dmSans(color: const Color(0xFF3A3A5A)),
              filled: true, fillColor: const Color(0xFF0A0A14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _border)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _border)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _red)),
            ),
          ),
          const SizedBox(height: 16),
          _label('PHOTO EVIDENCE'),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _uploadingPhoto ? null : _pickPhoto,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF0A0A14),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _photoPath != null ? const Color(0xFF2A2A5A) : _border),
              ),
              child: _photoPath != null
                  ? Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.file(File(_photoPath!), height: 140, width: double.infinity, fit: BoxFit.cover),
                        ),
                        const SizedBox(height: 8),
                        if (_uploadingPhoto)
                          const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFA78BFA)))
                        else
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(_photoUrl != null ? Icons.check_circle : Icons.error_outline,
                                  color: _photoUrl != null ? _green : _red, size: 14),
                              const SizedBox(width: 6),
                              Text(_photoUrl != null ? 'Photo uploaded' : 'Upload failed — tap to retry',
                                  style: GoogleFonts.dmSans(color: _photoUrl != null ? _green : _red, fontSize: 12)),
                            ],
                          ),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.camera_alt_outlined, color: Color(0xFF5A5A7A), size: 20),
                        const SizedBox(width: 10),
                        Text('Add photo evidence (optional)', style: GoogleFonts.dmSans(color: _muted, fontSize: 13)),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity, height: 52,
            child: ElevatedButton(
              onPressed: _loading ? null : _submit,
              style: ElevatedButton.styleFrom(backgroundColor: _red, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              child: _loading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text('Submit Incident', style: GoogleFonts.dmSans(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _label(String text) => Text(text, style: GoogleFonts.dmSans(color: _muted, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.8));

  Widget _input({required TextEditingController controller, required String hint}) => TextField(
    controller: controller,
    style: GoogleFonts.dmSans(color: _text, fontSize: 14),
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.dmSans(color: const Color(0xFF3A3A5A)),
      filled: true, fillColor: const Color(0xFF0A0A14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _red)),
    ),
  );
}
