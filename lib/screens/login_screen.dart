import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  String _error = '';

  static const _bg = Color(0xFF0A0A0F);
  static const _panel = Color(0xFF0D0D18);
  static const _border = Color(0xFF1E1E2E);
  static const _text = Color(0xFFC0C0D8);
  static const _muted = Color(0xFF5A5A7A);
  static const _red = Color(0xFFDC2626);

  Future<void> _signIn() async {
    if (_emailCtrl.text.isEmpty || _passCtrl.text.isEmpty) {
      setState(() => _error = 'Enter email and password');
      return;
    }
    setState(() { _loading = true; _error = ''; });
    try {
      final result = await ApiService.login(_emailCtrl.text.trim(), _passCtrl.text);
      if (result['success'] == true) {
        final data = result['data'] as Map<String, dynamic>;
        final user = data['user'] as Map<String, dynamic>;
        await AuthService.saveSession(
          cookie: result['cookie'] as String,
          userName: user['name'] as String? ?? '',
          role: user['role'] as String? ?? '',
          clientName: user['client'] as String? ?? '',
        );
        if (!mounted) return;
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
      } else {
        setState(() => _error = result['error'] as String? ?? 'Login failed');
      }
    } catch (e) {
      setState(() => _error = 'Connection error. Check your network.');
    }
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 24),
                  // Logo
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 10, height: 10,
                        decoration: const BoxDecoration(color: _red, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 10),
                      const Icon(Icons.shield, color: _red, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        'oSEC GUARD',
                        style: GoogleFonts.dmSans(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2.0,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Mobile patrol platform',
                    style: GoogleFonts.dmSans(color: _muted, fontSize: 12),
                  ),
                  const SizedBox(height: 40),
                  // Card
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: _panel,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Sign in', style: GoogleFonts.dmSans(color: _text, fontSize: 18, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text('Authorised personnel only', style: GoogleFonts.dmSans(color: _muted, fontSize: 12)),
                        const SizedBox(height: 24),
                        _label('EMAIL'),
                        const SizedBox(height: 6),
                        _inputField(controller: _emailCtrl, hint: 'you@client.com', type: TextInputType.emailAddress),
                        const SizedBox(height: 16),
                        _label('PASSWORD'),
                        const SizedBox(height: 6),
                        _inputField(controller: _passCtrl, hint: '••••••••', obscure: true),
                        if (_error.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A0808),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFF4A1A1A)),
                            ),
                            child: Text(_error, style: GoogleFonts.dmSans(color: const Color(0xFFEF4444), fontSize: 13)),
                          ),
                        ],
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _loading ? null : _signIn,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _loading ? const Color(0xFF1A1A2A) : _red,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                            ),
                            child: _loading
                                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : Text('Sign in', style: GoogleFonts.dmSans(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text('Secured by oSecurity Ltd', style: GoogleFonts.dmSans(color: const Color(0xFF2A2A4A), fontSize: 11)),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Text(
    text,
    style: GoogleFonts.dmSans(color: _muted, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.8),
  );

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    bool obscure = false,
    TextInputType type = TextInputType.text,
  }) => TextField(
    controller: controller,
    obscureText: obscure,
    keyboardType: type,
    style: GoogleFonts.dmSans(color: _text, fontSize: 14),
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.dmSans(color: const Color(0xFF3A3A5A), fontSize: 14),
      filled: true,
      fillColor: const Color(0xFF0A0A14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _red)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
  );
}
