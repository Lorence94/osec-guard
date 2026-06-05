import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';

class PatrolLogScreen extends StatefulWidget {
  const PatrolLogScreen({super.key});

  @override
  State<PatrolLogScreen> createState() => _PatrolLogScreenState();
}

class _PatrolLogScreenState extends State<PatrolLogScreen> {
  static const _bg = Color(0xFF0A0A0F);
  static const _panel = Color(0xFF0D0D18);
  static const _border = Color(0xFF1E1E2E);
  static const _text = Color(0xFFC0C0D8);
  static const _muted = Color(0xFF5A5A7A);
  static const _red = Color(0xFFDC2626);
  static const _green = Color(0xFF22C55E);
  static const _amber = Color(0xFFF59E0B);

  List<dynamic> _logs = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final logs = await ApiService().getPatrolLog();
      setState(() { _logs = logs; _loading = false; });
    } catch (e) {
      setState(() { _error = 'Failed to load patrol log'; _loading = false; });
    }
  }

  String _formatTime(String? ts) {
    if (ts == null) return '—';
    try { return DateFormat('HH:mm').format(DateTime.parse(ts).toLocal()); }
    catch (_) { return ts; }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _panel, elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: _text), onPressed: () => Navigator.pop(context)),
        title: Text('Patrol Log', style: GoogleFonts.dmSans(color: _text, fontWeight: FontWeight.w700, fontSize: 16)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: _muted),
            onPressed: _load,
            tooltip: 'Refresh',
          ),
        ],
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Container(height: 1, color: _border)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: _red,
        backgroundColor: _panel,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFFDC2626), strokeWidth: 2));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Color(0xFF5A5A7A), size: 40),
            const SizedBox(height: 12),
            Text(_error!, style: GoogleFonts.dmSans(color: _muted, fontSize: 14)),
            const SizedBox(height: 16),
            TextButton(onPressed: _load, child: Text('Retry', style: GoogleFonts.dmSans(color: _red))),
          ],
        ),
      );
    }
    if (_logs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.list_alt_outlined, color: Color(0xFF5A5A7A), size: 40),
            const SizedBox(height: 12),
            Text('No patrol logs today', style: GoogleFonts.dmSans(color: _muted, fontSize: 14)),
            const SizedBox(height: 4),
            Text('Pull down to refresh', style: GoogleFonts.dmSans(color: const Color(0xFF3A3A5A), fontSize: 12)),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _logs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (ctx, i) {
        final log = _logs[i] as Map<String, dynamic>;
        final isAlert = log['status'] == 'Alert' || log['status'] == 'Blocked';
        final statusColor = isAlert ? _red : (log['status'] == 'Clear' ? _green : _amber);
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 8, height: 8, margin: const EdgeInsets.only(top: 5),
                decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      log['checkpoint'] as String? ?? 'Unknown checkpoint',
                      style: GoogleFonts.dmSans(color: _text, fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${log['officer'] ?? '—'} · ${log['site'] ?? ''}',
                      style: GoogleFonts.dmSans(color: _muted, fontSize: 12),
                    ),
                    if ((log['notes'] as String? ?? '').isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(log['notes'] as String, style: GoogleFonts.dmSans(color: _muted, fontSize: 12, fontStyle: FontStyle.italic)),
                    ],
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: statusColor.withOpacity(0.3)),
                    ),
                    child: Text(log['status'] as String? ?? '—', style: GoogleFonts.dmSans(color: statusColor, fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(height: 6),
                  Text(_formatTime(log['logged_at'] as String?), style: GoogleFonts.dmSans(color: _muted, fontSize: 11)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
