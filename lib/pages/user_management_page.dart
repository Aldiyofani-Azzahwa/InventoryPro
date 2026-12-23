import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../app/themes/app_theme.dart';
import '../controllers/auth_controller.dart';
import '../models/user_model.dart';
import '../models/user_role.dart';

class UserManagementPage extends StatefulWidget {
  const UserManagementPage({super.key});

  @override
  State<UserManagementPage> createState() => _UserManagementPageState();
}

class _UserManagementPageState extends State<UserManagementPage> {
  final AuthController _authController = Get.find<AuthController>();
  String _searchQuery = '';
  String _statusFilter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _authController.loadUsers();
    });
  }

  Future<void> _openCreatePetugasDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _EmployeeFormDialog(),
    );
  }

  Future<void> _openEditUserDialog(UserModel user) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _EmployeeFormDialog(existingUser: user),
    );
  }

  Future<void> _toggleUserStatus(UserModel user) async {
    final targetActive = !user.isActive;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(targetActive ? 'Aktifkan Akun?' : 'Nonaktifkan Akun?'),
        content: Text(
          targetActive
              ? 'Akun "${user.name}" (${user.email}) akan dapat login kembali ke sistem.'
              : 'Akun "${user.name}" (${user.email}) tidak akan dapat login sampai diaktifkan kembali oleh Admin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: targetActive
                  ? AppColors.success
                  : AppColors.danger,
            ),
            child: Text(targetActive ? 'Aktifkan' : 'Nonaktifkan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final err = await _authController.setUserActiveStatus(
      userId: user.id,
      isActive: targetActive,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: err == null ? AppColors.success : AppColors.danger,
        content: Text(
          err ??
              (targetActive
                  ? 'Akun ${user.name} berhasil diaktifkan.'
                  : 'Akun ${user.name} berhasil dinonaktifkan.'),
        ),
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
        title: const Text('Manajemen Pengguna'),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: _authController.loadUsers,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: Obx(() {
        if (!_authController.isAdmin) return const SizedBox.shrink();
        return FloatingActionButton.extended(
          onPressed: _openCreatePetugasDialog,
          icon: const Icon(Icons.person_add_alt_1_rounded),
          label: const Text(
            'Tambah Petugas',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        );
      }),
      body: Obx(() {
        if (!_authController.isAdmin) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Akses ditolak. Hanya Admin Koperasi yang dapat mengelola akun pengguna.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.danger, fontSize: 14),
              ),
            ),
          );
        }

        if (_authController.isLoadingUsers.value) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primaryRed),
          );
        }

        final allUsers = _authController.managedUsers;
        final filtered = allUsers.where((u) {
          if (_statusFilter == 'active' && !u.isActive) return false;
          if (_statusFilter == 'inactive' && u.isActive) return false;
          if (_searchQuery.trim().isNotEmpty) {
            final q = _searchQuery.trim().toLowerCase();
            if (!u.name.toLowerCase().contains(q) &&
                !u.email.toLowerCase().contains(q)) {
              return false;
            }
          }
          return true;
        }).toList();

        final activeCount = allUsers.where((u) => u.isActive).length;
        final petugasCount = allUsers.where((u) => u.isPetugas).length;

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: _MiniSummaryTile(
                          label: 'Total Akun',
                          value: '${allUsers.length}',
                          color: AppColors.primaryRed,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MiniSummaryTile(
                          label: 'Akun Aktif',
                          value: '$activeCount',
                          color: AppColors.success,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MiniSummaryTile(
                          label: 'Petugas Gudang',
                          value: '$petugasCount',
                          color: AppColors.info,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    onChanged: (v) => setState(() => _searchQuery = v),
                    decoration: const InputDecoration(
                      hintText: 'Cari nama atau email pengguna...',
                      prefixIcon: Icon(
                        Icons.search,
                        color: AppColors.textMuted,
                        size: 20,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: Row(
                    children: [
                      _FilterPill(
                        label: 'Semua',
                        selected: _statusFilter == 'all',
                        onTap: () => setState(() => _statusFilter = 'all'),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label: 'Aktif',
                        selected: _statusFilter == 'active',
                        onTap: () => setState(() => _statusFilter = 'active'),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label: 'Nonaktif',
                        selected: _statusFilter == 'inactive',
                        onTap: () => setState(() => _statusFilter = 'inactive'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? const Center(
                          child: Text(
                            'Tidak ada akun pengguna yang cocok.',
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final user = filtered[index];
                            final isSelf =
                                _authController.currentUser.value?.id ==
                                user.id;
                            return _UserAccountCard(
                              user: user,
                              isSelf: isSelf,
                              onEdit: () => _openEditUserDialog(user),
                              onToggleActive: isSelf
                                  ? null
                                  : () => _toggleUserStatus(user),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class _MiniSummaryTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniSummaryTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppColors.cardShadow,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryRed : AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? AppColors.primaryRed : AppColors.borderStrong,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.textSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _UserAccountCard extends StatelessWidget {
  final UserModel user;
  final bool isSelf;
  final VoidCallback onEdit;
  final VoidCallback? onToggleActive;

  const _UserAccountCard({
    required this.user,
    required this.isSelf,
    required this.onEdit,
    required this.onToggleActive,
  });

  @override
  Widget build(BuildContext context) {
    final isAdminRole = user.role == UserRole.admin;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppColors.cardShadow,
        border: Border.all(
          color: user.isActive ? AppColors.border : AppColors.primaryRedBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: isAdminRole
                    ? AppColors.primaryRedSoft
                    : AppColors.surfaceMuted,
                child: Icon(
                  isAdminRole
                      ? Icons.admin_panel_settings_outlined
                      : Icons.badge_outlined,
                  color: isAdminRole
                      ? AppColors.primaryRed
                      : AppColors.textSecondary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            user.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                        if (isSelf) ...[
                          const SizedBox(width: 6),
                          const Text(
                            '(Anda)',
                            style: TextStyle(
                              color: AppColors.primaryRed,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _Badge(
                    label: user.role.label,
                    fg: isAdminRole ? AppColors.primaryRed : AppColors.info,
                    bg: isAdminRole
                        ? AppColors.primaryRedSoft
                        : AppColors.infoSoft,
                  ),
                  const SizedBox(height: 4),
                  _Badge(
                    label: user.isActive ? 'Aktif' : 'Nonaktif',
                    fg: user.isActive ? AppColors.success : AppColors.danger,
                    bg: user.isActive
                        ? AppColors.successSoft
                        : AppColors.dangerSoft,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Ubah Data'),
              ),
              if (onToggleActive != null) ...[
                const SizedBox(width: 6),
                TextButton.icon(
                  onPressed: onToggleActive,
                  style: TextButton.styleFrom(
                    foregroundColor: user.isActive
                        ? AppColors.danger
                        : AppColors.success,
                  ),
                  icon: Icon(
                    user.isActive
                        ? Icons.block_outlined
                        : Icons.check_circle_outline,
                    size: 16,
                  ),
                  label: Text(user.isActive ? 'Nonaktifkan' : 'Aktifkan'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color fg;
  final Color bg;

  const _Badge({required this.label, required this.fg, required this.bg});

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
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _EmployeeFormDialog extends StatefulWidget {
  final UserModel? existingUser;

  const _EmployeeFormDialog({this.existingUser});

  @override
  State<_EmployeeFormDialog> createState() => _EmployeeFormDialogState();
}

class _EmployeeFormDialogState extends State<_EmployeeFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final AuthController _authController = Get.find<AuthController>();

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePassword = true;
  bool _isSaving = false;

  bool get _isEdit => widget.existingUser != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.existingUser?.name ?? '',
    );
    _emailController = TextEditingController(
      text: widget.existingUser?.email ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    setState(() => _isSaving = true);

    String? error;
    if (_isEdit) {
      error = await _authController.updateUserAccount(
        userId: widget.existingUser!.id,
        name: _nameController.text,
        email: _emailController.text,
        newPassword: _passwordController.text.trim().isEmpty
            ? null
            : _passwordController.text.trim(),
      );
    } else {
      error = await _authController.createPetugasAccount(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppColors.danger, content: Text(error)),
      );
      return;
    }

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.success,
        content: Text(
          _isEdit
              ? 'Data akun pengguna berhasil diperbarui.'
              : 'Akun Petugas Gudang baru berhasil dibuat.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roleLabel = _isEdit
        ? widget.existingUser!.role.label
        : UserRole.petugas.label;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      _isEdit
                          ? Icons.manage_accounts_outlined
                          : Icons.person_add_alt_1_outlined,
                      color: AppColors.primaryRed,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _isEdit
                            ? 'Ubah Data Pengguna'
                            : 'Tambah Akun Petugas Gudang',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        color: AppColors.primaryRed,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Role akun: $roleLabel (ditetapkan oleh sistem)',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap',
                    hintText: 'Contoh: Budi Santoso',
                    prefixIcon: Icon(Icons.person_outline, size: 20),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().length < 2) {
                      return 'Nama lengkap minimal 2 karakter';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    hintText: 'petugas2@koperasi.id',
                    prefixIcon: Icon(Icons.email_outlined, size: 20),
                  ),
                  validator: (v) {
                    final clean = v?.trim() ?? '';
                    if (clean.isEmpty ||
                        !clean.contains('@') ||
                        !clean.contains('.')) {
                      return 'Masukkan format email yang valid';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: _isEdit
                        ? 'Password Baru (Opsional)'
                        : 'Password Awal',
                    hintText: _isEdit
                        ? 'Kosongkan jika tidak ingin mengganti'
                        : 'Minimal 6 karakter',
                    prefixIcon: const Icon(Icons.lock_outline, size: 20),
                    suffixIcon: IconButton(
                      onPressed: () => setState(
                        () => _obscurePassword = !_obscurePassword,
                      ),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 20,
                      ),
                    ),
                  ),
                  validator: (v) {
                    final val = v ?? '';
                    if (!_isEdit && val.length < 6) {
                      return 'Password minimal 6 karakter';
                    }
                    if (_isEdit && val.isNotEmpty && val.length < 6) {
                      return 'Password baru minimal 6 karakter';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _confirmController,
                  obscureText: _obscurePassword,
                  decoration: const InputDecoration(
                    labelText: 'Konfirmasi Password',
                    hintText: 'Ulangi password',
                    prefixIcon: Icon(Icons.lock_reset_outlined, size: 20),
                  ),
                  validator: (v) {
                    final pass = _passwordController.text;
                    if (pass.isNotEmpty && v != pass) {
                      return 'Konfirmasi password tidak cocok';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSaving
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _submit,
                        child: Text(
                          _isSaving
                              ? 'Menyimpan...'
                              : (_isEdit ? 'Simpan' : 'Buat Akun'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
