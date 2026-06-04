import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';

class CheckpointScreen extends StatefulWidget {
  final String officerName;
  const CheckpointScreen({super.key, required this.officerName});

  @override
  State<CheckpointScreen> createState() => _CheckpointScreenState();
}

class _CheckpointScreenState extends State<CheckpointScreen> {
  static const _bg = Color(0xFF0A0A0F);
  static const _panel = Color(0xFF0D0D18);
  static const _border = Color(0xFF1E1E2E);
  static const _text = Color(0xFFC0C0D8);
  static const _muted = Color(0xFF5A5A7A);
  static const _red = Color(0xFFDC2626);
  static const _green = Color(0xFF22C55E);
  static const _amber = Color(0xFFF59E0B);

  final List<String> _checkpoints = [
    'Main entrance — Reception',
    'North gate — Checkpoint 3',
    'Car park B — Gate',
    'South wing — Fire exit',
    'Roof access — Stairwell B',
    'Server room — Level B1',
    'Floor 3 — South corridor',
    'Lift lobby — Ground floor',
    'Loading bay — East',
    'Perimeter fence — North',
  ];

  String? _selected;
  final _notesCtrl = TextEditingController();
  bool _loading = false;
  bool _submitted = false;
  String _submittedTime = '';
  String _submittedStatus = '';

  Future<void> _submit(String status) async {
    if (_selected == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF1A1A2A),
          content: Text('Select a checkpoint first', style: GoogleFonts.dmSans(color: _text)),
        ),
      );
      return;
    }
    setState(() => _loading = true);
    final result = await ApiService.submitCheckpoint(
      officer: widget.officerName,
      checkpoint: _selected!,
      status: status,
      notes: _notesCtrl.text,
    );
    setState(() => _loading = false);
    if (result['success'] == true) {
      setState(() {
        _submitted = true;
        _submittedTime = DateFormat('HH:mm:ss').format(DateTime.now());
        _submittedStatus = status;
      });
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF1A0808),
          content: Text(result['error'] as String? ?? 'Submit failed', style: GoogleFonts.dmSans(color: _red)),
        ),
      );
    }
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _panel,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: _text), onPressed: () => Navigator.pop(context)),
        title: Text('Log Checkpoint', style: GoogleFonts.dmSans(color: _text, fontWeight: FontWeight.w700, fontSize: 16)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Container(height: 1, color: _border)),
      ),
      body: _submitted ? _buildConfirmation() : _buildForm(),
    );
  }

  Widget _buildConfirmation() {
    final isAlert = _submittedStatus == 'Alert';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: (isAlert ? _amber : _green).withOpacity(0.1),
                shape: BoxShape.circle,
                border: Border.all(color: isAlert ? _amber : _green, width: 2),
              ),
              child: Icon(isAlert ? Icons.warning_amber : Icons.check, color: isAlert ? _amber : _green, size: 36),
            ),
            const SizedBox(height: 24),
            Text(
              isAlert ? 'Alert Raised' : 'Checkpoint Clear',
              style: GoogleFonts.dmSans(color: _text, fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(_selected ?? '', style: GoogleFonts.dmSans(color: _muted, fontSize: 14), textAlign: TextAlign.center),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _panel, borderRadius: BorderRadius.circular(10), border: Border.all(color: _border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.access_time, color: Color(0xFF5A5A7A), size: 16),
                  const SizedBox(width: 8),
                  Text('Logged at $_submittedTime', style: GoogleFonts.dmSans(color: _muted, fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 48,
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
          // QR placeholder
          GestureDetector(
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(backgroundColor: _panel, content: Text('QR scanner coming soon', style: GoogleFonts.dmSans(color: _text))),
            ),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _border, style: BorderStyle.solid),
              ),
              child: Column(
                children: [
                  const Icon(Icons.qr_code_scanner, color: Color(0xFF4F8EF7), size: 40),
                  const SizedBox(height: 10),
                  Text('Scan QR Code', style: GoogleFonts.dmSans(color: const Color(0xFF4F8EF7), fontWeight: FontWeight.w600, fontSize: 14)),
                  Text('Tap to open camera', style: GoogleFonts.dmSans(color: _muted, fontSize: 12)),
                ],
              ),
            ),
          ),
          Text('OR SELECT CHECKPOINT', style: GoogleFonts.dmSans(color: _muted, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.8)),
          const SizedBox(height: 12),
          ...List.generate(_checkpoints.length, (i) {
            final cp = _checkpoints[i];
            final selected = _selected == cp;
            return GestureDetector(
              onTap: () => setState(() => _selected = cp),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: selected ? const Color(0xFF0F1A1F) : _panel,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: selected ? const Color(0xFF4F8EF7) : _border),
                ),
                child: Row(
                  children: [
                    Icon(Icons.location_on_outlined, color: selected ? const Color(0xFF4F8EF7) : _muted, size: 18),
                    const SizedBox(width: 12),
                    Expanded(child: Text(cp, style: GoogleFonts.dmSans(color: selected ? const Color(0xFF4F8EF7) : _text, fontWeight: selected ? FontWeight.w600 : FontWeight.normal, fontSize: 14))),
                    if (selected) const Icon(Icons.check_circle, color: Color(0xFF4F8EF7), size: 18),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 20),
          Text('NOTES', style: GoogleFonts.dmSans(color: _muted, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.8)),
          const SizedBox(height: 8),
          TextField(
            controller: _notesCtrl,
            maxLines: 3,
            style: GoogleFonts.dmSans(color: _text, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Optional notes...',
              hintStyle: GoogleFonts.dmSans(color: const Color(0xFF3A3A5A)),
              filled: true, fillColor: const Color(0xFF0A0A14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _border)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _border)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF4F8EF7))),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _loading ? null : () => _submit('Clear'),
                    icon: const Icon(Icons.check, size: 18),
                    label: Text('Mark Clear', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 14)),
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0D2A1A), foregroundColor: _green, side: const BorderSide(color: Color(0xFF1A4A2A)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _loading ? null : () => _submit('Alert'),
                    icon: const Icon(Icons.warning_amber, size: 18),
                    label: Text('Mark Alert', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 14)),
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1A0808), foregroundColor: _red, side: const BorderSide(color: Color(0xFF4A1A1A)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  ),
                ),
              ),
            ],
          ),
          if (_loading) ...[
            const SizedBox(height: 16),
            const Center(child: CircularProgressIndicator(color: _red, strokeWidth: 2)),
          ],
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
