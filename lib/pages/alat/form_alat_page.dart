import 'package:flutter/material.dart';

import '../../database/alat_dao.dart';
import '../../models/alat.dart';
import '../../theme/app_theme.dart';

/// Halaman Form Tambah Alat Laboratorium.
class FormAlatPage extends StatefulWidget {
  const FormAlatPage({super.key, this.dao = const AlatDao()});

  final AlatDao dao;

  @override
  State<FormAlatPage> createState() => _FormAlatPageState();
}

class _FormAlatPageState extends State<FormAlatPage> {
  static const List<String> _daftarKondisi = <String>['Baik', 'Rusak'];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _kodeController = TextEditingController();
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _kategoriController = TextEditingController();
  final TextEditingController _stokController = TextEditingController();

  String _kondisi = 'Baik';
  bool _isSaving = false;

  @override
  void dispose() {
    _kodeController.dispose();
    _namaController.dispose();
    _kategoriController.dispose();
    _stokController.dispose();
    super.dispose();
  }

  String? _validateRequired(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi.';
    }
    return null;
  }

  String? _validateStok(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Jumlah stok wajib diisi.';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return 'Jumlah stok harus berupa bilangan bulat yang valid.';
    }
    if (parsed < 0) {
      return 'Jumlah stok tidak boleh kurang dari 0.';
    }
    return null;
  }

  String _formatErrorMessage(Object error) {
    if (error is StateError && error.message.trim().isNotEmpty) {
      return error.message;
    }
    return 'Gagal menyimpan data alat. Silakan coba lagi.';
  }

  Future<void> _handleSubmit() async {
    if (_isSaving) return;

    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final alatBaru = Alat(
      kode: _kodeController.text.trim().toUpperCase(),
      nama: _namaController.text.trim(),
      kategori: _kategoriController.text.trim(),
      stok: int.parse(_stokController.text.trim()),
      kondisi: _kondisi,
    );

    try {
      await widget.dao.insertAlat(alatBaru);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(_formatErrorMessage(error)),
            backgroundColor: AppTheme.dangerColor,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Alat')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextFormField(
                  controller: _kodeController,
                  enabled: !_isSaving,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Kode Alat',
                    hintText: 'Contoh: ALT-001',
                    prefixIcon: Icon(Icons.qr_code_2_outlined),
                  ),
                  validator: (String? value) =>
                      _validateRequired(value, 'Kode alat'),
                ),
                const SizedBox(height: AppTheme.spacingLg),
                TextFormField(
                  controller: _namaController,
                  enabled: !_isSaving,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nama Alat',
                    hintText: 'Contoh: Mikroskop Binokuler',
                    prefixIcon: Icon(Icons.biotech_outlined),
                  ),
                  validator: (String? value) =>
                      _validateRequired(value, 'Nama alat'),
                ),
                const SizedBox(height: AppTheme.spacingLg),
                TextFormField(
                  controller: _kategoriController,
                  enabled: !_isSaving,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Kategori',
                    hintText: 'Contoh: Optik / Elektronika',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  validator: (String? value) =>
                      _validateRequired(value, 'Kategori'),
                ),
                const SizedBox(height: AppTheme.spacingLg),
                TextFormField(
                  controller: _stokController,
                  enabled: !_isSaving,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Jumlah Stok',
                    hintText: 'Contoh: 5 (0 diperbolehkan)',
                    prefixIcon: Icon(Icons.inventory_2_outlined),
                  ),
                  validator: _validateStok,
                ),
                const SizedBox(height: AppTheme.spacingLg),
                DropdownButtonFormField<String>(
                  initialValue: _kondisi,
                  decoration: const InputDecoration(
                    labelText: 'Kondisi',
                    prefixIcon: Icon(Icons.verified_outlined),
                  ),
                  items: _daftarKondisi
                      .map(
                        (String item) => DropdownMenuItem<String>(
                          value: item,
                          child: Text(item),
                        ),
                      )
                      .toList(),
                  onChanged: _isSaving
                      ? null
                      : (String? value) {
                          if (value == null) return;
                          setState(() {
                            _kondisi = value;
                          });
                        },
                  validator: (String? value) {
                    if (value == null || !_daftarKondisi.contains(value)) {
                      return 'Kondisi alat wajib dipilih.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppTheme.spacingLg * 1.5),
                FilledButton.icon(
                  onPressed: _isSaving ? null : _handleSubmit,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_isSaving ? 'Menyimpan...' : 'Simpan Alat'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
