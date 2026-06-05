import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../services/auth_service.dart';
import 'nfc_scan_screen.dart';

const _baseUrl = 'https://control.osecurityltd.com';

class PatrolRouteScreen extends StatefulWidget {
  final String officerName;
  const PatrolRouteScreen({super.key, required this.officerName});

  @override
  State<PatrolRouteScreen> createState() => _PatrolRouteScreenState();
}

class _PatrolRouteScreenState extends State<PatrolRouteScreen> {
  static const _bg = Color(0xFF0A0A0F);
  static const _panel = Color(0xFF0D0D18);
  static const _border = Color(0xFF1E1E2E);
  static const _text = Color(0xFFC0C0D8);
  static const _muted = Color(0xFF5A5A7A);
  static const _purple = Color(0xFFA78BFA);

  List<dynamic> _assigned = [];
  List<dynamic> _available = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRoutes();
  }

  Future<String> _token() async {
    final s = await AuthService().getSession();
    return s?['token'] ?? '';
  }

  Future<void> _loadRoutes() async {
    setState(() { _loading = true; _error = null; });
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/api/routes?officer=${Uri.encodeComponent(widget.officerName)}'),
        headers: {'Authorization': 'Bearer ${await _token()}'},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as List<dynamic>;
        setState(() {
          _assigned = data.where((r) => r['assigned_officer'] == widget.officerName).toList();
          _available = data.where((r) => r['assigned_officer'] != widget.officerName).toList();
          _loading = false;
        });
      } else {
        setState(() { _error = 'Failed to load routes (${res.statusCode})'; _loading = false; });
      }
    } catch (_) {
      setState(() { _error = 'Connection error'; _loading = false; });
    }
  }

  void _openCreateSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0D0D18),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => _CreateRouteSheet(
        officerName: widget.officerName,
        onCreated: _loadRoutes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _panel,
        foregroundColor: _text,
        title: Text('Patrol Routes', style: GoogleFonts.dmSans(color: _text, fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline, color: Color(0xFFA78BFA)),
            tooltip: 'Create route',
            onPressed: _openCreateSheet,
          ),
        ],
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Container(height: 1, color: _border)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFA78BFA)))
          : _error != null
              ? Center(child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, style: GoogleFonts.dmSans(color: _muted)),
                    const SizedBox(height: 12),
                    TextButton(onPressed: _loadRoutes, child: Text('Retry', style: GoogleFonts.dmSans(color: _purple))),
                  ],
                ))
              : RefreshIndicator(
                  onRefresh: _loadRoutes,
                  color: _purple,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (_assigned.isNotEmpty) ...[
                        _sectionHeader('ASSIGNED TO YOU'),
                        const SizedBox(height: 8),
                        ..._assigned.map((r) => _routeCard(r, assigned: true)),
                        const SizedBox(height: 20),
                      ],
                      if (_available.isNotEmpty) ...[
                        _sectionHeader('AVAILABLE ROUTES'),
                        const SizedBox(height: 8),
                        ..._available.map((r) => _routeCard(r, assigned: false)),
                      ],
                      if (_assigned.isEmpty && _available.isEmpty)
                        Center(child: Padding(
                          padding: const EdgeInsets.only(top: 60),
                          child: Column(
                            children: [
                              Text('No routes yet', style: GoogleFonts.dmSans(color: _muted, fontSize: 14)),
                              const SizedBox(height: 12),
                              TextButton.icon(
                                onPressed: _openCreateSheet,
                                icon: const Icon(Icons.add, color: Color(0xFFA78BFA), size: 16),
                                label: Text('Create first route', style: GoogleFonts.dmSans(color: _purple)),
                              ),
                            ],
                          ),
                        )),
                    ],
                  ),
                ),
    );
  }

  Widget _sectionHeader(String label) =>
      Text(label, style: GoogleFonts.dmSans(color: _muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.2));

  Widget _routeCard(dynamic route, {required bool assigned}) {
    final checkpointCount = route['checkpoint_count'] ?? 0;
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(
        builder: (_) => RouteDetailScreen(route: route, officerName: widget.officerName),
      )),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: assigned ? _purple.withOpacity(0.4) : _border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Flexible(child: Text(route['name'] ?? 'Unnamed',
                        style: GoogleFonts.dmSans(color: _text, fontWeight: FontWeight.w600, fontSize: 14))),
                    if (assigned) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: _purple.withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                        child: Text('ASSIGNED', style: GoogleFonts.dmSans(color: _purple, fontSize: 9, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ]),
                  const SizedBox(height: 4),
                  Text(route['site'] ?? '', style: GoogleFonts.dmSans(color: _muted, fontSize: 12)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('$checkpointCount', style: GoogleFonts.dmSans(color: _purple, fontSize: 20, fontWeight: FontWeight.w700)),
                Text('checkpoints', style: GoogleFonts.dmSans(color: _muted, fontSize: 10)),
              ],
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, color: Color(0xFF5A5A7A), size: 18),
          ],
        ),
      ),
    );
  }
}

// ── Create Route Sheet ────────────────────────────────────────────────────────

class _CreateRouteSheet extends StatefulWidget {
  final String officerName;
  final VoidCallback onCreated;
  const _CreateRouteSheet({required this.officerName, required this.onCreated});

  @override
  State<_CreateRouteSheet> createState() => _CreateRouteSheetState();
}

class _CreateRouteSheetState extends State<_CreateRouteSheet> {
  static const _border = Color(0xFF1E1E2E);
  static const _text = Color(0xFFC0C0D8);
  static const _muted = Color(0xFF5A5A7A);
  static const _purple = Color(0xFFA78BFA);
  static const _bg = Color(0xFF0A0A14);

  final _nameCtrl = TextEditingController();
  final _siteCtrl = TextEditingController(text: 'Paddington Square');
  final _officerCtrl = TextEditingController();
  final List<TextEditingController> _cpCtrls = [TextEditingController()];
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _officerCtrl.text = widget.officerName;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _siteCtrl.dispose();
    _officerCtrl.dispose();
    for (final c in _cpCtrls) c.dispose();
    super.dispose();
  }

  void _addCheckpoint() {
    setState(() => _cpCtrls.add(TextEditingController()));
  }

  void _removeCheckpoint(int i) {
    if (_cpCtrls.length <= 1) return;
    _cpCtrls[i].dispose();
    setState(() => _cpCtrls.removeAt(i));
  }

  void _moveUp(int i) {
    if (i == 0) return;
    setState(() {
      final tmp = _cpCtrls[i].text;
      _cpCtrls[i].text = _cpCtrls[i - 1].text;
      _cpCtrls[i - 1].text = tmp;
    });
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Route name is required');
      return;
    }
    final checkpoints = _cpCtrls.map((c) => c.text.trim()).where((s) => s.isNotEmpty).toList();
    if (checkpoints.isEmpty) {
      setState(() => _error = 'Add at least one checkpoint');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      final s = await AuthService().getSession();
      final token = s?['token'] ?? '';
      final res = await http.post(
        Uri.parse('$_baseUrl/api/routes'),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
        body: jsonEncode({
          'name': _nameCtrl.text.trim(),
          'site': _siteCtrl.text.trim(),
          'assigned_officer': _officerCtrl.text.trim().isEmpty ? null : _officerCtrl.text.trim(),
          'checkpoints': checkpoints.map((name) => {'name': name}).toList(),
        }),
      );
      if (res.statusCode == 200) {
        if (!mounted) return;
        Navigator.pop(context);
        widget.onCreated();
      } else {
        setState(() { _error = 'Server error (${res.statusCode})'; _saving = false; });
      }
    } catch (_) {
      setState(() { _error = 'Connection error'; _saving = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20, right: 20, top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text('New Patrol Route', style: GoogleFonts.dmSans(color: _text, fontWeight: FontWeight.w700, fontSize: 16)),
                const Spacer(),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Icon(Icons.close, color: Color(0xFF5A5A7A), size: 20),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _label('ROUTE NAME *'),
            const SizedBox(height: 6),
            _field(_nameCtrl, 'e.g. Night perimeter — Block A'),
            const SizedBox(height: 14),
            _label('SITE'),
            const SizedBox(height: 6),
            _field(_siteCtrl, 'Site name'),
            const SizedBox(height: 14),
            _label('ASSIGN TO OFFICER'),
            const SizedBox(height: 6),
            _field(_officerCtrl, 'Officer name (optional)'),
            const SizedBox(height: 20),
            Row(
              children: [
                Text('CHECKPOINTS', style: GoogleFonts.dmSans(color: _muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
                const Spacer(),
                GestureDetector(
                  onTap: _addCheckpoint,
                  child: Row(
                    children: [
                      const Icon(Icons.add, color: Color(0xFFA78BFA), size: 16),
                      const SizedBox(width: 4),
                      Text('Add', style: GoogleFonts.dmSans(color: _purple, fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...List.generate(_cpCtrls.length, (i) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 24, height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: _purple.withOpacity(0.1), shape: BoxShape.circle),
                    child: Text('${i + 1}', style: GoogleFonts.dmSans(color: _purple, fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _cpCtrls[i],
                      style: GoogleFonts.dmSans(color: _text, fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Checkpoint ${i + 1} name',
                        hintStyle: GoogleFonts.dmSans(color: const Color(0xFF3A3A5A), fontSize: 13),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        filled: true, fillColor: _bg,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _border)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _border)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _purple)),
                      ),
                    ),
                  ),
                  if (i > 0) ...[
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => _moveUp(i),
                      child: const Icon(Icons.arrow_upward, color: Color(0xFF5A5A7A), size: 18),
                    ),
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: () => _removeCheckpoint(i),
                      child: const Icon(Icons.remove_circle_outline, color: Color(0xFF5A5A7A), size: 18),
                    ),
                  ],
                ],
              ),
            )),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFF1A0808), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFF4A1A1A))),
                child: Text(_error!, style: GoogleFonts.dmSans(color: const Color(0xFFEF4444), fontSize: 12)),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity, height: 50,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _purple,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: _saving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                    : Text('Save Route', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _label(String t) => Text(t, style: GoogleFonts.dmSans(color: _muted, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.8));

  Widget _field(TextEditingController ctrl, String hint) => TextField(
    controller: ctrl,
    style: GoogleFonts.dmSans(color: _text, fontSize: 14),
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.dmSans(color: const Color(0xFF3A3A5A), fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      filled: true, fillColor: _bg,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _purple)),
    ),
  );
}

// ── Route Detail Screen ───────────────────────────────────────────────────────

class RouteDetailScreen extends StatefulWidget {
  final dynamic route;
  final String officerName;
  const RouteDetailScreen({super.key, required this.route, required this.officerName});

  @override
  State<RouteDetailScreen> createState() => _RouteDetailScreenState();
}

class _RouteDetailScreenState extends State<RouteDetailScreen> {
  static const _bg = Color(0xFF0A0A0F);
  static const _panel = Color(0xFF0D0D18);
  static const _border = Color(0xFF1E1E2E);
  static const _text = Color(0xFFC0C0D8);
  static const _muted = Color(0xFF5A5A7A);
  static const _purple = Color(0xFFA78BFA);
  static const _green = Color(0xFF22C55E);

  List<dynamic> _checkpoints = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCheckpoints();
  }

  Future<void> _loadCheckpoints() async {
    try {
      final s = await AuthService().getSession();
      final token = s?['token'] ?? '';
      final id = widget.route['id'];
      final res = await http.get(
        Uri.parse('$_baseUrl/api/routes/$id/checkpoints'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode == 200) {
        setState(() { _checkpoints = jsonDecode(res.body) as List<dynamic>; _loading = false; });
      } else {
        setState(() => _loading = false);
      }
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _panel,
        foregroundColor: _text,
        title: Text(widget.route['name'] ?? 'Route', style: GoogleFonts.dmSans(color: _text, fontWeight: FontWeight.w700)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Container(height: 1, color: _border)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFA78BFA)))
          : Column(
              children: [
                Expanded(
                  child: _checkpoints.isEmpty
                      ? Center(child: Text('No checkpoints', style: GoogleFonts.dmSans(color: _muted)))
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _checkpoints.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final cp = _checkpoints[i];
                            final done = (cp['completed_today'] ?? 0) > 0;
                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: _panel,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: done ? _green.withOpacity(0.3) : _border),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 28, height: 28,
                                    decoration: BoxDecoration(
                                      color: done ? _green.withOpacity(0.15) : _muted.withOpacity(0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: done
                                          ? const Icon(Icons.check, color: Color(0xFF22C55E), size: 16)
                                          : Text('${i + 1}', style: GoogleFonts.dmSans(color: _muted, fontSize: 11, fontWeight: FontWeight.w700)),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(cp['checkpoint_name'] ?? '', style: GoogleFonts.dmSans(color: _text, fontWeight: FontWeight.w600, fontSize: 13)),
                                        const SizedBox(height: 2),
                                        Text(
                                          [
                                            if ((cp['floor_level'] ?? '').toString().isNotEmpty) 'Floor ${cp['floor_level']}',
                                            if ((cp['nfc_tag_id'] ?? '').toString().isNotEmpty) 'Tag: ${cp['nfc_tag_id']}',
                                          ].join(' · '),
                                          style: GoogleFonts.dmSans(color: _muted, fontSize: 11),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(done ? 'DONE' : 'PENDING',
                                      style: GoogleFonts.dmSans(color: done ? _green : _muted, fontSize: 10, fontWeight: FontWeight.w700)),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(
                          builder: (_) => NfcScanScreen(officerName: widget.officerName, routeId: widget.route['id']?.toString() ?? ''),
                        )),
                        icon: const Icon(Icons.nfc, size: 20),
                        label: Text('Start Patrol', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 14)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _purple,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
