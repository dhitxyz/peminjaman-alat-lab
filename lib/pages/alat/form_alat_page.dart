import 'package:flutter/material.dart';

import '../../database/alat_dao.dart';
import '../../models/alat.dart';
import '../../theme/app_theme.dart';
import '../../widgets/form_section_card.dart';

/// Halaman Form Tambah dan Ubah Alat Laboratorium.
class FormAlatPage extends StatefulWidget {
  const FormAlatPage({super.key, this.alat, this.dao = const AlatDao()});

  final Alat? alat;
  final AlatDao dao;

  @override
  State<FormAlatPage> createState() => _FormAlatPageState();
}

class _FormAlatPageState extends State<FormAlatPage> {
  static const List<String> _daftarKondisi = <String>['Baik', 'Rusak'];
  static const List<String> _kategoriPreset = <String>[
    'Optik',
    'Elektronika',
    'Kimia',
    'Mekanika',
    'Komputer',
    'Pengukuran',
    'Lainnya',
  ];
  static final RegExp _kodePattern = RegExp(r'^ALT-(\d+)$');

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _kodeController = TextEditingController();
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _stokController = TextEditingController();

  String? _kategori;
  String _kondisi = 'Baik';
  bool _isSaving = false;
  bool _hasSubmitted = false;

  bool get _isEdit => widget.alat != null;

  List<String> get _daftarKategori {
    final current = _kategori?.trim();
    if (current != null &&
        current.isNotEmpty &&
        !_kategoriPreset.contains(current)) {
      return <String>[current, ..._kategoriPreset];
    }
    return _kategoriPreset;
  }

  @override
  void initState() {
    super.initState();
    final initial = widget.alat;
    if (initial != null) {
      _kodeController.text = initial.kode;
      _namaController.text = initial.nama;
      _kategori = initial.kategori.trim().isEmpty
          ? null
          : initial.kategori.trim();
      _stokController.text = initial.stok.toString();
      _kondisi = _daftarKondisi.contains(initial.kondisi)
          ? initial.kondisi
          : 'Baik';
    } else {
      _generateNextKode();
    }
  }

  Future<void> _generateNextKode() async {
    try {
      final daftarAlat = await widget.dao.getAllAlat();
      if (!mounted || _kodeController.text.trim().isNotEmpty) return;

      var maxNumber = 0;
      for (final alat in daftarAlat) {
        final match = _kodePattern.firstMatch(alat.kode.trim().toUpperCase());
        if (match != null) {
          final parsed = int.tryParse(match.group(1)!) ?? 0;
          if (parsed > maxNumber) {
            maxNumber = parsed;
          }
        }
      }

      final nextKode = 'ALT-${(maxNumber + 1).toString().padLeft(3, '0')}';
      setState(() {
        _kodeController.text = nextKode;
      });
    } catch (_) {
      // Abaikan jika gagal memuat kode otomatis; user tetap bisa isi manual.
    }
  }

  @override
  void dispose() {
    _kodeController.dispose();
    _namaController.dispose();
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

    final dataAlat = Alat(
      id: widget.alat?.id,
      kode: _kodeController.text.trim().toUpperCase(),
      nama: _namaController.text.trim(),
      kategori: (_kategori ?? '').trim(),
      stok: int.parse(_stokController.text.trim()),
      kondisi: _kondisi,
    );

    try {
      if (_isEdit) {
        await widget.dao.updateAlat(dataAlat);
      } else {
        await widget.dao.insertAlat(dataAlat);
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
        : (_isEdit ? 'Simpan Perubahan' : 'Simpan Alat');

    return PopScope(
      canPop: !_isSaving,
      child: FormOverlayShell(
        title: _isEdit ? 'Ubah Alat' : 'Tambah Alat',
        canDismiss: !_isSaving,
        bottomAction: FilledButton(
          onPressed: _isSaving ? null : _handleSubmit,
          child: _isSaving
              ? const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: AppTheme.spacingSm),
                    Text('Menyimpan...'),
                  ],
                )
              : Text(submitLabel),
        ),
        child: Form(
          key: _formKey,
          autovalidateMode: _hasSubmitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextFormField(
                controller: _kodeController,
                enabled: false,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
                decoration: const InputDecoration(
                  labelText: 'Kode Alat',
                  fillColor: Color(0xFFE2E8F0),
                  prefixIcon: Icon(
                    Icons.qr_code_2_outlined,
                    color: Color(0xFF94A3B8),
                  ),
                ),
                validator: (String? value) =>
                    _validateRequired(value, 'Kode alat'),
              ),
              const SizedBox(height: AppTheme.spacingMd),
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
              const SizedBox(height: AppTheme.spacingMd),
              AppPickerField<String>(
                value: _kategori,
                enabled: !_isSaving,
                sheetTitle: 'Pilih Kategori',
                hintText: 'Pilih kategori',
                prefixIcon: Icons.category_outlined,
                options: _daftarKategori
                    .map(
                      (String item) =>
                          AppPickerOption<String>(value: item, label: item),
                    )
                    .toList(),
                onChanged: (String? value) {
                  setState(() {
                    _kategori = value;
                  });
                },
                validator: (String? value) =>
                    _validateRequired(value, 'Kategori'),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: TextFormField(
                      controller: _stokController,
                      enabled: !_isSaving,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Jumlah Stok',
                        hintText: 'Contoh: 5',
                        prefixIcon: Icon(Icons.inventory_2_outlined),
                      ),
                      validator: _validateStok,
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingMd),
                  Expanded(
                    child: AppPickerField<String>(
                      value: _kondisi,
                      enabled: !_isSaving,
                      sheetTitle: 'Pilih Kondisi',
                      prefixIcon: Icons.verified_outlined,
                      options: _daftarKondisi
                          .map(
                            (String item) => AppPickerOption<String>(
                              value: item,
                              label: item,
                            ),
                          )
                          .toList(),
                      onChanged: (String? value) {
                        if (value == null) return;
                        setState(() {
                          _kondisi = value;
                        });
                      },
                      validator: (String? value) {
                        if (value == null || !_daftarKondisi.contains(value)) {
                          return 'Kondisi wajib dipilih.';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              if (_isEdit) ...<Widget>[
                const SizedBox(height: AppTheme.spacingMd),
                Text(
                  'Stok dan kondisi tidak dapat diubah selama alat masih memiliki peminjaman aktif.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(fontSize: 12.5),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
