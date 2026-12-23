import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../app/themes/app_theme.dart';
import '../controllers/auth_controller.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final AuthController _authController = Get.find<AuthController>();

  late final TextEditingController _nameController;
  final _currentPassController = TextEditingController();
  final _newPassController = TextEditingController();
  final _confirmPassController = TextEditingController();

  bool _changePassword = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: _authController.userName.value,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _currentPassController.dispose();
    _newPassController.dispose();
    _confirmPassController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    setState(() => _isSaving = true);

    final err = await _authController.updateOwnProfile(
      name: _nameController.text,
      currentPassword: _changePassword ? _currentPassController.text : null,
      newPassword: _changePassword ? _newPassController.text : null,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppColors.danger, content: Text(err)),
      );
      return;
    }

    if (_changePassword) {
      _currentPassController.clear();
      _newPassController.clear();
      _confirmPassController.clear();
      setState(() => _changePassword = false);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: AppColors.success,
        content: Text('Profil berhasil diperbarui.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: AppColors.softHeaderGradient,
          ),
        ),
        title: const Text('Profil Pengguna'),
      ),
      body: Obx(() {
        final user = _authController.currentUser.value;
        if (user == null) {
          return const Center(child: Text('Sesi tidak ditemukan.'));
        }

        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: AppColors.cardShadow,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: AppColors.primaryRedSoft,
                          child: Icon(
                            user.isAdmin
                                ? Icons.admin_panel_settings_outlined
                                : Icons.badge_outlined,
                            color: AppColors.primaryRed,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.name,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user.email,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  _InfoTag(
                                    label: user.role.label,
                                    color: AppColors.primaryRed,
                                    bg: AppColors.primaryRedSoft,
                                  ),
                                  _InfoTag(
                                    label: user.isActive ? 'Aktif' : 'Nonaktif',
                                    color: AppColors.success,
                                    bg: AppColors.successSoft,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: AppColors.cardShadow,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Informasi Akun',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user.role.description,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _nameController,
                            decoration: const InputDecoration(
                              labelText: 'Nama Lengkap',
                              prefixIcon: Icon(Icons.person_outline, size: 20),
                            ),
                            validator: (v) {
                              if (v == null || v.trim().length < 2) {
                                return 'Nama minimal 2 karakter';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            initialValue: user.email,
                            readOnly: true,
                            decoration: const InputDecoration(
                              labelText: 'Email (Terkunci)',
                              prefixIcon: Icon(Icons.email_outlined, size: 20),
                              fillColor: AppColors.surfaceMuted,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            initialValue: user.role.label,
                            readOnly: true,
                            decoration: const InputDecoration(
                              labelText: 'Hak Akses / Role (Terkunci)',
                              prefixIcon: Icon(
                                Icons.verified_user_outlined,
                                size: 20,
                              ),
                              fillColor: AppColors.surfaceMuted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _changePassword,
                            activeThumbColor: AppColors.primaryRed,
                            title: const Text(
                              'Ganti Password',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            onChanged: (v) =>
                                setState(() => _changePassword = v),
                          ),
                          if (_changePassword) ...[
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _currentPassController,
                              obscureText: true,
                              decoration: const InputDecoration(
                                labelText: 'Password Saat Ini',
                                prefixIcon: Icon(Icons.lock_outline, size: 20),
                              ),
                              validator: (v) {
                                if (_changePassword &&
                                    (v == null || v.isEmpty)) {
                                  return 'Masukkan password saat ini';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _newPassController,
                              obscureText: true,
                              decoration: const InputDecoration(
                                labelText: 'Password Baru',
                                prefixIcon: Icon(Icons.lock_reset, size: 20),
                              ),
                              validator: (v) {
                                if (_changePassword &&
                                    (v == null || v.length < 6)) {
                                  return 'Password baru minimal 6 karakter';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _confirmPassController,
                              obscureText: true,
                              decoration: const InputDecoration(
                                labelText: 'Konfirmasi Password Baru',
                                prefixIcon: Icon(
                                  Icons.check_circle_outline,
                                  size: 20,
                                ),
                              ),
                              validator: (v) {
                                if (_changePassword &&
                                    v != _newPassController.text) {
                                  return 'Konfirmasi password tidak cocok';
                                }
                                return null;
                              },
                            ),
                          ],
                          const SizedBox(height: 18),
                          ElevatedButton(
                            onPressed: _isSaving ? null : _saveProfile,
                            child: Text(
                              _isSaving ? 'Menyimpan...' : 'Simpan Profil',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: _authController.logout,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.primaryRedBorder),
                      backgroundColor: AppColors.primaryRedSoft,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.logout_rounded, size: 19),
                    label: const Text('Keluar dari Aplikasi (Logout)'),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _InfoTag extends StatelessWidget {
  final String label;
  final Color color;
  final Color bg;

  const _InfoTag({
    required this.label,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
