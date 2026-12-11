import 'package:flutter/material.dart';

import '../../database/peminjam_dao.dart';
import '../../models/peminjam.dart';
import '../../theme/app_theme.dart';

/// Halaman Form Tambah dan Ubah Peminjam Laboratorium.
class FormPeminjamPage extends StatefulWidget {
  const FormPeminjamPage({
    super.key,
    this.peminjam,
    this.dao = const PeminjamDao(),
  });

  final Peminjam? peminjam;
  final PeminjamDao dao;

  @override
  State<FormPeminjamPage> createState() => _FormPeminjamPageState();
}

class _FormPeminjamPageState extends State<FormPeminjamPage> {
  static final RegExp _digitsOnlyPattern = RegExp(r'^[0-9]+$');

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nimController = TextEditingController();
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _prodiController = TextEditingController();
  final TextEditingController _noHpController = TextEditingController();

  bool _isSaving = false;
  bool _hasSubmitted = false;

  bool get _isEdit => widget.peminjam != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.peminjam;
    if (initial != null) {
      _nimController.text = initial.nim;
      _namaController.text = initial.nama;
      _prodiController.text = initial.prodi;
      _noHpController.text = initial.noHp;
    }
  }

  @override
  void dispose() {
    _nimController.dispose();
    _namaController.dispose();
    _prodiController.dispose();
    _noHpController.dispose();
    super.dispose();
  }

  String? _validateRequired(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi.';
    }
    return null;
  }

  String? _validateNim(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'NIM wajib diisi.';
    }
    if (!_digitsOnlyPattern.hasMatch(trimmed)) {
      return 'NIM harus berupa angka tanpa huruf atau simbol.';
    }
    return null;
  }

  String? _validateNoHp(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nomor HP wajib diisi.';
    }
    if (!_digitsOnlyPattern.hasMatch(trimmed)) {
      return 'Nomor HP harus berupa angka tanpa huruf atau simbol.';
    }
    return null;
  }

  String _formatErrorMessage(Object error) {
    if (error is StateError && error.message.trim().isNotEmpty) {
      return error.message;
    }
    return 'Gagal menyimpan data peminjam. Silakan coba lagi.';
  }

  Future<void> _handleSubmit() async {
    if (_isSaving) return;

    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      if (!_hasSubmitted) {
        setState(() {
          _hasSubmitted = true;
        });
      }
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = true;
    });

    final nim = _nimController.text.trim();
    final dataPeminjam = Peminjam(
      id: widget.peminjam?.id,
      nim: nim,
      nama: _namaController.text.trim(),
      prodi: _prodiController.text.trim(),
      noHp: _noHpController.text.trim(),
    );

    try {
      final nimTerpakai = await widget.dao.isNimTerpakai(
        nim,
        exceptId: widget.peminjam?.id,
      );
      if (nimTerpakai) {
        throw StateError(
          _isEdit
              ? 'NIM "$nim" sudah digunakan oleh peminjam lain.'
              : 'NIM "$nim" sudah digunakan.',
        );
      }

      if (_isEdit) {
        await widget.dao.updatePeminjam(dataPeminjam);
      } else {
        await widget.dao.insertPeminjam(dataPeminjam);
      }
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
    final submitLabel = _isSaving
        ? 'Menyimpan...'
        : (_isEdit ? 'Simpan Perubahan' : 'Simpan Peminjam');

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Ubah Peminjam' : 'Tambah Peminjam'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          child: Form(
            key: _formKey,
            autovalidateMode: _hasSubmitted
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextFormField(
                  controller: _nimController,
                  enabled: !_isSaving,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'NIM',
                    hintText: 'Contoh: 2301010001',
                    helperText:
                        'Hanya angka dan harus unik untuk setiap peminjam.',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: _validateNim,
                ),
                const SizedBox(height: AppTheme.spacingLg),
                TextFormField(
                  controller: _namaController,
                  enabled: !_isSaving,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap',
                    hintText: 'Contoh: Andi Pratama',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (String? value) =>
                      _validateRequired(value, 'Nama peminjam'),
                ),
                const SizedBox(height: AppTheme.spacingLg),
                TextFormField(
                  controller: _prodiController,
                  enabled: !_isSaving,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Program Studi',
                    hintText: 'Contoh: Sistem Informasi',
                    prefixIcon: Icon(Icons.school_outlined),
                  ),
                  validator: (String? value) =>
                      _validateRequired(value, 'Program studi'),
                ),
                const SizedBox(height: AppTheme.spacingLg),
                TextFormField(
                  controller: _noHpController,
                  enabled: !_isSaving,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Nomor HP',
                    hintText: 'Contoh: 081234567890',
                    helperText:
                        'Masukkan angka saja tanpa spasi atau tanda hubung.',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: _validateNoHp,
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
                  label: Text(submitLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
