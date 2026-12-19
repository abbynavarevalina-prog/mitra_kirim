import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api_service.dart';
import 'app_theme.dart';
import 'dataset_catalog.dart';
import 'merchant_data.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, this.initialView = 'login'});

  final String initialView;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _loginFormKey = GlobalKey<FormState>();
  final _forgotFormKey = GlobalKey<FormState>();
  final _resetPasswordFormKey = GlobalKey<FormState>();
  final _loginIdentifierController = TextEditingController();
  final _loginPasswordController = TextEditingController();
  final _nameController = TextEditingController();
  final _shopController = TextEditingController();
  final _registerIdentifierController = TextEditingController();
  final _registerPasswordController = TextEditingController();
  final _forgotIdentifierController = TextEditingController();
  final _forgotOtpController = TextEditingController();
  final _newPasswordController = TextEditingController();

  late String _view;
  String? _category;
  String? _province;
  bool _obscureLoginPassword = true;
  bool _obscureRegisterPassword = true;
  bool _obscureNewPassword = true;
  bool _rememberMe = true;
  bool _acceptedTerms = false;
  bool _isLoadingLogin = false;
  bool _isLoadingRegister = false;
  bool _otpError = false;
  int _forgotStep = 1;
  Map<String, dynamic>? _coverage;
  bool _checkingCoverage = false;
  Timer? _coverageDebounce;

  @override
  void initState() {
    super.initState();
    _view = widget.initialView;
  }

  @override
  void dispose() {
    _loginIdentifierController.dispose();
    _loginPasswordController.dispose();
    _nameController.dispose();
    _shopController.dispose();
    _registerIdentifierController.dispose();
    _registerPasswordController.dispose();
    _forgotIdentifierController.dispose();
    _forgotOtpController.dispose();
    _newPasswordController.dispose();
    _coverageDebounce?.cancel();
    super.dispose();
  }

  void _onCoverageFieldChanged() {
    _coverageDebounce?.cancel();
    _coverageDebounce = Timer(
      const Duration(milliseconds: 400),
      _checkCoverage,
    );
  }

  Future<void> _checkCoverage() async {
    final kategori = _category;
    final provinsi = _province;
    if (kategori == null || provinsi == null) {
      setState(() => _coverage = null);
      return;
    }
    setState(() => _checkingCoverage = true);
    try {
      final res = await ApiService.dataCoverage(kategori, provinsi);
      if (!mounted) return;
      setState(() {
        _coverage = res.statusCode == 200
            ? jsonDecode(res.body) as Map<String, dynamic>
            : null;
        _checkingCoverage = false;
      });
    } catch (_) {
      if (mounted) setState(() => _checkingCoverage = false);
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submitLogin() async {
    if (_isLoadingLogin) return;
    if (!(_loginFormKey.currentState?.validate() ?? false)) return;

    setState(() => _isLoadingLogin = true);
    try {
      final result = await ApiService.login(
        _loginIdentifierController.text.trim(),
        _loginPasswordController.text,
      );
      if (!mounted) return;
      if (result.ok) {
        await MerchantData.activateAccount(
          _loginIdentifierController.text.trim(),
          serverProfile: await ApiService.me(),
        );
        if (!mounted) return;
        Navigator.of(context).pushReplacementNamed('/home');
      } else {
        _snack(result.message);
      }
    } finally {
      if (mounted) setState(() => _isLoadingLogin = false);
    }
  }

  Future<void> _submitRegistration() async {
    if (_isLoadingRegister) return;
    String? error;
    if (_nameController.text.trim().isEmpty) {
      error = 'Nama lengkap wajib diisi';
    } else if (_shopController.text.trim().isEmpty) {
      error = 'Nama toko UMKM wajib diisi';
    } else if (_category == null) {
      error = 'Pilih kategori produk';
    } else if (_province == null) {
      error = 'Pilih provinsi asal toko';
    } else if (_registerIdentifierController.text.trim().isEmpty) {
      error = 'Email atau nomor HP wajib diisi';
    } else if (_registerPasswordController.text.length < 8) {
      error = 'Kata sandi minimal 8 karakter';
    } else if (!_acceptedTerms) {
      error = 'Setujui Syarat & Ketentuan terlebih dahulu';
    }
    if (error != null) {
      _snack(error);
      return;
    }

    setState(() => _isLoadingRegister = true);
    try {
      final result = await ApiService.register({
        'nama_lengkap': _nameController.text.trim(),
        'nama_toko': _shopController.text.trim(),
        'kategori_produk': _category,
        'provinsi_asal': _province,
        'email': _registerIdentifierController.text.trim(),
        'password': _registerPasswordController.text,
        'setuju': _acceptedTerms,
      });
      if (!mounted) return;
      if (result.ok) {
        await MerchantData.saveRegisteredProfile(
          MerchantProfile(
            fullName: _nameController.text.trim(),
            shopName: _shopController.text.trim(),
            email: _registerIdentifierController.text.trim(),
            category: _category!,
            province: _province!,
          ),
        );
        _snack('Registrasi berhasil! Silakan masuk.');
        _registerPasswordController.clear();
        setState(() {
          _acceptedTerms = false;
          _view = 'login';
        });
      } else {
        _snack(result.message);
      }
    } finally {
      if (mounted) setState(() => _isLoadingRegister = false);
    }
  }

  void _setView(String view) {
    setState(() => _view = view);
  }

  void _returnToLogin() {
    if (widget.initialView != 'login') {
      Navigator.of(context).pop();
      return;
    }
    _setView('login');
  }

  @override
  Widget build(BuildContext context) {
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 1024;
            final isCompact = constraints.maxHeight < 720;
            final isCenteredForgot = isDesktop && _view == 'forgot';
            final page = _buildCurrentView(
              isDesktop: isDesktop && !isCenteredForgot,
              isCompact: isCenteredForgot ? false : isCompact,
              isKeyboardOpen: isKeyboardOpen,
            );
            final content = Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 40 : 18,
                vertical: isKeyboardOpen
                    ? 4
                    : isCompact
                    ? 8
                    : (isDesktop ? 24 : 16),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isDesktop ? 1280 : 560),
                  child: isDesktop && !isCenteredForgot
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              flex: 5,
                              child: _DesktopAuthBrandPanel(
                                view: _view,
                                isCompact: isCompact,
                              ),
                            ),
                            const SizedBox(width: 48),
                            Expanded(
                              flex: 6,
                              child: Align(
                                alignment: Alignment.center,
                                child: Transform.translate(
                                  offset: _view == 'register' && isCompact
                                      ? const Offset(0, 56)
                                      : Offset.zero,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 620,
                                    ),
                                    child: _animatedPage(page),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: isDesktop ? 640 : 560,
                            ),
                            child: _animatedPage(page),
                          ),
                        ),
                ),
              ),
            );
            if (isKeyboardOpen ||
                (_view == 'forgot' && _forgotStep == 2 && _otpError)) {
              return SingleChildScrollView(child: content);
            }
            return content;
          },
        ),
      ),
    );
  }

  Widget _animatedPage(Widget page) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: KeyedSubtree(key: ValueKey(_view), child: page),
    );
  }

  Widget _buildCurrentView({
    required bool isDesktop,
    required bool isCompact,
    required bool isKeyboardOpen,
  }) {
    return switch (_view) {
      'register' => _buildRegister(isDesktop: isDesktop, isCompact: isCompact),
      'forgot' => _buildForgotPassword(
        isDesktop: isDesktop,
        isCompact: isCompact,
        isKeyboardOpen: isKeyboardOpen,
      ),
      _ => _buildLogin(isDesktop: isDesktop, isCompact: isCompact),
    };
  }

  Widget _buildLogin({required bool isDesktop, required bool isCompact}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!isDesktop && !isCompact) ...[
          _BrandBanner(
            subtitle: 'Kelola ongkir & jaga pelanggan setia.',
            compact: false,
          ),
          const SizedBox(height: 18),
        ],
        _AuthCard(
          child: Form(
            key: _loginFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Selamat Datang Kembali',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Masuk ke akun toko UMKM Anda',
                  style: TextStyle(color: AppColors.muted, fontSize: 13),
                ),
                const SizedBox(height: 18),
                _FormLabel(
                  label: 'Email atau Nomor HP',
                  child: TextFormField(
                    controller: _loginIdentifierController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      hintText: 'Masukkan email',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (value) =>
                        _required(value, 'Email atau nomor HP'),
                  ),
                ),
                const SizedBox(height: 14),
                _FormLabel(
                  label: 'Kata Sandi',
                  child: TextFormField(
                    controller: _loginPasswordController,
                    obscureText: _obscureLoginPassword,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      hintText: 'Masukkan kata sandi',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        tooltip: _obscureLoginPassword
                            ? 'Tampilkan kata sandi'
                            : 'Sembunyikan kata sandi',
                        onPressed: () => setState(
                          () => _obscureLoginPassword = !_obscureLoginPassword,
                        ),
                        icon: Icon(
                          _obscureLoginPassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: (value) => _required(value, 'Kata sandi'),
                    onFieldSubmitted: (_) => _submitLogin(),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Material(
                        color: Colors.transparent,
                        child: CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: const Text(
                            'Ingat saya',
                            style: TextStyle(fontSize: 12),
                          ),
                          value: _rememberMe,
                          onChanged: (value) =>
                              setState(() => _rememberMe = value ?? false),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          Navigator.of(context).pushNamed('/forgot-password'),
                      child: const Text(
                        'Lupa kata sandi?',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _PrimaryAuthButton(
                  label: 'Masuk',
                  icon: Icons.login,
                  isLoading: _isLoadingLogin,
                  onPressed: _submitLogin,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              'Belum punya akun? ',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pushNamed('/register'),
              child: const Text('Daftar sekarang'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRegister({required bool isDesktop, required bool isCompact}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PageHeader(
          title: 'Buat Akun Mitra',
          subtitle: 'Gratis untuk seluruh penjual UMKM',
          onBack: _returnToLogin,
        ),
        if (!isDesktop && !isCompact) ...[
          const SizedBox(height: 10),
          const _BrandBanner(
            subtitle: 'Pantau ongkir, subsidi aman & retensi pelanggan dalam 1 menit.',
            compact: true,
          ),
          const SizedBox(height: 10),
        ],
        _AuthCard(
          padding: EdgeInsets.all(isCompact ? 10 : 18),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compactTwoColumn = isCompact && constraints.maxWidth < 500;
              final twoColumn =
                  isDesktop || constraints.maxWidth >= 500 || compactTwoColumn;
              final gap = SizedBox(height: isCompact ? 5 : 11);
              final inputDecoration = InputDecoration(
                isDense: isCompact,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: isCompact ? 8 : 13,
                ),
              );

              Widget pair(Widget first, Widget second) {
                return Row(
                  children: [
                    Expanded(child: first),
                    SizedBox(width: isCompact ? 8 : 12),
                    Expanded(child: second),
                  ],
                );
              }

              final nameField = _FormLabel(
                label: 'Nama Lengkap',
                child: TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: inputDecoration.copyWith(
                    hintText: 'Masukkan nama lengkap',
                  ),
                ),
              );
              final shopField = _FormLabel(
                label: 'Nama Toko UMKM',
                child: TextFormField(
                  controller: _shopController,
                  textCapitalization: TextCapitalization.words,
                  decoration: inputDecoration.copyWith(
                    hintText: 'Masukkan nama toko UMKM',
                  ),
                ),
              );
              final categoryField = _FormLabel(
                label: 'Kategori Produk',
                child: DropdownButtonFormField<String>(
                  initialValue: _category,
                  hint: const Text(
                    'Pilih kategori',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  isExpanded: true,
                  decoration: inputDecoration,
                  items: DatasetCatalog.categories
                      .map(
                        (item) => DropdownMenuItem(
                          value: item,
                          child: Text(
                            item,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _category = value);
                      _onCoverageFieldChanged();
                    }
                  },
                ),
              );
              final provinceField = _FormLabel(
                label: 'Provinsi Asal',
                child: DropdownButtonFormField<String>(
                  initialValue: _province,
                  hint: const Text(
                    'Pilih provinsi',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  isExpanded: true,
                  decoration: inputDecoration,
                  items: DatasetCatalog.sellerProvinces
                      .map(
                        (item) => DropdownMenuItem(
                          value: item,
                          child: Text(
                            item,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _province = value);
                      _onCoverageFieldChanged();
                    }
                  },
                ),
              );
              final emailField = _FormLabel(
                label: 'Email atau Nomor HP',
                child: TextFormField(
                  controller: _registerIdentifierController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: inputDecoration.copyWith(
                    hintText: 'Masukkan email',
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                ),
              );
              final passwordField = _FormLabel(
                label: 'Kata Sandi',
                child: TextFormField(
                  controller: _registerPasswordController,
                  obscureText: _obscureRegisterPassword,
                  decoration: inputDecoration.copyWith(
                    hintText: 'Minimal 8 karakter',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: _obscureRegisterPassword
                          ? 'Tampilkan kata sandi'
                          : 'Sembunyikan kata sandi',
                      onPressed: () => setState(
                        () => _obscureRegisterPassword =
                            !_obscureRegisterPassword,
                      ),
                      icon: Icon(
                        _obscureRegisterPassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (twoColumn) pair(nameField, shopField) else nameField,
                  if (!twoColumn) gap,
                  if (!twoColumn) shopField,
                  gap,
                  if (twoColumn)
                    pair(categoryField, provinceField)
                  else
                    categoryField,
                  if (!twoColumn) gap,
                  if (!twoColumn) provinceField,
                  if (_checkingCoverage)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: LinearProgressIndicator(),
                    )
                  else if (_coverage != null &&
                      _coverage!['tersedia'] == false)
                    _CoverageWarning(coverage: _coverage!),
                  gap,
                  if (isDesktop)
                    pair(emailField, passwordField)
                  else ...[
                    emailField,
                    gap,
                    passwordField,
                  ],
                  SizedBox(height: isCompact ? 3 : 7),
                  Material(
                    color: Colors.transparent,
                    child: CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      visualDensity: VisualDensity.compact,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _acceptedTerms,
                      onChanged: (value) =>
                          setState(() => _acceptedTerms = value ?? false),
                      title: const Text(
                        'Saya menyetujui Syarat & Ketentuan serta Kebijakan Privasi Mitra Kirim.',
                        style: TextStyle(fontSize: 12, height: 1.3),
                      ),
                    ),
                  ),
                  SizedBox(height: isCompact ? 5 : 11),
                  _PrimaryAuthButton(
                    label: 'Daftar Sekarang',
                    icon: Icons.person_add_alt_1,
                    isLoading: _isLoadingRegister,
                    onPressed: _submitRegistration,
                  ),
                ],
              );
            },
          ),
        ),
        SizedBox(height: isCompact ? 4 : 10),
        Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Sudah punya akun? ',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
              TextButton(onPressed: _returnToLogin, child: const Text('Masuk')),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildForgotPassword({
    required bool isDesktop,
    required bool isCompact,
    required bool isKeyboardOpen,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PageHeader(
          title: 'Lupa Kata Sandi',
          subtitle: 'Atur ulang kata sandi akun Mitra Anda',
          onBack: _returnToLogin,
        ),
        if (!isDesktop && !isCompact && !isKeyboardOpen) ...[
          const SizedBox(height: 18),
          const _BrandBanner(
            subtitle: 'Kami bantu pulihkan akses toko UMKM Anda dengan aman.',
            compact: true,
            badge: 'Keamanan Akun',
          ),
          const SizedBox(height: 16),
        ],
        _AuthCard(
          padding: EdgeInsets.all(isCompact || isKeyboardOpen ? 12 : 18),
          child: _forgotStep == 1
              ? Form(
                  key: _forgotFormKey,
                  child: _buildForgotRequestStep(isCompact: isCompact),
                )
              : Form(
                  key: _resetPasswordFormKey,
                  child: _buildForgotResetStep(isCompact: isCompact),
                ),
        ),
        SizedBox(height: isCompact ? 6 : 14),
        Center(
          child: TextButton(
            onPressed: _returnToLogin,
            child: const Text('Masuk sekarang'),
          ),
        ),
      ],
    );
  }

  Widget _buildForgotRequestStep({required bool isCompact}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Kirim Kode Verifikasi',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        const Text(
          'Masukkan email atau nomor HP yang terdaftar di Mitra Kirim.',
          style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.45),
        ),
        SizedBox(height: isCompact ? 10 : 16),
        _FormLabel(
          label: 'Email atau Nomor HP Terdaftar',
          child: TextFormField(
            controller: _forgotIdentifierController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              hintText: 'Masukkan email terdaftar',
              prefixIcon: Icon(Icons.mail_outline),
            ),
            validator: (value) => _required(value, 'Email atau nomor HP'),
          ),
        ),
        SizedBox(height: isCompact ? 8 : 10),
        const Text(
          'Kode OTP akan dikirim otomatis ke kontak yang dimasukkan.',
          style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.4),
        ),
        SizedBox(height: isCompact ? 10 : 18),
        _PrimaryAuthButton(
          label: 'Kirim Kode OTP',
          icon: Icons.send_outlined,
          onPressed: _requestResetCode,
        ),
      ],
    );
  }

  Widget _buildForgotResetStep({required bool isCompact}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.all(isCompact ? 9 : 12),
          decoration: BoxDecoration(
            color: AppColors.mint,
            border: Border.all(color: AppColors.teal.withValues(alpha: .3)),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pratinjau kode verifikasi',
                      style: TextStyle(
                        color: AppColors.teal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Kode tidak dikirim sungguhan. Sambungkan backend untuk mengirim OTP.',
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => setState(() {
                  _forgotStep = 1;
                  _otpError = false;
                }),
                child: const Text('Ubah'),
              ),
            ],
          ),
        ),
        SizedBox(height: isCompact ? 8 : 16),
        _FormLabel(
          label: 'Kode Verifikasi (4 Digit)',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _forgotOtpController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 4,
                textAlign: TextAlign.center,
                decoration: const InputDecoration(
                  hintText: '1234',
                  counterText: '',
                  helperText: 'Kode demo untuk uji coba: 1234',
                ),
                onChanged: (_) {
                  if (_otpError) setState(() => _otpError = false);
                },
              ),
              if (_otpError) ...[
                const SizedBox(height: 4),
                const Text(
                  'Kode belum sesuai. Masukkan 1234 untuk uji coba.',
                  style: TextStyle(color: AppColors.orange, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: isCompact ? 8 : 14),
        _FormLabel(
          label: 'Kata Sandi Baru',
          child: TextFormField(
            controller: _newPasswordController,
            obscureText: _obscureNewPassword,
            decoration: InputDecoration(
              hintText: 'Minimal 8 karakter',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                tooltip: _obscureNewPassword
                    ? 'Tampilkan kata sandi baru'
                    : 'Sembunyikan kata sandi baru',
                onPressed: () =>
                    setState(() => _obscureNewPassword = !_obscureNewPassword),
                icon: Icon(
                  _obscureNewPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.length < 8) {
                return 'Kata sandi baru minimal 8 karakter';
              }
              return null;
            },
          ),
        ),
        SizedBox(height: isCompact ? 10 : 18),
        _PrimaryAuthButton(
          label: 'Simpan Kata Sandi Baru',
          icon: Icons.check_circle_outline,
          onPressed: _saveNewPassword,
        ),
      ],
    );
  }

  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label wajib diisi';
    return null;
  }

  void _requestResetCode() {
    if (_forgotFormKey.currentState?.validate() ?? false) {
      setState(() => _forgotStep = 2);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Pratinjau saja: OTP tidak dikirim. Hubungkan FastAPI untuk mengirim kode nyata.',
            ),
          ),
        );
    }
  }

  void _saveNewPassword() {
    if (_resetPasswordFormKey.currentState?.validate() ?? false) {
      if (_forgotOtpController.text.trim() != '1234') {
        setState(() => _otpError = true);
        return;
      }
      setState(() => _otpError = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Kata sandi belum diubah. Hubungkan endpoint reset FastAPI terlebih dahulu.',
            ),
          ),
        );
    }
  }
}

class _DesktopAuthBrandPanel extends StatelessWidget {
  const _DesktopAuthBrandPanel({required this.view, required this.isCompact});

  final String view;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final (badge, headline, description) = switch (view) {
      'register' => (
        'MITRA BARU',
        'Satu langkah untuk kelola toko lebih baik.',
        'Pantau ongkir, subsidi aman, dan retensi pelanggan dari satu tempat.',
      ),
      'forgot' => (
        'AKUN AMAN',
        'Akses akunmu bisa dipulihkan.',
        'Kami bantu menjaga akun toko tetap aman dan mudah diakses kembali.',
      ),
      _ => (
        'PENDAMPING UMKM',
        'Usaha tumbuh, pengiriman tetap terkendali.',
        'Kelola ongkir dan jaga pelanggan setia bersama Mitra Kirim.',
      ),
    };

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 610),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          gradient: const LinearGradient(
            colors: [AppColors.darkTeal, AppColors.teal],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.darkTeal.withValues(alpha: .18),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: Stack(
            children: [
              Positioned(
                top: -105,
                right: -85,
                child: _DecorativeCircle(
                  size: 290,
                  color: Colors.white.withValues(alpha: .055),
                ),
              ),
              Positioned(
                bottom: 60,
                right: -90,
                child: _DecorativeCircle(
                  size: 230,
                  color: Colors.white.withValues(alpha: .045),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(isCompact ? 24 : 38),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.local_shipping_rounded,
                            color: AppColors.teal,
                            size: 25,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Mitra Kirim',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Teman tumbuh UMKM Indonesia',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: isCompact ? 24 : 54),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .14),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: .17),
                            ),
                          ),
                          child: Text(
                            badge,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                        SizedBox(height: isCompact ? 12 : 18),
                        Text(
                          headline,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isCompact ? 32 : 38,
                            height: 1.12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.5,
                          ),
                        ),
                        SizedBox(height: isCompact ? 8 : 14),
                        Text(
                          description,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .82),
                            fontSize: isCompact ? 13 : 15,
                            height: isCompact ? 1.4 : 1.6,
                          ),
                        ),
                        SizedBox(height: isCompact ? 16 : 28),
                        Container(
                          width: 148,
                          height: isCompact ? 88 : 118,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .1),
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: .17),
                            ),
                          ),
                          child: Icon(
                            Icons.inventory_2_rounded,
                            color: Colors.white,
                            size: isCompact ? 48 : 62,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: isCompact ? 18 : 42),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _BrandBenefit(
                          icon: Icons.insights_rounded,
                          label: 'Pantau performa toko dengan mudah',
                        ),
                        SizedBox(height: isCompact ? 8 : 14),
                        _BrandBenefit(
                          icon: Icons.verified_user_outlined,
                          label: 'Data akun dan toko tetap terlindungi',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DecorativeCircle extends StatelessWidget {
  const _DecorativeCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _BrandBenefit extends StatelessWidget {
  const _BrandBenefit({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Colors.white.withValues(alpha: .9), size: 19),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: .85),
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}

class _BrandBanner extends StatelessWidget {
  const _BrandBanner({
    required this.subtitle,
    required this.compact,
    this.badge = 'Pendamping UMKM',
  });

  final String subtitle;
  final bool compact;
  final String badge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 14 : 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [AppColors.teal, AppColors.darkTeal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.darkTeal.withValues(alpha: .14),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
                const SizedBox(height: 7),
                if (!compact)
                  const Text(
                    'Mitra Kirim',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .9),
                    fontSize: compact ? 12 : 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: compact ? 54 : 68,
            height: compact ? 54 : 68,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .14),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: .25)),
            ),
            child: Icon(
              compact ? Icons.storefront_rounded : Icons.local_shipping_rounded,
              color: Colors.white,
              size: compact ? 28 : 34,
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthCard extends StatelessWidget {
  const _AuthCard({
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.line),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: .04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _FormLabel extends StatelessWidget {
  const _FormLabel({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6, left: 2),
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
        child,
      ],
    );
  }
}

class _PrimaryAuthButton extends StatelessWidget {
  const _PrimaryAuthButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: isLoading ? null : onPressed,
        icon: isLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Icon(icon, size: 18),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.teal,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
      ),
    );
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader({
    required this.title,
    required this.subtitle,
    required this.onBack,
  });

  final String title;
  final String subtitle;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton.filledTonal(
          onPressed: onBack,
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back),
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppColors.ink,
            side: const BorderSide(color: AppColors.line),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CoverageWarning extends StatelessWidget {
  const _CoverageWarning({required this.coverage});

  final Map<String, dynamic> coverage;

  @override
  Widget build(BuildContext context) {
    final totalKategori = coverage['total_kategori'];
    final totalProvinsi = coverage['total_provinsi'];

    final String pesan;
    if (totalKategori is num && totalKategori == 0) {
      pesan =
          'Kategori produk ini belum punya data transaksi sama sekali di dataset.';
    } else if (totalProvinsi is num && totalProvinsi == 0) {
      pesan =
          'Provinsi ini belum punya data transaksi sama sekali di dataset.';
    } else {
      pesan =
          'Belum ada transaksi untuk kombinasi kategori & provinsi ini. '
          'Setelah daftar, yang ditampilkan adalah data provinsi secara umum.';
    }

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.orange.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.orange.withValues(alpha: .35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.orange,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              pesan,
              style: const TextStyle(fontSize: 11, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
