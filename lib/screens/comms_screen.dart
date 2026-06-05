import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../services/auth_service.dart';

class CommsScreen extends StatefulWidget {
  const CommsScreen({super.key});

  @override
  State<CommsScreen> createState() => _CommsScreenState();
}

class _CommsScreenState extends State<CommsScreen> with SingleTickerProviderStateMixin {
  static const _bg = Color(0xFF0A0A0F);
  static const _panel = Color(0xFF0D0D18);
  static const _border = Color(0xFF1E1E2E);
  static const _text = Color(0xFFC0C0D8);
  static const _muted = Color(0xFF5A5A7A);
  static const _teal = Color(0xFF14B8A6);

  late TabController _tabs;
  WebSocketChannel? _channel;
  StreamSubscription? _sub;

  String _officerName = '';
  String _role = '';
  int _clientId = 0;

  final List<Map<String, dynamic>> _groupMessages = [];
  final Map<String, List<Map<String, dynamic>>> _dmThreads = {};
  final List<String> _officers = [];
  String? _activeDm;

  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  bool _connected = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _initSession();
  }

  Future<void> _initSession() async {
    final s = await AuthService().getSession();
    setState(() {
      _officerName = s?['name'] ?? 'Officer';
      _role = s?['role'] ?? 'officer';
      _clientId = int.tryParse(s?['clientId'] ?? '0') ?? 0;
    });
    _connectWs();
  }

  void _connectWs() {
    try {
      _channel = WebSocketChannel.connect(Uri.parse('wss://comms.osecurityltd.com'));
      _sub = _channel!.stream.listen(
        _onMessage,
        onDone: () {
          setState(() => _connected = false);
          Future.delayed(const Duration(seconds: 5), _connectWs);
        },
        onError: (_) {
          setState(() => _connected = false);
          Future.delayed(const Duration(seconds: 5), _connectWs);
        },
      );
      _send({'type': 'auth', 'officer': _officerName, 'clientId': _clientId, 'role': _role});
      _send({'type': 'history', 'channel': 'group'});
      setState(() => _connected = true);
    } catch (_) {
      setState(() => _connected = false);
    }
  }

  void _send(Map<String, dynamic> msg) {
    _channel?.sink.add(jsonEncode(msg));
  }

  void _onMessage(dynamic raw) {
    try {
      final msg = jsonDecode(raw as String) as Map<String, dynamic>;
      setState(() {
        if (msg['type'] == 'history') {
          final msgs = (msg['messages'] as List<dynamic>?) ?? [];
          _groupMessages.addAll(msgs.cast<Map<String, dynamic>>());
        } else if (msg['type'] == 'message') {
          if (msg['channel'] == 'group') {
            _groupMessages.add(msg);
          } else {
            final peer = msg['from'] == _officerName ? (msg['to'] as String?) ?? '' : (msg['from'] as String?) ?? '';
            _dmThreads.putIfAbsent(peer, () => []).add(msg);
          }
        } else if (msg['type'] == 'officers') {
          _officers
            ..clear()
            ..addAll((msg['list'] as List<dynamic>? ?? []).cast<String>());
        }
      });
      _scrollToBottom();
    } catch (_) {}
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(_scrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  void _sendMessage() {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;
    if (_tabs.index == 0) {
      _send({'type': 'message', 'channel': 'group', 'from': _officerName, 'role': _role, 'body': text});
    } else if (_activeDm != null) {
      _send({'type': 'message', 'channel': 'direct', 'from': _officerName, 'to_name': _activeDm, 'role': _role, 'body': text});
      _dmThreads.putIfAbsent(_activeDm!, () => []).add({'from': _officerName, 'role': _role, 'body': text, 'time': _nowTime()});
    }
    _inputCtrl.clear();
    _scrollToBottom();
  }

  String _nowTime() {
    final n = DateTime.now();
    return '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _sub?.cancel();
    _channel?.sink.close();
    _tabs.dispose();
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _panel,
        foregroundColor: _text,
        elevation: 0,
        title: Row(children: [
          Text('Comms', style: GoogleFonts.dmSans(color: _text, fontWeight: FontWeight.w700)),
          const SizedBox(width: 10),
          Container(
            width: 7, height: 7,
            decoration: BoxDecoration(
              color: _connected ? _teal : const Color(0xFF5A5A7A),
              shape: BoxShape.circle,
            ),
          ),
        ]),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(49),
          child: Column(children: [
            Container(height: 1, color: _border),
            TabBar(
              controller: _tabs,
              indicatorColor: _teal,
              labelColor: _teal,
              unselectedLabelColor: _muted,
              labelStyle: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 13),
              unselectedLabelStyle: GoogleFonts.dmSans(fontSize: 13),
              tabs: const [Tab(text: 'Group'), Tab(text: 'Direct')],
            ),
          ]),
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [_buildGroup(), _buildDirect()],
      ),
    );
  }

  Widget _buildGroup() {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            controller: _scrollCtrl,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            itemCount: _groupMessages.length,
            itemBuilder: (_, i) => _messageBubble(_groupMessages[i]),
          ),
        ),
        _inputBar(),
      ],
    );
  }

  Widget _buildDirect() {
    if (_activeDm == null) {
      final allPeers = {..._officers, ..._dmThreads.keys}.where((o) => o != _officerName).toList();
      if (allPeers.isEmpty) {
        return Center(child: Text('No officers online', style: GoogleFonts.dmSans(color: _muted)));
      }
      return ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: allPeers.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) {
          final peer = allPeers[i];
          final thread = _dmThreads[peer] ?? [];
          final last = thread.isNotEmpty ? thread.last['body'] as String? : null;
          return ListTile(
            tileColor: _panel,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: _border)),
            leading: CircleAvatar(backgroundColor: _teal.withOpacity(0.2), child: Text(peer[0].toUpperCase(), style: GoogleFonts.dmSans(color: _teal, fontWeight: FontWeight.w700))),
            title: Text(peer, style: GoogleFonts.dmSans(color: _text, fontWeight: FontWeight.w600)),
            subtitle: last != null ? Text(last, style: GoogleFonts.dmSans(color: _muted, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis) : null,
            trailing: const Icon(Icons.chevron_right, color: Color(0xFF5A5A7A)),
            onTap: () => setState(() { _activeDm = peer; _send({'type': 'history', 'channel': 'direct'}); }),
          );
        },
      );
    }

    final thread = _dmThreads[_activeDm!] ?? [];
    return Column(
      children: [
        Container(
          color: _panel,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(children: [
            GestureDetector(
              onTap: () => setState(() => _activeDm = null),
              child: const Icon(Icons.arrow_back_ios, color: Color(0xFF5A5A7A), size: 16),
            ),
            const SizedBox(width: 10),
            Text(_activeDm!, style: GoogleFonts.dmSans(color: _text, fontWeight: FontWeight.w600)),
          ]),
        ),
        const Divider(height: 1, color: Color(0xFF1E1E2E)),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            itemCount: thread.length,
            itemBuilder: (_, i) => _messageBubble(thread[i]),
          ),
        ),
        _inputBar(),
      ],
    );
  }

  Widget _messageBubble(Map<String, dynamic> msg) {
    final isMe = msg['from'] == _officerName;
    final role = msg['role'] as String? ?? '';
    final time = msg['time'] as String? ?? '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isMe) ...[
            CircleAvatar(
              radius: 14,
              backgroundColor: _teal.withOpacity(0.15),
              child: Text((msg['from'] as String? ?? '?')[0].toUpperCase(), style: GoogleFonts.dmSans(color: _teal, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (!isMe)
                  Row(children: [
                    Text(msg['from'] as String? ?? '', style: GoogleFonts.dmSans(color: _text, fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 6),
                    if (role.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(color: _teal.withOpacity(0.15), borderRadius: BorderRadius.circular(4)),
                        child: Text(role.toUpperCase(), style: GoogleFonts.dmSans(color: _teal, fontSize: 9, fontWeight: FontWeight.w700)),
                      ),
                  ]),
                const SizedBox(height: 3),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isMe ? _teal.withOpacity(0.2) : _panel,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isMe ? _teal.withOpacity(0.3) : _border),
                  ),
                  child: Text(msg['body'] as String? ?? '', style: GoogleFonts.dmSans(color: _text, fontSize: 13)),
                ),
                if (time.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(time, style: GoogleFonts.dmSans(color: _muted, fontSize: 10)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _inputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: const BoxDecoration(
        color: Color(0xFF0D0D18),
        border: Border(top: BorderSide(color: Color(0xFF1E1E2E))),
      ),
      child: SafeArea(
        top: false,
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _inputCtrl,
              style: GoogleFonts.dmSans(color: _text, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Type a message…',
                hintStyle: GoogleFonts.dmSans(color: _muted, fontSize: 13),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: Color(0xFF1E1E2E)), borderRadius: BorderRadius.circular(24)),
                focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: Color(0xFF14B8A6)), borderRadius: BorderRadius.circular(24)),
                filled: true,
                fillColor: const Color(0xFF0A0A0F),
              ),
              onSubmitted: (_) => _sendMessage(),
              textInputAction: TextInputAction.send,
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _sendMessage,
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(color: _teal, shape: BoxShape.circle),
              child: const Icon(Icons.send, color: Colors.black, size: 18),
            ),
          ),
        ]),
      ),
    );
  }
}
