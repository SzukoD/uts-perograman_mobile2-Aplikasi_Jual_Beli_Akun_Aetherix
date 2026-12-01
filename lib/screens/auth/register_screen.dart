import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/errors.dart';
import '../../core/theme.dart';
import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _store = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  String _role = 'buyer';
  bool _hide = true;
  bool _loading = false;

  @override
  void dispose() {
    for (final c in [_name, _store, _email, _phone, _pass, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final loggedIn = await context.read<AuthProvider>().register(
            email: _email.text,
            password: _pass.text,
            fullName: _name.text,
            phone: _phone.text,
            role: _role,
            storeName: _role == 'seller' ? _store.text : null,
          );
      if (!mounted) return;
      if (loggedIn) {
        context.go('/home');
      } else {
        showSnack(context,
            'Akun berhasil dibuat! Cek email kamu untuk verifikasi lalu login.');
        context.go('/login');
      }
    } catch (e) {
      if (mounted) showSnack(context, errMsg(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buat Akun')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Daftar sebagai:',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Row(children: [
                  _roleChip('buyer', 'Pembeli', Icons.shopping_bag_outlined),
                  const SizedBox(width: 12),
                  _roleChip('seller', 'Penjual', Icons.storefront_outlined),
                ]),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _name,
                  validator: Validators.name,
                  decoration: const InputDecoration(
                      labelText: 'Nama Lengkap',
                      prefixIcon: Icon(Icons.person_outline)),
                ),
                if (_role == 'seller') ...[
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _store,
                    validator: (v) => Validators.required(v, 'Nama toko'),
                    decoration: const InputDecoration(
                        labelText: 'Nama Toko',
                        prefixIcon: Icon(Icons.storefront)),
                  ),
                ],
                const SizedBox(height: 14),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                  decoration: const InputDecoration(
                      labelText: 'Email Aktif',
                      prefixIcon: Icon(Icons.mail_outline)),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  validator: Validators.phone,
                  decoration: const InputDecoration(
                      labelText: 'No. WhatsApp (08...)',
                      prefixIcon: Icon(Icons.phone_outlined)),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _pass,
                  obscureText: _hide,
                  validator: Validators.password,
                  decoration: InputDecoration(
                    labelText: 'Kata Sandi',
                    helperText: 'Minimal 8 karakter, kombinasi huruf & angka',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_hide ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _hide = !_hide),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _confirm,
                  obscureText: _hide,
                  validator: Validators.confirmPassword(() => _pass.text),
                  decoration: const InputDecoration(
                      labelText: 'Konfirmasi Kata Sandi',
                      prefixIcon: Icon(Icons.lock_outline)),
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                    label: 'Daftar Sekarang', loading: _loading, onPressed: _submit),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _roleChip(String value, String label, IconData icon) {
    final active = _role == value;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _role = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: active ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: active ? AppColors.primary : AppColors.outline),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: active ? Colors.white : AppColors.primary, size: 20),
            const SizedBox(width: 8),
            Text(label,
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: active ? Colors.white : AppColors.text)),
          ]),
        ),
      ),
    );
  }
}
