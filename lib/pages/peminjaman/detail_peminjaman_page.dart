import 'package:flutter/material.dart';

import '../../database/peminjaman_dao.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_helper.dart';
import '../../widgets/status_badge.dart';

/// Halaman Detail Transaksi dan Pengembalian Alat Laboratorium.
class DetailPeminjamanPage extends StatefulWidget {
  const DetailPeminjamanPage({
    super.key,
    required this.transaksi,
    this.dao = const PeminjamanDao(),
    this.hariIni,
  });

  final Map<String, dynamic> transaksi;
  final PeminjamanDao dao;
  final DateTime? hariIni;

  @override
  State<DetailPeminjamanPage> createState() => _DetailPeminjamanPageState();
}

class _DetailPeminjamanPageState extends State<DetailPeminjamanPage> {
  bool _isReturning = false;

  int? get _transaksiId => widget.transaksi['id'] as int?;
  String get _namaAlat =>
      (widget.transaksi['nama_alat'] as String?)?.trim() ?? '-';
  String get _namaPeminjam =>
      (widget.transaksi['nama_peminjam'] as String?)?.trim() ?? '-';
  int get _jumlah => widget.transaksi['jumlah'] as int? ?? 0;
  String get _tglPinjam =>
      (widget.transaksi['tgl_pinjam'] as String?)?.trim() ?? '-';
  String get _batasKembali =>
      (widget.transaksi['batas_kembali'] as String?)?.trim() ?? '-';
  String? get _tglKembali =>
      (widget.transaksi['tgl_kembali'] as String?)?.trim();
  String get _status =>
      (widget.transaksi['status'] as String?)?.trim() ??
      PeminjamanDao.statusDipinjam;

  bool get _masihDipinjam => _status == PeminjamanDao.statusDipinjam;

  int get _hariTerlambat {
    if (!_masihDipinjam) return 0;
    try {
      return DateHelper.hitungHariTerlambat(
        _batasKembali,
        status: _status,
        hariIni: widget.hariIni,
      );
    } on FormatException {
      return 0;
    }
  }

  String _formatTanggalAman(String isoDate) {
    try {
      return DateHelper.formatDisplay(isoDate);
    } on FormatException {
      return isoDate;
    }
  }

  String get _statusTampilan => DateHelper.statusTampilan(
    status: _status,
    batasKembali: _batasKembali,
    hariIni: widget.hariIni,
  );

  String get _labelStatusTampilan => DateHelper.labelStatusTampilan(
    status: _status,
    batasKembali: _batasKembali,
    hariIni: widget.hariIni,
  );

  StatusBadge _buildStatusBadge() {
    return StatusBadge.fromStatus(_statusTampilan, label: _labelStatusTampilan);
  }

  String _formatErrorMessage(Object error) {
    if (error is StateError && error.message.trim().isNotEmpty) {
      return error.message;
    }
    return 'Gagal memproses pengembalian alat. Silakan coba lagi.';
  }

  Future<void> _handleKembalikan() async {
    final id = _transaksiId;
    if (id == null || !_masihDipinjam || _isReturning) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          scrollable: true,
          title: const Text('Konfirmasi Pengembalian'),
          content: Text(
            'Kembalikan $_jumlah unit "$_namaAlat" dari $_namaPeminjam? '
            'Stok alat akan bertambah otomatis setelah dikonfirmasi.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              key: const Key('button_konfirmasi_kembali'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Ya, Kembalikan'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true || _isReturning) return;

    setState(() {
      _isReturning = true;
    });

    try {
      await widget.dao.kembalikanPeminjaman(id, tanggalKembali: widget.hariIni);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isReturning = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(_formatErrorMessage(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hariTerlambat = _hariTerlambat;
    final tglKembaliText = (_tglKembali != null && _tglKembali!.isNotEmpty)
        ? _formatTanggalAman(_tglKembali!)
        : 'Belum dikembalikan';

    return PopScope(
      canPop: !_isReturning,
      child: Scaffold(
        appBar: AppBar(title: const Text('Detail Peminjaman')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.pagePadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              _namaAlat,
                              style: theme.textTheme.titleLarge,
                            ),
                          ),
                          const SizedBox(width: AppTheme.spacingSm),
                          _buildStatusBadge(),
                        ],
                      ),
                      const SizedBox(height: AppTheme.spacingSm),
                      Text(
                        '$_jumlah unit • Peminjam: $_namaPeminjam',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppTheme.secondaryTextColor,
                        ),
                      ),
                      if (hariTerlambat > 0) ...[
                        const SizedBox(height: AppTheme.spacingMd),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppTheme.spacingMd),
                          decoration: BoxDecoration(
                            color: AppTheme.dangerBackground,
                            borderRadius: BorderRadius.circular(
                              AppTheme.radius,
                            ),
                            border: Border.all(
                              color: AppTheme.dangerColor.withValues(
                                alpha: 0.30,
                              ),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                color: AppTheme.dangerColor,
                                size: 20,
                              ),
                              const SizedBox(width: AppTheme.spacingSm),
                              Expanded(
                                child: Text(
                                  'Peminjaman melewati batas kembali selama $hariTerlambat hari.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppTheme.dangerColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spacingLg),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.pagePadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Informasi Transaksi',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppTheme.spacingMd),
                      const Divider(),
                      const SizedBox(height: AppTheme.spacingMd),
                      _buildDetailRow(context, 'Nama Alat', _namaAlat),
                      const SizedBox(height: AppTheme.spacingMd),
                      _buildDetailRow(context, 'Peminjam', _namaPeminjam),
                      const SizedBox(height: AppTheme.spacingMd),
                      _buildDetailRow(
                        context,
                        'Jumlah Pinjam',
                        '$_jumlah unit',
                      ),
                      const SizedBox(height: AppTheme.spacingMd),
                      _buildDetailRow(
                        context,
                        'Tanggal Pinjam',
                        _formatTanggalAman(_tglPinjam),
                      ),
                      const SizedBox(height: AppTheme.spacingMd),
                      _buildDetailRow(
                        context,
                        'Batas Kembali',
                        _formatTanggalAman(_batasKembali),
                      ),
                      const SizedBox(height: AppTheme.spacingMd),
                      _buildDetailRow(
                        context,
                        'Tanggal Kembali',
                        tglKembaliText,
                      ),
                      const SizedBox(height: AppTheme.spacingMd),
                      _buildDetailRow(context, 'Status', _statusTampilan),
                      const SizedBox(height: AppTheme.spacingMd),
                      _buildDetailRow(
                        context,
                        'Keterlambatan',
                        hariTerlambat > 0 ? '$hariTerlambat hari' : '-',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              if (_masihDipinjam)
                FilledButton.icon(
                  key: const Key('button_kembalikan_alat'),
                  onPressed: _isReturning ? null : _handleKembalikan,
                  icon: _isReturning
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.assignment_return_outlined),
                  label: Text(
                    _isReturning ? 'Memproses...' : 'Kembalikan Alat',
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(AppTheme.pagePadding),
                  decoration: BoxDecoration(
                    color: AppTheme.successBackground,
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                    border: Border.all(
                      color: AppTheme.successColor.withValues(alpha: 0.30),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        color: AppTheme.successColor,
                        size: 20,
                      ),
                      const SizedBox(width: AppTheme.spacingSm),
                      Expanded(
                        child: Text(
                          'Transaksi ini sudah dikembalikan pada $tglKembaliText.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppTheme.successColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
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

  Widget _buildDetailRow(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: AppTheme.spacingSm,
      runSpacing: 4,
      children: [
        Text(label, style: theme.textTheme.bodySmall),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
