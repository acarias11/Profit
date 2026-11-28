import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';
import '../../data/providers/auth_providers.dart';

class AuthPage extends ConsumerStatefulWidget {
  const AuthPage({super.key});

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();

  bool _isLogin = true;
  bool _obscurePassword = true;
  bool _loading = false;
  String? _errorMsg;

  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  // ─── Acciones ─────────────────────────────────────────────────────────────

  Future<void> _signInWithGoogle() async {
    _setLoading(true);
    try {
      final cred = await ref.read(authServiceProvider).signInWithGoogle();
      if (cred?.user != null) {
        await ref.read(userRepositoryProvider).createUserIfNeeded(cred!.user!);
      }
    } catch (e) {
      _setError(_parseError(e));
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _submitForm() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _setLoading(true);
    try {
      UserCredential cred;
      final service = ref.read(authServiceProvider);
      if (_isLogin) {
        cred = await service.signInWithEmail(
          _emailCtrl.text,
          _passwordCtrl.text,
        );
      } else {
        cred = await service.createWithEmail(
          _emailCtrl.text,
          _passwordCtrl.text,
          _nameCtrl.text,
        );
      }
      if (cred.user != null) {
        await ref.read(userRepositoryProvider).createUserIfNeeded(cred.user!);
      }
    } on FirebaseAuthException catch (e) {
      _setError(_parseFirebaseError(e));
    } catch (e) {
      _setError('Error inesperado. Intenta de nuevo.');
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool v) => setState(() {
    _loading = v;
  });
  void _setError(String? msg) => setState(() {
    _errorMsg = msg;
  });

  void _toggleMode() {
    setState(() {
      _isLogin = !_isLogin;
      _errorMsg = null;
      _formKey.currentState?.reset();
    });
  }

  String _parseError(Object e) {
    if (e is FirebaseAuthException) return _parseFirebaseError(e);
    if (e is PlatformException) {
      return switch (e.code) {
        'network_error' =>
          'Sin conexión. Verifica tu internet e inténtalo de nuevo.',
        _ =>
          'Google no está configurado en Firebase. Activa Google en Authentication y registra las huellas SHA-1 y SHA-256 de Android.',
      };
    }
    return 'Error inesperado. Intenta de nuevo.';
  }

  String _parseFirebaseError(FirebaseAuthException e) {
    return switch (e.code) {
      'user-not-found' => 'No existe una cuenta con ese correo.',
      'wrong-password' => 'Contraseña incorrecta.',
      'invalid-credential' => 'Correo o contraseña incorrectos.',
      'email-already-in-use' => 'Ya existe una cuenta con ese correo.',
      'invalid-email' => 'El correo no es válido.',
      'weak-password' => 'La contraseña debe tener al menos 6 caracteres.',
      'network-request-failed' => 'Sin conexión. Verifica tu internet.',
      _ => e.message ?? 'Error de autenticación.',
    };
  }

  // ─── UI ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Glow decorativo arriba
          Positioned(
            top: -80,
            left: -60,
            right: -60,
            child: Container(
              height: 320,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    AppColors.income.withOpacity(0.09),
                    Colors.transparent,
                  ],
                  radius: 0.8,
                ),
              ),
            ),
          ),
          // Contenido
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    const SizedBox(height: 56),
                    _buildLogo(),
                    const SizedBox(height: 48),
                    _buildCard(),
                    const SizedBox(height: 24),
                    _buildToggle(),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: AppColors.income.withOpacity(0.1),
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.income.withOpacity(0.25),
              width: 1.5,
            ),
          ),
          child: Center(
            child: Text(
              'P',
              style: GoogleFonts.inter(
                color: AppColors.income,
                fontSize: 42,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Profit',
          style: GoogleFonts.inter(
            color: AppColors.textPrimary,
            fontSize: 34,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Tus finanzas, simplificadas.',
          style: GoogleFonts.inter(color: AppColors.textMuted, fontSize: 15),
        ),
      ],
    );
  }

  Widget _buildCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _isLogin ? 'Iniciar sesión' : 'Crear cuenta',
            style: GoogleFonts.inter(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 20),

          // Botón Google
          _GoogleButton(onTap: _loading ? null : _signInWithGoogle),
          const SizedBox(height: 16),

          // Divider
          Row(
            children: [
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'o',
                  style: GoogleFonts.inter(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
              ),
              const Expanded(child: Divider()),
            ],
          ),
          const SizedBox(height: 16),

          // Formulario
          Form(
            key: _formKey,
            child: Column(
              children: [
                if (!_isLogin) ...[
                  _buildField(
                    controller: _nameCtrl,
                    label: 'Nombre',
                    icon: Icons.person_outline,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Ingresa tu nombre'
                        : null,
                  ),
                  const SizedBox(height: 12),
                ],
                _buildField(
                  controller: _emailCtrl,
                  label: 'Correo electrónico',
                  icon: Icons.mail_outline,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty)
                      return 'Ingresa tu correo';
                    if (!v.contains('@')) return 'Correo no válido';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                _buildField(
                  controller: _passwordCtrl,
                  label: 'Contraseña',
                  icon: Icons.lock_outline,
                  obscureText: _obscurePassword,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppColors.textMuted,
                      size: 20,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Ingresa tu contraseña';
                    if (!_isLogin && v.length < 6) {
                      return 'Mínimo 6 caracteres';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),

          // Error message
          if (_errorMsg != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.expenseBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: AppColors.expense,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMsg!,
                      style: GoogleFonts.inter(
                        color: AppColors.expense,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 20),

          // Botón principal
          ElevatedButton(
            onPressed: _loading ? null : _submitForm,
            child: _loading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.background,
                    ),
                  )
                : Text(_isLogin ? 'Entrar' : 'Crear cuenta'),
          ),
        ],
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      style: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.textMuted, size: 20),
        suffixIcon: suffixIcon,
      ),
      validator: validator,
    );
  }

  Widget _buildToggle() {
    return GestureDetector(
      onTap: _loading ? null : _toggleMode,
      child: RichText(
        text: TextSpan(
          style: GoogleFonts.inter(color: AppColors.textMuted, fontSize: 14),
          children: [
            TextSpan(
              text: _isLogin ? '¿No tienes cuenta? ' : '¿Ya tienes cuenta? ',
            ),
            TextSpan(
              text: _isLogin ? 'Regístrate' : 'Inicia sesión',
              style: GoogleFonts.inter(
                color: AppColors.income,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Google Button ────────────────────────────────────────────────────────────

class _GoogleButton extends StatelessWidget {
  const _GoogleButton({this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Google "G" usando colores oficiales
            const _GoogleLogo(),
            const SizedBox(width: 10),
            Text(
              'Continuar con Google',
              style: GoogleFonts.inter(
                color: Colors.black87,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoogleLogo extends StatelessWidget {
  const _GoogleLogo();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);
    final r = w / 2;

    final colors = [
      const Color(0xFF4285F4),
      const Color(0xFFEA4335),
      const Color(0xFFFBBC05),
      const Color(0xFF34A853),
    ];

    // Dibuja el "G" simplificado como arcos de colores
    final sweeps = [90.0, 90.0, 90.0, 90.0];
    final starts = [-90.0, 0.0, 90.0, 180.0];

    for (var i = 0; i < 4; i++) {
      final paint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.18;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r * 0.78),
        starts[i] * (3.14159 / 180),
        sweeps[i] * (3.14159 / 180),
        false,
        paint,
      );
    }

    // Barra horizontal del "G"
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..strokeWidth = w * 0.18
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx, center.dy),
      Offset(center.dx + r * 0.78, center.dy),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
