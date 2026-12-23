import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../app/routes/app_routes.dart';
import '../app/themes/app_theme.dart';
import '../controllers/auth_controller.dart';
import '../widgets/kopdes_illustration.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final AuthController _authController = Get.find<AuthController>();

  late final AnimationController _entranceController;
  late final AnimationController _shakeController;
  late final AnimationController _bgAmbientController;

  late final Animation<double> _heroFade;
  late final Animation<Offset> _heroSlide;
  late final Animation<double> _headerFade;
  late final Animation<Offset> _headerSlide;
  late final Animation<double> _fieldsFade;
  late final Animation<Offset> _fieldsSlide;
  late final Animation<double> _ctaFade;
  late final Animation<Offset> _ctaSlide;

  bool _obscurePassword = true;
  bool _isPressed = false;
  bool _loginSuccess = false;
  String? _inlineError;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
    );
    _bgAmbientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );

    _heroFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
    );
    _heroSlide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.60, curve: Curves.easeOutCubic),
      ),
    );

    _headerFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.15, 0.65, curve: Curves.easeOut),
    );
    _headerSlide = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.15, 0.70, curve: Curves.easeOutCubic),
      ),
    );

    _fieldsFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.30, 0.80, curve: Curves.easeOut),
    );
    _fieldsSlide = Tween<Offset>(
      begin: const Offset(0, 0.16),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.30, 0.85, curve: Curves.easeOutCubic),
      ),
    );

    _ctaFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.48, 1.0, curve: Curves.easeOut),
    );
    _ctaSlide = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.48, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _entranceController.forward();
    if (!isRunningInWidgetTest()) {
      _bgAmbientController.repeat(reverse: true);
    }

    _emailFocus.addListener(() => setState(() {}));
    _passwordFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _shakeController.dispose();
    _bgAmbientController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _triggerErrorShake(String? errorMessage) {
    setState(() => _inlineError = errorMessage);
    _shakeController.forward(from: 0);
  }

  Future<void> _submit() async {
    if (_loginSuccess || _authController.isLoading.value) return;
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      _triggerErrorShake('Periksa kembali email dan password Anda.');
      return;
    }

    setState(() => _inlineError = null);

    final err = await _authController.login(
      _emailController.text,
      _passwordController.text,
      autoNavigate: false,
    );

    if (!mounted) return;

    if (err != null) {
      _triggerErrorShake(err);
      return;
    }

    // Efek sukses login sebelum berpindah ke Dashboard Gudang
    setState(() => _loginSuccess = true);
    await Future<void>.delayed(const Duration(milliseconds: 620));
    if (!mounted) return;

    final user = _authController.currentUser.value;
    if (!Get.testMode) {
      Get.offAllNamed(AppRoutes.inventory);
      if (user != null) {
        _authController.showLoginSuccessSnackbar(user);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Latar belakang gradien Merah Putih dengan ornamen bergerak lembut
          _AnimatedLoginBackdrop(controller: _bgAmbientController),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 860;
                return Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: isWide ? 28 : 16,
                      vertical: isWide ? 28 : 20,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: isWide ? 940 : 450,
                      ),
                      child: AnimatedBuilder(
                        animation: _shakeController,
                        builder: (context, child) {
                          final progress = _shakeController.value;
                          final offsetX =
                              math.sin(progress * math.pi * 5) *
                              (1 - progress) *
                              11.0;
                          return Transform.translate(
                            offset: Offset(offsetX, 0),
                            child: child,
                          );
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: AppColors.elevatedShadow,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: isWide
                              ? IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(
                                        flex: 11,
                                        child: _buildDesktopHeroPanel(),
                                      ),
                                      Expanded(
                                        flex: 10,
                                        child: _buildLoginFormPanel(
                                          isWide: true,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _buildMobileHeroBanner(),
                                    _buildLoginFormPanel(isWide: false),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          // Overlay transisi sukses login yang halus
          IgnorePointer(
            ignoring: !_loginSuccess,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeOut,
              opacity: _loginSuccess ? 1.0 : 0.0,
              child: Container(
                color: AppColors.primaryRedDark.withValues(alpha: 0.88),
                child: Center(
                  child: AnimatedScale(
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOutBack,
                    scale: _loginSuccess ? 1.0 : 0.82,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 78,
                          height: 78,
                          decoration: BoxDecoration(
                            color: AppColors.success,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.success.withValues(
                                  alpha: 0.45,
                                ),
                                blurRadius: 24,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 44,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Selamat Datang di Kopdes!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Membuka sistem gudang sembako...',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopHeroPanel() {
    return FadeTransition(
      opacity: _heroFade,
      child: SlideTransition(
        position: _heroSlide,
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF991B1B),
                Color(0xFFB91C1C),
                Color(0xFFDC2626),
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.flag_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Kopdes Merah Putih',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Expanded(
                child: KopdesIllustrationBanner(
                  height: 290,
                  borderRadius: BorderRadius.all(Radius.circular(18)),
                  badgeText: 'Warga Menuju Kopdes',
                  headline: 'Bersama Membangun Desa',
                  subtitle:
                      'Warga datang berbelanja sembako dengan ketersediaan stok yang selalu terpantau rapi.',
                ),
              ),
              const SizedBox(height: 16),
              const Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _HeroFeatureChip(
                    icon: Icons.qr_code_2_rounded,
                    label: 'Kode Otomatis per Kategori',
                  ),
                  _HeroFeatureChip(
                    icon: Icons.camera_alt_outlined,
                    label: 'Bukti Foto Gudang',
                  ),
                  _HeroFeatureChip(
                    icon: Icons.notifications_active_outlined,
                    label: 'Notifikasi Stok Menipis',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileHeroBanner() {
    return FadeTransition(
      opacity: _heroFade,
      child: SlideTransition(
        position: _heroSlide,
        child: const KopdesIllustrationBanner(
          height: 205,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          badgeText: 'Warga Menuju Kopdes',
          headline: 'Bersama Membangun Ekonomi Desa',
          subtitle:
              'Kelola stok sembako koperasi secara cepat, rapi, dan transparan.',
        ),
      ),
    );
  }

  Widget _buildLoginFormPanel({required bool isWide}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        isWide ? 32 : 22,
        isWide ? 30 : 22,
        isWide ? 32 : 22,
        isWide ? 28 : 22,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FadeTransition(
              opacity: _headerFade,
              child: SlideTransition(
                position: _headerSlide,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGradient,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primaryRed.withValues(
                                  alpha: 0.30,
                                ),
                                blurRadius: 12,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.inventory_2_rounded,
                            color: Colors.white,
                            size: 25,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'InventoryPro',
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              Text(
                                'Koperasi Desa Merah Putih',
                                style: TextStyle(
                                  color: AppColors.primaryRed,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Divider(height: 1, color: AppColors.border),
                    const SizedBox(height: 18),
                    const Text(
                      'Masuk ke Sistem Gudang',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Gunakan email dan password akun Admin atau Petugas Gudang Anda.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Pesan error animasi saat login gagal
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: _inlineError == null
                  ? const SizedBox(height: 18)
                  : Container(
                      margin: const EdgeInsets.only(top: 14, bottom: 14),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.dangerSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.primaryRedBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.danger,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _inlineError!,
                              style: const TextStyle(
                                color: AppColors.primaryRedDark,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            FadeTransition(
              opacity: _fieldsFade,
              child: SlideTransition(
                position: _fieldsSlide,
                child: Column(
                  children: [
                    _FocusGlowWrapper(
                      focused: _emailFocus.hasFocus,
                      child: TextFormField(
                        controller: _emailController,
                        focusNode: _emailFocus,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) {
                          if (_inlineError != null) {
                            setState(() => _inlineError = null);
                          }
                        },
                        decoration: InputDecoration(
                          labelText: 'Email',
                          hintText: 'nama@koperasi.id',
                          prefixIcon: Icon(
                            Icons.email_outlined,
                            color: _emailFocus.hasFocus
                                ? AppColors.primaryRed
                                : AppColors.textSecondary,
                            size: 20,
                          ),
                        ),
                        validator: (v) {
                          final clean = v?.trim() ?? '';
                          if (clean.isEmpty ||
                              !clean.contains('@') ||
                              !clean.contains('.')) {
                            return 'Masukkan alamat email yang valid';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    _FocusGlowWrapper(
                      focused: _passwordFocus.hasFocus,
                      child: TextFormField(
                        controller: _passwordController,
                        focusNode: _passwordFocus,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        onChanged: (_) {
                          if (_inlineError != null) {
                            setState(() => _inlineError = null);
                          }
                        },
                        decoration: InputDecoration(
                          labelText: 'Password',
                          hintText: 'Masukkan password',
                          prefixIcon: Icon(
                            Icons.lock_outline_rounded,
                            color: _passwordFocus.hasFocus
                                ? AppColors.primaryRed
                                : AppColors.textSecondary,
                            size: 20,
                          ),
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? 'Tampilkan password'
                                : 'Sembunyikan password',
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 180),
                              child: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                key: ValueKey(_obscurePassword),
                                color: AppColors.textMuted,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.length < 6) {
                            return 'Password minimal 6 karakter';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            FadeTransition(
              opacity: _ctaFade,
              child: SlideTransition(
                position: _ctaSlide,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Obx(() {
                      final loading = _authController.isLoading.value;
                      return GestureDetector(
                        onTapDown: (_) => setState(() => _isPressed = true),
                        onTapUp: (_) => setState(() => _isPressed = false),
                        onTapCancel: () => setState(() => _isPressed = false),
                        child: AnimatedScale(
                          scale: _isPressed ? 0.97 : 1.0,
                          duration: const Duration(milliseconds: 120),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 280),
                            height: 50,
                            decoration: BoxDecoration(
                              gradient: _loginSuccess
                                  ? const LinearGradient(
                                      colors: [
                                        Color(0xFF16A34A),
                                        AppColors.success,
                                      ],
                                    )
                                  : AppColors.primaryGradient,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: (_loginSuccess
                                          ? AppColors.success
                                          : AppColors.primaryRed)
                                      .withValues(alpha: 0.34),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: (loading || _loginSuccess)
                                    ? null
                                    : _submit,
                                child: Center(
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 240),
                                    child: _loginSuccess
                                        ? const Row(
                                            key: ValueKey('success'),
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.check_circle_rounded,
                                                color: Colors.white,
                                                size: 20,
                                              ),
                                              SizedBox(width: 8),
                                              Text(
                                                'Berhasil Masuk!',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ],
                                          )
                                        : loading
                                        ? const SizedBox(
                                            key: ValueKey('loading'),
                                            height: 22,
                                            width: 22,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.4,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Row(
                                            key: ValueKey('idle'),
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                'Masuk',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: 0.2,
                                                ),
                                              ),
                                              SizedBox(width: 8),
                                              Icon(
                                                Icons.arrow_forward_rounded,
                                                color: Colors.white,
                                                size: 19,
                                              ),
                                            ],
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primaryRedSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.primaryRedBorder),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.verified_user_outlined,
                            color: AppColors.primaryRed,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Pendaftaran akun Petugas Gudang dilakukan oleh Admin melalui menu Manajemen Pengguna. Hak akses ditetapkan secara otomatis dari sistem.',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11.8,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FocusGlowWrapper extends StatelessWidget {
  final bool focused;
  final Widget child;

  const _FocusGlowWrapper({required this.focused, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: focused
            ? [
                BoxShadow(
                  color: AppColors.primaryRed.withValues(alpha: 0.14),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : const [],
      ),
      child: child,
    );
  }
}

class _HeroFeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeroFeatureChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedLoginBackdrop extends StatelessWidget {
  final AnimationController controller;

  const _AnimatedLoginBackdrop({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Dasar gradien hangat Merah-Putih
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFFF5F5),
                Color(0xFFF8F9FC),
                Color(0xFFFEF2F2),
              ],
            ),
          ),
        ),
        // Lingkaran dekoratif bergerak perlahan di sudut kiri atas
        AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final t = controller.value;
            return Positioned(
              top: -90 + (t * 18),
              left: -70 + (t * 14),
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.primaryRed.withValues(alpha: 0.16),
                      AppColors.primaryRed.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        // Lingkaran dekoratif hangat di kanan bawah
        AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final t = controller.value;
            return Positioned(
              bottom: -100 + ((1 - t) * 20),
              right: -70 + (t * 12),
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.warmGold.withValues(alpha: 0.14),
                      AppColors.warmGold.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
