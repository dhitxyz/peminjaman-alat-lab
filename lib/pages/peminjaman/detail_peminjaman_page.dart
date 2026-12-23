import 'package:flutter/material.dart';

import '../../database/peminjaman_dao.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_helper.dart';
import '../../widgets/form_section_card.dart';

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

  ({IconData icon, Color bg, Color fg}) get _heroVisual {
    switch (_statusTampilan) {
      case 'Terlambat':
        return (
          icon: Icons.schedule_rounded,
          bg: AppTheme.dangerBackground,
          fg: AppTheme.dangerColor,
        );
      case 'Dikembalikan':
        return (
          icon: Icons.check_rounded,
          bg: AppTheme.successBackground,
          fg: AppTheme.successColor,
        );
      default:
        return (
          icon: Icons.sync_alt_rounded,
          bg: AppTheme.infoBackground,
          fg: AppTheme.primaryColor,
        );
    }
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

    final visual = _heroVisual;

    return PopScope(
      canPop: !_isReturning,
      child: FormOverlayShell(
        canDismiss: !_isReturning,
        bottomAction: _masihDipinjam
            ? FilledButton(
                key: const Key('button_kembalikan_alat'),
                onPressed: _isReturning ? null : _handleKembalikan,
                child: _isReturning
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
                          Text('Memproses...'),
                        ],
                      )
                    : const Text('Kembalikan Alat'),
              )
            : Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.successBackground,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Dikembalikan pada $tglKembaliText',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 13.5,
                    color: AppTheme.successColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Column(
                children: <Widget>[
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: visual.bg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(visual.icon, size: 24, color: visual.fg),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _namaAlat,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: visual.bg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _labelStatusTampilan,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: visual.fg,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(18),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Pinjam',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 11,
                            color: AppTheme.secondaryTextColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatTanggalAman(_tglPinjam),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: AppTheme.secondaryTextColor,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Text(
                          _masihDipinjam ? 'Batas Kembali' : 'Dikembalikan',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 11,
                            color: AppTheme.secondaryTextColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _masihDipinjam
                              ? _formatTanggalAman(_batasKembali)
                              : tglKembaliText,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: hariTerlambat > 0
                                ? AppTheme.dangerColor
                                : AppTheme.textColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildDetailRow(context, 'Peminjam', _namaPeminjam),
            const SizedBox(height: 12),
            _buildDetailRow(context, 'Jumlah Pinjam', '$_jumlah unit'),
            const SizedBox(height: 12),
            _buildDetailRow(
              context,
              'Batas Kembali',
              _formatTanggalAman(_batasKembali),
            ),
            const SizedBox(height: 12),
            _buildDetailRow(context, 'Tanggal Kembali', tglKembaliText),
            if (hariTerlambat > 0) ...<Widget>[
              const SizedBox(height: 12),
              _buildDetailRow(
                context,
                'Keterlambatan',
                '$hariTerlambat hari',
                valueColor: AppTheme.dangerColor,
              ),
            ],
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    BuildContext context,
    String label,
    String value, {
    Color? valueColor,
  }) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: theme.textTheme.bodySmall?.copyWith(fontSize: 13.5)),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: valueColor ?? AppTheme.textColor,
            ),
          ),
        ),
      ],
    );
  }
}
