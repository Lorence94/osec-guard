import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../services/offline_store.dart';
import '../services/geofence_service.dart';
import 'login_screen.dart';
import 'incident_screen.dart';
import 'patrol_log_screen.dart';
import 'patrol_route_screen.dart';
import 'comms_screen.dart';
import 'post_orders_screen.dart';
import 'panic_screen.dart';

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
  int _pendingSync = 0;
  late final GeofenceService _geofenceService;
  StreamSubscription<GeofenceAlert>? _geofenceSub;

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
    _geofenceService = GeofenceService();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncOnStartup();
      _startGeofence();
    });
  }

  Future<void> _syncOnStartup() async {
    final count = await OfflineStore().getPendingCount();
    if (count > 0) {
      final result = await OfflineStore().syncPending();
      final synced = result['synced'] as int? ?? 0;
      if (synced > 0 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Synced $synced offline item${synced == 1 ? '' : 's'}',
              style: GoogleFonts.dmSans()),
          backgroundColor: const Color(0xFF14532D),
          duration: const Duration(seconds: 3),
        ));
      }
    }
    final remaining = await OfflineStore().getPendingCount();
    if (mounted) setState(() => _pendingSync = remaining);
  }

  Future<void> _startGeofence() async {
    await _geofenceService.start();
    _geofenceSub = _geofenceService.alerts.listen((alert) {
      if (!mounted) return;
      final isViolation = alert.eventType == 'violation';
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: const Color(0xFF0D0D18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: isViolation ? const Color(0xFFDC2626) : const Color(0xFFF59E0B)),
          ),
          title: Row(children: [
            Icon(isViolation ? Icons.warning_rounded : Icons.logout,
                color: isViolation ? const Color(0xFFDC2626) : const Color(0xFFF59E0B), size: 20),
            const SizedBox(width: 8),
            Text(isViolation ? 'Zone Violation' : 'Zone Exit',
                style: GoogleFonts.dmSans(color: const Color(0xFFC0C0D8), fontWeight: FontWeight.w700)),
          ]),
          content: Text(
            isViolation
                ? 'You have entered a restricted zone: ${alert.name}'
                : 'You have exited a permitted zone: ${alert.name}',
            style: GoogleFonts.dmSans(color: const Color(0xFF5A5A7A), fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('OK', style: GoogleFonts.dmSans(
                  color: isViolation ? const Color(0xFFDC2626) : const Color(0xFFF59E0B))),
            ),
          ],
        ),
      );
    });
  }

  void _updateClock() {
    setState(() => _clock = DateFormat('HH:mm:ss').format(DateTime.now()));
  }

  Future<void> _loadSession() async {
    final s = await AuthService().getSession();
    setState(() {
      _userName = s?['name'] ?? 'Officer';
      _clientName = s?['client'] ?? 'oSEC Control';
      _role = s?['role'] ?? '';
    });
  }

  Future<void> _logout() async {
    await ApiService().logout();
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _geofenceSub?.cancel();
    _geofenceService.stop();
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
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            _buildPanicButton(),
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
          if (_pendingSync > 0)
            GestureDetector(
              onTap: _syncOnStartup,
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1200),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF3A2800)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.sync, color: Color(0xFFF59E0B), size: 12),
                    const SizedBox(width: 4),
                    Text('$_pendingSync', style: GoogleFonts.dmSans(color: const Color(0xFFF59E0B), fontSize: 10, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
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
              icon: Icons.nfc,
              label: 'NFC\nPATROL',
              color: const Color(0xFFA78BFA),
              bgColor: const Color(0xFF100A1A),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PatrolRouteScreen(officerName: _userName))),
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
              icon: Icons.chat_bubble_outline,
              label: 'COMMS',
              color: const Color(0xFF14B8A6),
              bgColor: const Color(0xFF041412),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CommsScreen())),
            ),
            _actionCard(
              icon: Icons.article_outlined,
              label: 'POST\nORDERS',
              color: const Color(0xFF14B8A6),
              bgColor: const Color(0xFF041412),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PostOrdersScreen())),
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

  Widget _buildPanicButton() {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PanicScreen())),
      child: Container(
        width: double.infinity,
        height: 60,
        color: const Color(0xFF1A0000),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFFDC2626), shape: BoxShape.circle)),
            const SizedBox(width: 10),
            const Icon(Icons.warning_rounded, color: Color(0xFFDC2626), size: 20),
            const SizedBox(width: 8),
            Text('PANIC', style: GoogleFonts.dmSans(color: const Color(0xFFDC2626), fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 3)),
          ],
        ),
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
