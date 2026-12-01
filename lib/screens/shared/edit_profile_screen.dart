import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/errors.dart';
import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _store;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final p = context.read<AuthProvider>().profile!;
    _name = TextEditingController(text: p.fullName);
    _phone = TextEditingController(text: p.phone ?? '');
    _store = TextEditingController(text: p.storeName ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _store.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    setState(() => _loading = true);
    try {
      await SupabaseService.instance.updateProfile(
        fullName: _name.text,
        phone: _phone.text,
        storeName: auth.isSeller ? _store.text : null,
      );
      await auth.reloadProfile();
      if (!mounted) return;
      showSnack(context, 'Profil berhasil diperbarui');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showSnack(context, errMsg(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSeller = context.watch<AuthProvider>().isSeller;
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profil')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          TextFormField(
            controller: _name,
            validator: Validators.name,
            decoration: const InputDecoration(
                labelText: 'Nama Lengkap', prefixIcon: Icon(Icons.person_outline)),
          ),
          if (isSeller) ...[
            const SizedBox(height: 14),
            TextFormField(
              controller: _store,
              validator: (v) => Validators.required(v, 'Nama toko'),
              decoration: const InputDecoration(
                  labelText: 'Nama Toko', prefixIcon: Icon(Icons.storefront)),
            ),
          ],
          const SizedBox(height: 14),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            validator: Validators.phone,
            decoration: const InputDecoration(
                labelText: 'No. WhatsApp', prefixIcon: Icon(Icons.phone_outlined)),
          ),
          const SizedBox(height: 24),
          PrimaryButton(label: 'Simpan', loading: _loading, onPressed: _save),
        ]),
      ),
    );
  }
}
