import 'package:flutter/material.dart';

import '../../database/alat_dao.dart';
import '../../database/peminjam_dao.dart';
import '../../database/peminjaman_dao.dart';
import '../../models/alat.dart';
import '../../models/peminjam.dart';
import '../../models/peminjaman.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_helper.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/form_section_card.dart';

/// Halaman Form Transaksi Peminjaman Baru.
class FormPeminjamanPage extends StatefulWidget {
  const FormPeminjamanPage({
    super.key,
    this.alatDao = const AlatDao(),
    this.peminjamDao = const PeminjamDao(),
    this.peminjamanDao = const PeminjamanDao(),
    this.hariIni,
  });

  final AlatDao alatDao;
  final PeminjamDao peminjamDao;
  final PeminjamanDao peminjamanDao;
  final DateTime? hariIni;

  @override
  State<FormPeminjamanPage> createState() => _FormPeminjamanPageState();
}

class _FormPeminjamanPageState extends State<FormPeminjamanPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _jumlahController = TextEditingController();
  final TextEditingController _tglPinjamController = TextEditingController();
  final TextEditingController _batasKembaliController = TextEditingController();

  List<Alat> _alatTersedia = const <Alat>[];
  List<Peminjam> _daftarPeminjam = const <Peminjam>[];
  int? _selectedPeminjamId;
  int? _selectedAlatId;

  bool _isLoadingMaster = true;
  bool _isSaving = false;
  bool _hasSubmitted = false;
  String? _loadErrorMessage;
  int _requestId = 0;

  Alat? get _selectedAlat {
    final id = _selectedAlatId;
    if (id == null) return null;
    for (final alat in _alatTersedia) {
      if (alat.id == id) return alat;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    final today = DateHelper.today(now: widget.hariIni);
    _tglPinjamController.text = DateHelper.formatIso(today);
    _batasKembaliController.text = DateHelper.formatIso(
      today.add(const Duration(days: 3)),
    );
    _loadMasterData();
  }

  @override
  void dispose() {
    _jumlahController.dispose();
    _tglPinjamController.dispose();
    _batasKembaliController.dispose();
    super.dispose();
  }

  Future<void> _loadMasterData() async {
    final currentRequestId = ++_requestId;
    setState(() {
      _isLoadingMaster = true;
      _loadErrorMessage = null;
    });

    try {
      final results = await Future.wait<Object>(<Future<Object>>[
        widget.alatDao.getAllAlat(),
        widget.peminjamDao.getAllPeminjam(),
      ]);
      if (!mounted || currentRequestId != _requestId) return;

      final semuaAlat = results[0] as List<Alat>;
      final semuaPeminjam = results[1] as List<Peminjam>;

      final alatLayak = semuaAlat
          .where(
            (alat) =>
                alat.id != null && alat.kondisi == 'Baik' && alat.stok > 0,
          )
          .toList();
      final peminjamValid = semuaPeminjam
          .where((peminjam) => peminjam.id != null)
          .toList();

      setState(() {
        _alatTersedia = alatLayak;
        _daftarPeminjam = peminjamValid;
        if (!alatLayak.any((a) => a.id == _selectedAlatId)) {
          _selectedAlatId = null;
        }
        if (!peminjamValid.any((p) => p.id == _selectedPeminjamId)) {
          _selectedPeminjamId = null;
        }
        _isLoadingMaster = false;
        _loadErrorMessage = null;
      });
    } catch (error) {
      if (!mounted || currentRequestId != _requestId) return;
      setState(() {
        _isLoadingMaster = false;
        _loadErrorMessage = _formatErrorMessage(
          error,
          fallback: 'Gagal memuat data alat dan peminjam. Silakan coba lagi.',
        );
      });
    }
  }

  String _formatErrorMessage(Object error, {required String fallback}) {
    if (error is StateError && error.message.trim().isNotEmpty) {
      return error.message;
    }
    return fallback;
  }

  Future<void> _pickDate({
    required TextEditingController controller,
    DateTime? firstDate,
  }) async {
    final today = DateHelper.today(now: widget.hariIni);
    DateTime initialDate = today;
    try {
      initialDate = DateHelper.parseIso(controller.text.trim());
    } on FormatException {
      initialDate = today;
    }

    final minDate = firstDate ?? DateTime(2020, 1, 1);
    final maxDate = DateTime(today.year + 5, 12, 31);
    if (initialDate.isBefore(minDate)) {
      initialDate = minDate;
    } else if (initialDate.isAfter(maxDate)) {
      initialDate = maxDate;
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: minDate,
      lastDate: maxDate,
    );
    if (!mounted || picked == null) return;

    setState(() {
      controller.text = DateHelper.formatIso(picked);
    });
    if (_hasSubmitted) {
      _formKey.currentState?.validate();
    }
  }

  String? _validateJumlah(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Jumlah pinjam wajib diisi.';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return 'Jumlah pinjam harus berupa bilangan bulat yang valid.';
    }
    if (parsed <= 0) {
      return 'Jumlah pinjam harus lebih dari 0.';
    }
    final alat = _selectedAlat;
    if (alat != null && parsed > alat.stok) {
      return 'Jumlah pinjam melebihi stok tersedia (${alat.stok}).';
    }
    return null;
  }

  String? _validateTanggalPinjam(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Tanggal pinjam wajib diisi.';
    }
    try {
      DateHelper.parseIso(trimmed);
    } on FormatException {
      return 'Format tanggal pinjam harus yyyy-MM-dd.';
    }
    return null;
  }

  String? _validateBatasKembali(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Batas kembali wajib diisi.';
    }
    try {
      DateHelper.parseIso(trimmed);
    } on FormatException {
      return 'Format batas kembali harus yyyy-MM-dd.';
    }

    final tglPinjam = _tglPinjamController.text.trim();
    try {
      if (!DateHelper.isBatasKembaliValid(tglPinjam, trimmed)) {
        return 'Batas kembali tidak boleh sebelum tanggal pinjam.';
      }
    } on FormatException {
      return null;
    }
    return null;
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

    final peminjamId = _selectedPeminjamId;
    final alatId = _selectedAlatId;
    if (peminjamId == null || alatId == null) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = true;
    });

    final transaksi = Peminjaman(
      peminjamId: peminjamId,
      alatId: alatId,
      jumlah: int.parse(_jumlahController.text.trim()),
      tglPinjam: _tglPinjamController.text.trim(),
      batasKembali: _batasKembaliController.text.trim(),
      status: PeminjamanDao.statusDipinjam,
    );

    try {
      await widget.peminjamanDao.insertPeminjaman(transaksi);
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
            content: Text(
              _formatErrorMessage(
                error,
                fallback: 'Gagal menyimpan peminjaman. Silakan coba lagi.',
              ),
            ),
          ),
        );
    }
  }

  bool get _canShowForm =>
      !_isLoadingMaster &&
      _loadErrorMessage == null &&
      _daftarPeminjam.isNotEmpty &&
      _alatTersedia.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSaving,
      child: FormOverlayShell(
        title: 'Tambah Peminjaman',
        canDismiss: !_isSaving,
        bottomAction: _canShowForm
            ? FilledButton(
                key: const Key('button_simpan_peminjaman'),
                onPressed: _isSaving ? null : _handleSubmit,
                child: _isSaving
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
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
                    : const Text('Simpan Peminjaman'),
              )
            : null,
        child: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoadingMaster) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingLg),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: AppTheme.spacingMd),
              Text(
                'Memuat data master...',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppTheme.secondaryTextColor),
              ),
            ],
          ),
        ),
      );
    }

    if (_loadErrorMessage != null) {
      return EmptyState.error(
        title: 'Gagal memuat data master',
        message: _loadErrorMessage,
        onAction: _loadMasterData,
      );
    }

    if (_daftarPeminjam.isEmpty && _alatTersedia.isEmpty) {
      return EmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'Data master belum tersedia',
        message: 'Tambahkan data peminjam serta alat berkondisi Baik dengan stok lebih dari 0 terlebih dahulu.',
        actionLabel: 'Muat Ulang',
        onAction: _loadMasterData,
      );
    }

    if (_daftarPeminjam.isEmpty) {
      return EmptyState(
        icon: Icons.people_outline,
        title: 'Data peminjam masih kosong',
        message: 'Tambahkan minimal satu peminjam pada tab Peminjam sebelum mencatat transaksi peminjaman.',
        actionLabel: 'Muat Ulang',
        onAction: _loadMasterData,
      );
    }

    if (_alatTersedia.isEmpty) {
      return EmptyState(
        icon: Icons.biotech_outlined,
        title: 'Tidak ada alat yang siap dipinjam',
        message: 'Pastikan tersedia minimal satu alat berkondisi Baik dengan stok lebih dari 0 pada tab Alat.',
        actionLabel: 'Muat Ulang',
        onAction: _loadMasterData,
      );
    }

    return Form(
      key: _formKey,
      autovalidateMode: _hasSubmitted
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AppPickerField<int>(
            key: const Key('dropdown_peminjam'),
            value: _selectedPeminjamId,
            enabled: !_isSaving,
            sheetTitle: 'Pilih Peminjam',
            hintText: 'Pilih peminjam',
            prefixIcon: Icons.person_outline,
            options: _daftarPeminjam
                .where((peminjam) => peminjam.id != null)
                .map(
                  (peminjam) => AppPickerOption<int>(
                    value: peminjam.id!,
                    label: '${peminjam.nama} (${peminjam.nim})',
                  ),
                )
                .toList(),
            onChanged: (int? value) {
              setState(() {
                _selectedPeminjamId = value;
              });
            },
            validator: (int? value) {
              if (value == null) {
                return 'Peminjam wajib dipilih.';
              }
              return null;
            },
          ),
          const SizedBox(height: AppTheme.spacingMd),
          AppPickerField<int>(
            key: const Key('dropdown_alat'),
            value: _selectedAlatId,
            enabled: !_isSaving,
            sheetTitle: 'Pilih Alat Laboratorium',
            hintText: 'Pilih alat laboratorium',
            prefixIcon: Icons.biotech_outlined,
            options: _alatTersedia
                .where((alat) => alat.id != null)
                .map(
                  (alat) => AppPickerOption<int>(
                    value: alat.id!,
                    label: '${alat.nama} (${alat.kode}) - Stok ${alat.stok}',
                  ),
                )
                .toList(),
            onChanged: (int? value) {
              setState(() {
                _selectedAlatId = value;
              });
              if (_hasSubmitted) {
                _formKey.currentState?.validate();
              }
            },
            validator: (int? value) {
              if (value == null) {
                return 'Alat wajib dipilih.';
              }
              return null;
            },
          ),
          const SizedBox(height: AppTheme.spacingMd),
          TextFormField(
            key: const Key('field_jumlah_pinjam'),
            controller: _jumlahController,
            enabled: !_isSaving,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Jumlah Pinjam',
              hintText: 'Contoh: 1',
              prefixIcon: Icon(Icons.inventory_2_outlined),
            ),
            validator: _validateJumlah,
          ),
          const SizedBox(height: AppTheme.spacingMd),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: TextFormField(
                  key: const Key('field_tgl_pinjam'),
                  controller: _tglPinjamController,
                  enabled: !_isSaving,
                  keyboardType: TextInputType.datetime,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    hintText: '2026-12-11',
                    suffixIcon: IconButton(
                      tooltip: 'Pilih tanggal pinjam',
                      iconSize: 20,
                      onPressed: _isSaving
                          ? null
                          : () => _pickDate(controller: _tglPinjamController),
                      icon: const Icon(Icons.calendar_today_outlined),
                    ),
                  ),
                  onChanged: (_) {
                    if (_hasSubmitted) {
                      _formKey.currentState?.validate();
                    }
                  },
                  validator: _validateTanggalPinjam,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 23,
                ),
                child: Container(
                  width: 10,
                  height: 2,
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryTextColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Expanded(
                child: TextFormField(
                  key: const Key('field_batas_kembali'),
                  controller: _batasKembaliController,
                  enabled: !_isSaving,
                  keyboardType: TextInputType.datetime,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    hintText: '2026-12-14',
                    suffixIcon: IconButton(
                      tooltip: 'Pilih batas kembali',
                      iconSize: 20,
                      onPressed: _isSaving
                          ? null
                          : () {
                              DateTime? minDate;
                              try {
                                minDate = DateHelper.parseIso(
                                  _tglPinjamController.text.trim(),
                                );
                              } on FormatException {
                                minDate = null;
                              }
                              _pickDate(
                                controller: _batasKembaliController,
                                firstDate: minDate,
                              );
                            },
                      icon: const Icon(Icons.event_outlined),
                    ),
                  ),
                  validator: _validateBatasKembali,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
