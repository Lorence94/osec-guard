import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:nfc_manager/nfc_manager.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../services/offline_store.dart';

enum _ScanState { scanning, resolving, confirm, success, error }

class NfcScanScreen extends StatefulWidget {
  final String officerName;
  final String routeId;
  const NfcScanScreen({super.key, required this.officerName, required this.routeId});

  @override
  State<NfcScanScreen> createState() => _NfcScanScreenState();
}

class _NfcScanScreenState extends State<NfcScanScreen> with SingleTickerProviderStateMixin {
  static const _bg = Color(0xFF070710);
  static const _purple = Color(0xFFA78BFA);
  static const _green = Color(0xFF22C55E);
  static const _red = Color(0xFFDC2626);
  static const _amber = Color(0xFFF59E0B);
  static const _text = Color(0xFFC0C0D8);
  static const _muted = Color(0xFF5A5A7A);

  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  _ScanState _state = _ScanState.scanning;
  String? _tagId;
  Map<String, dynamic>? _checkpoint;
  String? _errorMsg;
  String? _successTime;
  String? _successStatus;
  String? _refNumber;
  bool _nfcAvailable = true;
  bool _savedOffline = false;
  String? _photoPath;
  String? _photoUrl;
  bool _uploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.15).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    _startNfc();
  }

  Future<void> _startNfc() async {
    final available = await NfcManager.instance.isAvailable();
    if (!available) {
      setState(() => _nfcAvailable = false);
      return;
    }
    NfcManager.instance.startSession(onDiscovered: (NfcTag tag) async {
      final identifier = _extractIdentifier(tag);
      if (identifier != null) {
        await NfcManager.instance.stopSession();
        _resolveTag(identifier);
      }
    });
  }

  String? _extractIdentifier(NfcTag tag) {
    final ndef = tag.data['ndef'];
    if (ndef != null) {
      final id = ndef['identifier'] as List<dynamic>?;
      if (id != null) return id.map((b) => b.toRadixString(16).padLeft(2, '0')).join(':').toUpperCase();
    }
    final nfca = tag.data['nfca'];
    if (nfca != null) {
      final id = nfca['identifier'] as List<dynamic>?;
      if (id != null) return id.map((b) => b.toRadixString(16).padLeft(2, '0')).join(':').toUpperCase();
    }
    return null;
  }

  Future<void> _resolveTag(String tagId) async {
    setState(() { _tagId = tagId; _state = _ScanState.resolving; });
    try {
      final session = await AuthService().getSession();
      final token = session?['token'] ?? '';
      final res = await http.post(
        Uri.parse('https://control.osecurityltd.com/api/nfc/resolve'),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
        body: jsonEncode({'tagId': tagId}),
      );
      if (res.statusCode == 200) {
        setState(() { _checkpoint = jsonDecode(res.body); _state = _ScanState.confirm; });
      } else {
        setState(() { _errorMsg = 'Unknown checkpoint tag — use manual selection'; _state = _ScanState.error; });
      }
    } catch (_) {
      setState(() { _errorMsg = 'Connection error resolving tag'; _state = _ScanState.error; });
    }
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.camera, imageQuality: 70, maxWidth: 1280);
    if (picked == null) return;
    setState(() { _photoPath = picked.path; _uploadingPhoto = true; });
    final url = await ApiService().uploadPhoto(picked.path);
    setState(() { _photoUrl = url; _uploadingPhoto = false; });
  }

  Future<void> _complete(String status) async {
    final cp = _checkpoint!;
    final checkpointId = (cp['checkpoint_id'] ?? cp['id']) as int? ?? 0;
    final routeId = cp['route_id'] as int? ?? int.tryParse(widget.routeId) ?? 0;
    bool offline = false;
    try {
      final ok = await ApiService().completeCheckpoint(
        routeId,
        checkpointId,
        status,
        '',
        nfcScanned: true,
        photoUrl: _photoUrl,
      );
      if (!ok) throw Exception('API returned false');
    } catch (_) {
      await OfflineStore().queueEvent('checkpoint_complete', {
        'route_id': routeId,
        'checkpoint_id': checkpointId,
        'status': status,
        'nfc_scanned': true,
        'tag_id': _tagId,
        'photo_url': _photoUrl,
        'officer': widget.officerName,
      });
      offline = true;
    }
    final now = TimeOfDay.now();
    setState(() {
      _successTime = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      _successStatus = status;
      _refNumber = 'CP-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
      _savedOffline = offline;
      _state = _ScanState.success;
    });
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    NfcManager.instance.stopSession().catchError((_) {});
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        foregroundColor: _text,
        title: Text('NFC Scan', style: GoogleFonts.dmSans(color: _text, fontWeight: FontWeight.w700)),
        elevation: 0,
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    switch (_state) {
      case _ScanState.scanning:  return _buildScanning();
      case _ScanState.resolving: return _buildResolving();
      case _ScanState.confirm:   return _buildConfirm();
      case _ScanState.success:   return _buildSuccess();
      case _ScanState.error:     return _buildError();
    }
  }

  Widget _buildScanning() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Spacer(),
        if (!_nfcAvailable)
          Text('NFC not available on this device', style: GoogleFonts.dmSans(color: _muted, fontSize: 14))
        else ...[
          AnimatedBuilder(
            animation: _pulseAnim,
            builder: (_, child) => Transform.scale(scale: _pulseAnim.value, child: child),
            child: Container(
              width: 140, height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _purple.withOpacity(0.1),
                border: Border.all(color: _purple.withOpacity(0.4), width: 2),
              ),
              child: const Icon(Icons.nfc, color: Color(0xFFA78BFA), size: 64),
            ),
          ),
          const SizedBox(height: 32),
          Text('Hold phone to NFC tag', style: GoogleFonts.dmSans(color: _text, fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text('Scanning…', style: GoogleFonts.dmSans(color: _muted, fontSize: 13)),
        ],
        const Spacer(),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: TextButton.icon(
            onPressed: _showManualFallback,
            icon: const Icon(Icons.list_alt_outlined, size: 16, color: Color(0xFF5A5A7A)),
            label: Text("Can't scan? Select manually", style: GoogleFonts.dmSans(color: _muted, fontSize: 13)),
          ),
        ),
      ],
    );
  }

  Widget _buildResolving() {
    return Center(child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(color: Color(0xFFA78BFA)),
        const SizedBox(height: 20),
        Text('Resolving tag…', style: GoogleFonts.dmSans(color: _muted)),
      ],
    ));
  }

  Widget _buildConfirm() {
    final cp = _checkpoint!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(shape: BoxShape.circle, color: _purple.withOpacity(0.15)),
            child: const Icon(Icons.location_on, color: Color(0xFFA78BFA), size: 30),
          ),
          const SizedBox(height: 16),
          Text(cp['checkpoint_name'] ?? cp['name'] ?? 'Checkpoint',
              style: GoogleFonts.dmSans(color: _text, fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('Floor ${cp['floor_level'] ?? cp['floor'] ?? '?'} · ${cp['route_name'] ?? ''}',
              style: GoogleFonts.dmSans(color: _muted, fontSize: 13)),
          const SizedBox(height: 24),
          // Photo section
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0D0D18),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF1E1E2E)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('PHOTO EVIDENCE', style: GoogleFonts.dmSans(color: _muted, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1)),
                const SizedBox(height: 10),
                if (_photoPath != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(File(_photoPath!), height: 120, width: double.infinity, fit: BoxFit.cover),
                  ),
                  const SizedBox(height: 8),
                  if (_uploadingPhoto)
                    const Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFA78BFA))))
                  else
                    Text(_photoUrl != null ? 'Photo uploaded' : 'Upload failed',
                        style: GoogleFonts.dmSans(color: _photoUrl != null ? _green : _red, fontSize: 11)),
                ],
                if (_photoPath == null)
                  GestureDetector(
                    onTap: _pickPhoto,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFF2A2A4A), style: BorderStyle.solid),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.camera_alt_outlined, color: Color(0xFF5A5A7A), size: 18),
                          const SizedBox(width: 8),
                          Text('Add photo', style: GoogleFonts.dmSans(color: _muted, fontSize: 13)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _uploadingPhoto ? null : () => _complete('Clear'),
                icon: const Icon(Icons.check, size: 18),
                label: Text('Mark Clear', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 14)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF14532D),
                  foregroundColor: _green,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _uploadingPhoto ? null : () => _complete('Alert'),
                icon: const Icon(Icons.warning_amber, size: 18),
                label: Text('Alert', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 14)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF450A0A),
                  foregroundColor: _red,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildSuccess() {
    final isAlert = _successStatus == 'Alert';
    final statusColor = isAlert ? _amber : _green;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(shape: BoxShape.circle, color: statusColor.withOpacity(0.15)),
              child: Icon(isAlert ? Icons.warning_amber : Icons.check_circle_outline, color: statusColor, size: 44),
            ),
            const SizedBox(height: 20),
            Text('Checkpoint logged', style: GoogleFonts.dmSans(color: _text, fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: statusColor.withOpacity(0.4)),
              ),
              child: Text(isAlert ? 'ALERT RAISED' : 'ALL CLEAR',
                  style: GoogleFonts.dmSans(color: statusColor, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
            ),
            const SizedBox(height: 16),
            if (_successTime != null)
              Text(_successTime!, style: GoogleFonts.dmSans(color: _muted, fontSize: 13)),
            if (_refNumber != null) ...[
              const SizedBox(height: 4),
              Text('Ref: $_refNumber', style: GoogleFonts.dmSans(color: const Color(0xFF4A4A6A), fontSize: 11)),
            ],
            if (_savedOffline) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1200),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF3A2800)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, color: Color(0xFFF59E0B), size: 14),
                    const SizedBox(width: 6),
                    Text('Saved offline — will sync when connected',
                        style: GoogleFonts.dmSans(color: const Color(0xFFF59E0B), fontSize: 11)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            Text('Returning in 4 seconds…', style: GoogleFonts.dmSans(color: _muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Color(0xFFDC2626), size: 48),
            const SizedBox(height: 16),
            Text(_errorMsg ?? 'Error', style: GoogleFonts.dmSans(color: _text, fontSize: 15), textAlign: TextAlign.center),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: () => setState(() { _state = _ScanState.scanning; _startNfc(); }),
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E1E2E), foregroundColor: _text),
                  child: Text('Try Again', style: GoogleFonts.dmSans()),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _showManualFallback,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E1E2E), foregroundColor: _purple),
                  child: Text('Select manually', style: GoogleFonts.dmSans()),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showManualFallback() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0D0D18),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Enter Tag ID manually', style: GoogleFonts.dmSans(color: _text, fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 16),
            TextField(
              style: GoogleFonts.dmSans(color: _text),
              decoration: InputDecoration(
                hintText: 'e.g. AA:BB:CC:DD',
                hintStyle: GoogleFonts.dmSans(color: _muted),
                enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: Color(0xFF1E1E2E)), borderRadius: BorderRadius.circular(8)),
                focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: Color(0xFFA78BFA)), borderRadius: BorderRadius.circular(8)),
              ),
              onSubmitted: (val) {
                Navigator.pop(context);
                if (val.isNotEmpty) _resolveTag(val.toUpperCase());
              },
            ),
          ],
        ),
      ),
    );
  }
}
