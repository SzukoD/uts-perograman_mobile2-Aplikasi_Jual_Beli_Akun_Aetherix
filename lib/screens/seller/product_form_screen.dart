import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';
import '../../core/errors.dart';
import '../../core/theme.dart';
import '../../core/validators.dart';
import '../../models/product.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common.dart';

/// Form tambah / edit produk. Pop dengan nilai true jika data berubah.
class ProductFormScreen extends StatefulWidget {
  final Product? product;
  const ProductFormScreen({super.key, this.product});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _game;
  late final TextEditingController _price;
  late final TextEditingController _stock;
  late final TextEditingController _desc;
  late String _category;
  Uint8List? _imageBytes;
  String _imageName = 'image.jpg';
  bool _loading = false;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _title = TextEditingController(text: p?.title ?? '');
    _game = TextEditingController(text: p?.game ?? '');
    _price = TextEditingController(text: p?.price.toString() ?? '');
    _stock = TextEditingController(text: p?.stock.toString() ?? '1');
    _desc = TextEditingController(text: p?.description ?? '');
    _category = p?.category ?? 'akun';
  }

  @override
  void dispose() {
    for (final c in [_title, _game, _price, _stock, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final x = await ImagePicker().pickImage(
          source: ImageSource.gallery, maxWidth: 1080, imageQuality: 80);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (bytes.lengthInBytes > 2 * 1024 * 1024) {
        if (mounted)
          showSnack(context, 'Ukuran gambar maksimal 2MB', error: true);
        return;
      }
      setState(() {
        _imageBytes = bytes;
        _imageName = x.name;
      });
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal memilih gambar: $e', error: true);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final svc = SupabaseService.instance;
      String? imageUrl = widget.product?.imageUrl;
      if (_imageBytes != null) {
        imageUrl = await svc.uploadProductImage(_imageBytes!, _imageName);
      }
      final data = <String, dynamic>{
        'title': _title.text.trim(),
        'category': _category,
        'game': _game.text.trim(),
        'price': int.parse(_price.text.replaceAll('.', '').trim()),
        'stock': int.parse(_stock.text.trim()),
        'description': _desc.text.trim(),
        'image_url': imageUrl,
      };
      if (_isEdit) {
        await svc.updateProduct(widget.product!.id, data);
      } else {
        await svc.addProduct(data);
      }
      if (!mounted) return;
      showSnack(context,
          _isEdit ? 'Produk diperbarui' : 'Produk berhasil dipublikasikan');
      context.pop(true);
    } catch (e) {
      if (mounted) showSnack(context, errMsg(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Produk' : 'Tambah Produk')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            const Text('Foto Produk',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickImage,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 170,
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.outline)),
                child: _imageBytes != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.memory(_imageBytes!,
                            fit: BoxFit.cover, width: double.infinity))
                    : (widget.product?.imageUrl != null
                        ? ProductImage(
                            url: widget.product!.imageUrl,
                            height: 170,
                            width: double.infinity,
                            radius: 14)
                        : const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                                Icon(Icons.add_photo_alternate_outlined,
                                    size: 40, color: AppColors.primary),
                                SizedBox(height: 6),
                                Text('Ketuk untuk upload (maks 2MB)',
                                    style: TextStyle(color: AppColors.muted)),
                              ])),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              validator: Validators.title,
              decoration: const InputDecoration(
                  labelText: 'Nama Produk',
                  hintText: 'Contoh: Akun Genshin Impact AR 60'),
            ),
            const SizedBox(height: 14),
            const Text('Kategori',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, children: [
              for (final e in Product.categories.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: _category == e.key,
                  selectedColor: AppColors.primary,
                  showCheckmark: false,
                  labelStyle: TextStyle(
                      color:
                          _category == e.key ? Colors.white : AppColors.text),
                  onSelected: (_) => setState(() => _category = e.key),
                ),
            ]),
            const SizedBox(height: 14),
            TextFormField(
              controller: _game,
              validator: (v) => Validators.required(v, 'Nama game'),
              decoration: const InputDecoration(
                  labelText: 'Nama Game', hintText: 'Contoh: Mobile Legends'),
            ),
            const SizedBox(height: 14),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  controller: _price,
                  keyboardType: TextInputType.number,
                  validator: Validators.price,
                  decoration: const InputDecoration(
                      labelText: 'Harga (Rp)', prefixText: 'Rp '),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: _stock,
                  keyboardType: TextInputType.number,
                  validator: _isEdit
                      ? (v) {
                          final n = int.tryParse((v ?? '').trim());
                          if (n == null) return 'Harus angka';
                          if (n < 0) return 'Tidak boleh negatif';
                          return null;
                        }
                      : Validators.stock,
                  decoration: const InputDecoration(labelText: 'Stok'),
                ),
              ),
            ]),
            const SizedBox(height: 14),
            TextFormField(
              controller: _desc,
              maxLines: 5,
              validator: Validators.description,
              decoration: const InputDecoration(
                  labelText: 'Spesifikasi & Deskripsi',
                  alignLabelWithHint: true,
                  hintText:
                      'Jelaskan detail level, skin, atau durasi layanan...'),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
                label: _isEdit ? 'Simpan Perubahan' : 'Simpan & Publikasikan',
                loading: _loading,
                onPressed: _save),
          ]),
        ),
      ),
    );
  }
}
