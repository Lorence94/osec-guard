import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import 'login_screen.dart';
import 'checkpoint_screen.dart';
import 'incident_screen.dart';
import 'patrol_log_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _userName = '';
  String _clientName = '';
  String _role = '';
  String _clock = '';
  Timer? _timer;

  static const _bg = Color(0xFF0A0A0F);
  static const _panel = Color(0xFF0D0D18);
  static const _border = Color(0xFF1E1E2E);
  static const _text = Color(0xFFC0C0D8);
  static const _muted = Color(0xFF5A5A7A);
  static const _red = Color(0xFFDC2626);
  static const _green = Color(0xFF22C55E);

  @override
  void initState() {
    super.initState();
    _loadSession();
    _updateClock();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _updateClock());
  }

  void _updateClock() {
    setState(() => _clock = DateFormat('HH:mm:ss').format(DateTime.now()));
  }

  Future<void> _loadSession() async {
    final s = await AuthService.getSession();
    setState(() {
      _userName = s['userName'] ?? 'Officer';
      _clientName = s['clientName'] ?? 'oSEC Control';
      _role = s['role'] ?? '';
    });
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _buildActionGrid(),
                    const SizedBox(height: 20),
                    _buildStatusBar(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        color: _panel,
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          Container(
            width: 8, height: 8,
            decoration: const BoxDecoration(color: _red, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.shield, color: _red, size: 18),
          const SizedBox(width: 6),
          Text(
            'oSEC GUARD',
            style: GoogleFonts.dmSans(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 1.5),
          ),
          const Spacer(),
          // LIVE badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF0D2010),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF1A4020)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 5, height: 5, decoration: const BoxDecoration(color: _green, shape: BoxShape.circle)),
                const SizedBox(width: 5),
                Text('LIVE', style: GoogleFonts.dmSans(color: _green, fontSize: 10, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(_clock, style: GoogleFonts.dmSans(color: _muted, fontSize: 11)),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: _logout,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                border: Border.all(color: _border),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text('Sign out', style: GoogleFonts.dmSans(color: _muted, fontSize: 11)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        RichText(
          text: TextSpan(
            style: GoogleFonts.dmSans(color: _text),
            children: [
              TextSpan(text: 'Welcome, ', style: GoogleFonts.dmSans(color: _muted, fontSize: 14)),
              TextSpan(text: _userName, style: GoogleFonts.dmSans(color: _text, fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(_clientName, style: GoogleFonts.dmSans(color: _muted, fontSize: 12)),
        const SizedBox(height: 24),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 1.3,
          children: [
            _actionCard(
              icon: Icons.location_on_outlined,
              label: 'LOG\nCHECKPOINT',
              color: _red,
              bgColor: const Color(0xFF1A0808),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CheckpointScreen(officerName: _userName))),
            ),
            _actionCard(
              icon: Icons.warning_amber_outlined,
              label: 'LOG\nINCIDENT',
              color: const Color(0xFFF59E0B),
              bgColor: const Color(0xFF1A1200),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => IncidentScreen(officerName: _userName))),
            ),
            _actionCard(
              icon: Icons.list_alt_outlined,
              label: 'MY PATROL\nLOG',
              color: const Color(0xFF4F8EF7),
              bgColor: const Color(0xFF0A0F1A),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PatrolLogScreen())),
            ),
            _actionCard(
              icon: Icons.article_outlined,
              label: 'SHIFT\nBRIEFING',
              color: const Color(0xFFA78BFA),
              bgColor: const Color(0xFF100A1A),
              onTap: () => _showBriefingPlaceholder(),
            ),
          ],
        ),
      ],
    );
  }

  Widget _actionCard({
    required IconData icon,
    required String label,
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 80),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 10),
            Text(
              label,
              style: GoogleFonts.dmSans(color: color, fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 0.5, height: 1.3),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          const Icon(Icons.circle, color: _green, size: 10),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('On Duty', style: GoogleFonts.dmSans(color: _text, fontSize: 13, fontWeight: FontWeight.w600)),
                Text('${_role.isNotEmpty ? _role.toUpperCase() : 'OFFICER'} · Shift active', style: GoogleFonts.dmSans(color: _muted, fontSize: 11)),
              ],
            ),
          ),
          Text(DateFormat('d MMM yyyy').format(DateTime.now()), style: GoogleFonts.dmSans(color: _muted, fontSize: 11)),
        ],
      ),
    );
  }

  void _showBriefingPlaceholder() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _panel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: _border)),
        title: Text('Shift Briefing', style: GoogleFonts.dmSans(color: _text, fontWeight: FontWeight.w700)),
        content: Text('AI shift briefings are generated in oSEC Control.\n\nOpen control.osecurityltd.com on desktop to view your briefing.', style: GoogleFonts.dmSans(color: _muted, fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close', style: GoogleFonts.dmSans(color: _red)),
          ),
        ],
      ),
    );
  }
}
