import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import '../services/api_service.dart';

class AiReportScreen extends StatefulWidget {
  final String title;
  final String location;
  final String level;
  final String officer;
  final String notes;
  final String ref;

  const AiReportScreen({
    super.key,
    required this.title,
    required this.location,
    required this.level,
    required this.officer,
    required this.notes,
    required this.ref,
  });

  @override
  State<AiReportScreen> createState() => _AiReportScreenState();
}

class _AiReportScreenState extends State<AiReportScreen>
    with SingleTickerProviderStateMixin {
  static const _bg = Color(0xFF0A0A0F);
  static const _panel = Color(0xFF0D0D18);
  static const _border = Color(0xFF1E1E2E);
  static const _text = Color(0xFFC0C0D8);
  static const _muted = Color(0xFF5A5A7A);
  static const _purple = Color(0xFFA78BFA);
  static const _red = Color(0xFFDC2626);
  static const _green = Color(0xFF22C55E);

  String? _report;
  bool _generating = false;
  bool _copied = false;
  late AnimationController _pulseCtrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    setState(() => _generating = true);
    try {
      final result = await ApiService().generateAiReport(
        title: widget.title,
        location: widget.location,
        level: widget.level,
        officer: widget.officer,
        notes: widget.notes,
      );
      setState(() {
        _report = result ?? 'AI unavailable — report saved without AI formatting.';
        _generating = false;
      });
    } catch (_) {
      setState(() {
        _report = 'AI unavailable — report saved without AI formatting.';
        _generating = false;
      });
    }
  }

  Future<void> _copy() async {
    if (_report == null) return;
    await Clipboard.setData(ClipboardData(text: _report!));
    setState(() => _copied = true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copied = false);
  }

  Future<void> _share() async {
    if (_report == null) return;
    await Share.share(
      'Incident Report — ${widget.ref}\n\n$_report',
      subject: 'oSEC Incident Report: ${widget.title}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _panel, elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _text),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('AI incident report',
            style: GoogleFonts.dmSans(color: _text, fontWeight: FontWeight.w700, fontSize: 16)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _border),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildIncidentCard(),
            const SizedBox(height: 20),
            if (_report == null && !_generating) _buildGenerateButton(),
            if (_generating) _buildLoadingDots(),
            if (_report != null) ...[
              _buildReportCard(),
              const SizedBox(height: 16),
              _buildActionButtons(),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildIncidentCard() {
    final levelColors = {
      'High': const Color(0xFFDC2626),
      'Medium': const Color(0xFFF59E0B),
      'Low': const Color(0xFF22C55E),
      'Info': const Color(0xFF4F8EF7),
    };
    final col = levelColors[widget.level] ?? _muted;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: col.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: col.withOpacity(0.3)),
              ),
              child: Text(widget.level,
                  style: GoogleFonts.dmSans(color: col, fontSize: 10, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 10),
            Text(widget.ref,
                style: GoogleFonts.dmSans(color: _muted, fontSize: 10, letterSpacing: 1)),
          ]),
          const SizedBox(height: 8),
          Text(widget.title,
              style: GoogleFonts.dmSans(color: _text, fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('${widget.location} · ${widget.officer}',
              style: GoogleFonts.dmSans(color: _muted, fontSize: 12)),
          if (widget.notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(widget.notes,
                style: GoogleFonts.dmSans(color: const Color(0xFF7A7A9A), fontSize: 11),
                maxLines: 3, overflow: TextOverflow.ellipsis),
          ],
        ],
      ),
    );
  }

  Widget _buildGenerateButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _generate,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1A1240),
          side: const BorderSide(color: Color(0xFF4A3A8A)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.auto_awesome, color: _purple, size: 20),
          const SizedBox(width: 10),
          Text('Generate professional report',
              style: GoogleFonts.dmSans(
                  color: _purple, fontSize: 15, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }

  Widget _buildLoadingDots() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(children: [
        AnimatedBuilder(
          animation: _pulseCtrl,
          builder: (_, __) => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(3, (i) {
              final delay = i * 0.3;
              final val = ((_pulseCtrl.value + delay) % 1.0);
              final opacity = (val < 0.5 ? val * 2 : (1 - val) * 2).clamp(0.3, 1.0);
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: 8, height: 8,
                decoration: BoxDecoration(
                  color: _purple.withOpacity(opacity),
                  shape: BoxShape.circle,
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 12),
        Text('Generating report...',
            style: GoogleFonts.dmSans(color: _muted, fontSize: 12)),
      ]),
    );
  }

  Widget _buildReportCard() {
    final isError = _report!.startsWith('AI unavailable');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isError ? const Color(0xFF0A0A14) : _panel,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isError ? const Color(0xFF2A2A4A) : const Color(0xFF2A2A5A),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(
              isError ? Icons.warning_outlined : Icons.description_outlined,
              color: isError ? _muted : _purple,
              size: 14,
            ),
            const SizedBox(width: 6),
            Text(
              isError ? 'AI unavailable' : 'Generated report',
              style: GoogleFonts.dmSans(
                color: isError ? _muted : _purple,
                fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.5,
              ),
            ),
          ]),
          const SizedBox(height: 12),
          Text(
            _report!,
            style: GoogleFonts.dmSans(
              color: isError ? _muted : _text,
              fontSize: 13, height: 1.7,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(children: [
      Expanded(
        child: SizedBox(
          height: 48,
          child: ElevatedButton.icon(
            onPressed: _copy,
            icon: Icon(
              _copied ? Icons.check : Icons.copy_outlined,
              size: 16,
              color: _copied ? _green : _text,
            ),
            label: Text(
              _copied ? 'Copied!' : 'Copy report',
              style: GoogleFonts.dmSans(
                color: _copied ? _green : _text,
                fontWeight: FontWeight.w600, fontSize: 13,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _panel,
              side: BorderSide(color: _copied ? const Color(0xFF1A4A1A) : _border),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: SizedBox(
          height: 48,
          child: ElevatedButton.icon(
            onPressed: _share,
            icon: const Icon(Icons.share_outlined, size: 16, color: _purple),
            label: Text('Share',
                style: GoogleFonts.dmSans(
                    color: _purple, fontWeight: FontWeight.w600, fontSize: 13)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0D0D20),
              side: const BorderSide(color: Color(0xFF2A2A5A)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
      ),
    ]);
  }
}
