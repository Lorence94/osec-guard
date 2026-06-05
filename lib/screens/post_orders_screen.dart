import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';

class PostOrdersScreen extends StatefulWidget {
  const PostOrdersScreen({super.key});

  @override
  State<PostOrdersScreen> createState() => _PostOrdersScreenState();
}

class _PostOrdersScreenState extends State<PostOrdersScreen> {
  static const _bg = Color(0xFF0A0A0F);
  static const _panel = Color(0xFF0D0D18);
  static const _border = Color(0xFF1E1E2E);
  static const _text = Color(0xFFC0C0D8);
  static const _muted = Color(0xFF5A5A7A);
  static const _teal = Color(0xFF14B8A6);
  static const _red = Color(0xFFDC2626);
  static const _amber = Color(0xFFF59E0B);
  static const _blue = Color(0xFF4F8EF7);

  List<dynamic> _allOrders = [];
  String _filter = 'All';
  bool _loading = true;
  String? _error;
  final Set<int> _expanded = {};

  static const _filters = ['All', 'Critical', 'Emergency', 'High', 'Normal'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final orders = await ApiService().getPostOrders();
      setState(() { _allOrders = orders; _loading = false; });
    } catch (_) {
      setState(() { _error = 'Failed to load post orders'; _loading = false; });
    }
  }

  List<dynamic> get _filtered =>
      _filter == 'All' ? _allOrders : _allOrders.where((o) => (o['priority'] as String? ?? '') == _filter).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _panel,
        foregroundColor: _text,
        title: Text('Post Orders', style: GoogleFonts.dmSans(color: _text, fontWeight: FontWeight.w700)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _border),
        ),
      ),
      body: Column(
        children: [
          _buildFilters(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: _panel,
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: _filters.map((f) {
          final active = f == _filter;
          return Padding(
            padding: const EdgeInsets.only(right: 8, top: 8, bottom: 8),
            child: GestureDetector(
              onTap: () => setState(() => _filter = f),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: active ? _teal.withOpacity(0.15) : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: active ? _teal : _border),
                ),
                child: Text(
                  f,
                  style: GoogleFonts.dmSans(
                    color: active ? _teal : _muted,
                    fontSize: 12,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF14B8A6)));
    }
    if (_error != null) {
      return Center(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_error!, style: GoogleFonts.dmSans(color: _muted)),
          const SizedBox(height: 12),
          TextButton(onPressed: _load, child: Text('Retry', style: GoogleFonts.dmSans(color: _teal))),
        ],
      ));
    }
    final orders = _filtered;
    if (orders.isEmpty) {
      return Center(
        child: Text('No post orders for this site', style: GoogleFonts.dmSans(color: _muted, fontSize: 13)),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      color: _teal,
      child: ListView.separated(
        padding: const EdgeInsets.all(14),
        itemCount: orders.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) => _orderCard(orders[i], i),
      ),
    );
  }

  Widget _orderCard(dynamic order, int index) {
    final priority = order['priority'] as String? ?? 'Normal';
    final category = order['category'] as String? ?? '';
    final title = order['title'] as String? ?? '';
    final content = order['content'] as String? ?? '';
    final isExpanded = _expanded.contains(index);

    Color priorityColor;
    switch (priority) {
      case 'Critical':
      case 'Emergency':
        priorityColor = _red;
      case 'High':
        priorityColor = _amber;
      default:
        priorityColor = _muted;
    }

    return GestureDetector(
      onTap: () => setState(() => isExpanded ? _expanded.remove(index) : _expanded.add(index)),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: (priority == 'Critical' || priority == 'Emergency') ? _red.withOpacity(0.3) : _border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              _badge(priority, priorityColor),
              if (category.isNotEmpty) ...[
                const SizedBox(width: 6),
                _badge(category, _blue),
              ],
              const Spacer(),
              Icon(isExpanded ? Icons.expand_less : Icons.expand_more, color: _muted, size: 18),
            ]),
            const SizedBox(height: 10),
            Text(title, style: GoogleFonts.dmSans(color: _text, fontWeight: FontWeight.w600, fontSize: 14)),
            if (content.isNotEmpty) ...[
              const SizedBox(height: 6),
              AnimatedCrossFade(
                firstChild: Text(
                  content.length > 80 ? '${content.substring(0, 80)}…' : content,
                  style: GoogleFonts.dmSans(color: _muted, fontSize: 12, height: 1.5),
                ),
                secondChild: Text(
                  content,
                  style: GoogleFonts.dmSans(color: _muted, fontSize: 12, height: 1.5),
                ),
                crossFadeState: isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 200),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _badge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label.toUpperCase(),
        style: GoogleFonts.dmSans(color: color, fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
  }
}
