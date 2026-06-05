import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

class PanicScreen extends StatefulWidget {
  const PanicScreen({super.key});

  @override
  State<PanicScreen> createState() => _PanicScreenState();
}

class _PanicScreenState extends State<PanicScreen> with SingleTickerProviderStateMixin {
  static const _red = Color(0xFFDC2626);
  static const _darkRed = Color(0xFF7F1D1D);

  bool _holding = false;
  bool _sent = false;
  bool _sending = false;
  Timer? _holdTimer;
  Timer? _dismissTimer;
  double _progress = 0.0;
  String _officerName = '';

  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.08).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    _loadOfficer();
  }

  Future<void> _loadOfficer() async {
    final s = await AuthService().getSession();
    if (mounted) setState(() => _officerName = s?['name'] ?? 'Unknown');
  }

  void _startHold() {
    setState(() { _holding = true; _progress = 0.0; });
    const interval = Duration(milliseconds: 50);
    int ticks = 0;
    _holdTimer = Timer.periodic(interval, (t) {
      ticks++;
      final p = ticks / 60.0;
      if (!mounted) { t.cancel(); return; }
      setState(() => _progress = p.clamp(0.0, 1.0));
      if (p >= 1.0) {
        t.cancel();
        _triggerPanic();
      }
    });
  }

  void _cancelHold() {
    _holdTimer?.cancel();
    if (!_sent) setState(() { _holding = false; _progress = 0.0; });
  }

  Future<void> _triggerPanic() async {
    HapticFeedback.vibrate();
    setState(() { _sending = true; _holding = false; });
    await ApiService().sendPanicAlert(_officerName);
    HapticFeedback.heavyImpact();
    if (!mounted) return;
    setState(() { _sent = true; _sending = false; });
    _dismissTimer = Timer(const Duration(seconds: 10), () {
      if (mounted) Navigator.pop(context);
    });
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _dismissTimer?.cancel();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0000),
      body: SafeArea(
        child: _sent ? _buildConfirmed() : _buildArmed(),
      ),
    );
  }

  Widget _buildArmed() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    border: Border.all(color: _darkRed),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('Cancel', style: GoogleFonts.dmSans(color: _red, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        AnimatedBuilder(
          animation: _pulseAnim,
          builder: (_, child) => Transform.scale(scale: _pulseAnim.value, child: child),
          child: Container(
            width: 140, height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _red.withOpacity(0.12),
              border: Border.all(color: _red.withOpacity(0.5), width: 3),
            ),
            child: const Icon(Icons.warning_rounded, color: Color(0xFFDC2626), size: 72),
          ),
        ),
        const SizedBox(height: 32),
        Text('EMERGENCY PANIC', style: GoogleFonts.dmSans(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 2)),
        const SizedBox(height: 8),
        Text('Hold the button for 3 seconds to send alert', style: GoogleFonts.dmSans(color: const Color(0xFF9CA3AF), fontSize: 14), textAlign: TextAlign.center),
        const SizedBox(height: 48),
        if (_progress > 0)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48),
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: _progress,
                    backgroundColor: _darkRed,
                    valueColor: const AlwaysStoppedAnimation<Color>(_red),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: 8),
                Text('Hold…', style: GoogleFonts.dmSans(color: _red, fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        const SizedBox(height: 24),
        GestureDetector(
          onLongPressStart: (_) => _startHold(),
          onLongPressEnd: (_) => _cancelHold(),
          onLongPressCancel: _cancelHold,
          child: Container(
            width: 180, height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _holding ? _red : const Color(0xFF450A0A),
              border: Border.all(color: _red, width: _holding ? 4 : 2),
              boxShadow: _holding ? [BoxShadow(color: _red.withOpacity(0.4), blurRadius: 30, spreadRadius: 4)] : [],
            ),
            child: Center(
              child: _sending
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text('PANIC', style: GoogleFonts.dmSans(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 3)),
            ),
          ),
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Text('oSEC Guard · Emergency Response', style: GoogleFonts.dmSans(color: const Color(0xFF4B1C1C), fontSize: 11)),
        ),
      ],
    );
  }

  Widget _buildConfirmed() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 100, height: 100,
          decoration: BoxDecoration(shape: BoxShape.circle, color: _red.withOpacity(0.15), border: Border.all(color: _red, width: 2)),
          child: const Icon(Icons.check, color: Color(0xFFDC2626), size: 52),
        ),
        const SizedBox(height: 28),
        Text('ALERT SENT', style: GoogleFonts.dmSans(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 2)),
        const SizedBox(height: 12),
        Text('Help is on the way', style: GoogleFonts.dmSans(color: const Color(0xFF9CA3AF), fontSize: 16)),
        const SizedBox(height: 8),
        Text('Control room has been notified', style: GoogleFonts.dmSans(color: const Color(0xFF6B7280), fontSize: 13)),
        const SizedBox(height: 40),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 48),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFF1A0000), borderRadius: BorderRadius.circular(10), border: Border.all(color: _darkRed)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.person_outline, color: Color(0xFFDC2626), size: 16),
              const SizedBox(width: 8),
              Text(_officerName, style: GoogleFonts.dmSans(color: _red, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        const SizedBox(height: 32),
        Text('Closing in 10 seconds…', style: GoogleFonts.dmSans(color: const Color(0xFF4B5563), fontSize: 12)),
      ],
    );
  }
}
