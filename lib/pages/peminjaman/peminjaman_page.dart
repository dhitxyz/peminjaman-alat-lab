import 'package:flutter/material.dart';

import '../../database/alat_dao.dart';
import '../../database/peminjam_dao.dart';
import '../../database/peminjaman_dao.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_helper.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/status_badge.dart';
import 'detail_peminjaman_page.dart';
import 'form_peminjaman_page.dart';

/// Halaman Daftar Transaksi Peminjaman Alat Laboratorium.
class PeminjamanPage extends StatefulWidget {
  const PeminjamanPage({
    super.key,
    this.dao = const PeminjamanDao(),
    this.alatDao = const AlatDao(),
    this.peminjamDao = const PeminjamDao(),
    this.hariIni,
  });

  final PeminjamanDao dao;
  final AlatDao alatDao;
  final PeminjamDao peminjamDao;
  final DateTime? hariIni;

  @override
  State<PeminjamanPage> createState() => _PeminjamanPageState();
}

class _PeminjamanPageState extends State<PeminjamanPage> {
  List<Map<String, dynamic>> _daftarPeminjaman = const <Map<String, dynamic>>[];
  bool _isLoading = true;
  bool _isNavigating = false;
  String? _errorMessage;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _loadPeminjaman();
  }

  Future<void> _loadPeminjaman({bool showLoading = true}) async {
    final currentRequestId = ++_requestId;

    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    } else if (_errorMessage != null) {
      setState(() {
        _errorMessage = null;
      });
    }

    try {
      final rows = await widget.dao.getAllPeminjaman();
      if (!mounted || currentRequestId != _requestId) return;
      setState(() {
        _daftarPeminjaman = rows;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted || currentRequestId != _requestId) return;
      setState(() {
        _isLoading = false;
        _errorMessage = _formatErrorMessage(error);
      });
    }
  }

  String _formatErrorMessage(Object error) {
    if (error is StateError && error.message.trim().isNotEmpty) {
      return error.message;
    }
    return 'Data peminjaman tidak dapat dimuat saat ini. Silakan coba lagi.';
  }

  String _formatTanggalAman(String isoDate) {
    try {
      return DateHelper.formatDisplay(isoDate);
    } on FormatException {
      return isoDate;
    }
  }

  StatusBadge _buildStatusBadge({
    required String status,
    required String batasKembali,
  }) {
    if (status == PeminjamanDao.statusDikembalikan) {
      return const StatusBadge.dikembalikan();
    }

    var hariTerlambat = 0;
    try {
      hariTerlambat = DateHelper.hitungHariTerlambat(
        batasKembali,
        status: status,
        hariIni: widget.hariIni,
      );
    } on FormatException {
      hariTerlambat = 0;
    }

    if (hariTerlambat > 0) {
      return StatusBadge.terlambat(label: 'Terlambat $hariTerlambat hari');
    }

    return const StatusBadge.dipinjam();
  }

  Future<void> _handleTambahPeminjaman() async {
    if (_isNavigating) return;
    _isNavigating = true;
    try {
      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (BuildContext context) => FormPeminjamanPage(
            alatDao: widget.alatDao,
            peminjamDao: widget.peminjamDao,
            peminjamanDao: widget.dao,
            hariIni: widget.hariIni,
          ),
        ),
      );
      if (!mounted || saved != true) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Transaksi peminjaman berhasil disimpan.'),
          ),
        );
      await _loadPeminjaman(showLoading: false);
    } finally {
      _isNavigating = false;
    }
  }

  Future<void> _handleOpenDetail(Map<String, dynamic> row) async {
    if (_isNavigating) return;
    _isNavigating = true;
    try {
      final returned = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (BuildContext context) => DetailPeminjamanPage(
            transaksi: row,
            dao: widget.dao,
            hariIni: widget.hariIni,
          ),
        ),
      );
      if (!mounted || returned != true) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Alat berhasil dikembalikan.')),
        );
      await _loadPeminjaman(showLoading: false);
    } finally {
      _isNavigating = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Peminjaman')),
      body: _buildBody(context),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('fab_tambah_peminjaman'),
        onPressed: _handleTambahPeminjaman,
        tooltip: 'Tambah Peminjaman',
        icon: const Icon(Icons.add),
        label: const Text('Pinjam'),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: AppTheme.spacingMd),
              Text(
                'Memuat data peminjaman...',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppTheme.secondaryTextColor),
              ),
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return EmptyState.error(
        title: 'Gagal memuat peminjaman',
        message: _errorMessage,
        onAction: () => _loadPeminjaman(),
      );
    }

    if (_daftarPeminjaman.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _loadPeminjaman(showLoading: false),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: const EmptyState(
                  icon: Icons.assignment_outlined,
                  title: 'Belum ada transaksi peminjaman',
                  message: 'Daftar transaksi peminjaman alat laboratorium akan tampil di sini.',
                ),
              ),
            );
          },
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadPeminjaman(showLoading: false),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppTheme.pagePadding,
          AppTheme.pagePadding,
          AppTheme.pagePadding,
          88,
        ),
        itemCount: _daftarPeminjaman.length,
        separatorBuilder: (BuildContext context, int index) =>
            const SizedBox(height: AppTheme.spacingMd),
        itemBuilder: (BuildContext context, int index) {
          return _buildTransaksiCard(context, _daftarPeminjaman[index]);
        },
      ),
    );
  }

  Widget _buildTransaksiCard(BuildContext context, Map<String, dynamic> row) {
    final theme = Theme.of(context);
    final namaAlat = (row['nama_alat'] as String?)?.trim() ?? '-';
    final namaPeminjam = (row['nama_peminjam'] as String?)?.trim() ?? '-';
    final jumlah = row['jumlah'] as int? ?? 0;
    final tglPinjam = (row['tgl_pinjam'] as String?)?.trim() ?? '-';
    final batasKembali = (row['batas_kembali'] as String?)?.trim() ?? '-';
    final tglKembali = (row['tgl_kembali'] as String?)?.trim();
    final status =
        (row['status'] as String?)?.trim() ?? PeminjamanDao.statusDipinjam;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _handleOpenDetail(row),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(namaAlat, style: theme.textTheme.titleMedium),
                  ),
                  const SizedBox(width: AppTheme.spacingSm),
                  _buildStatusBadge(status: status, batasKembali: batasKembali),
                ],
              ),
              const SizedBox(height: AppTheme.spacingSm),
              Row(
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 18,
                    color: AppTheme.secondaryTextColor,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      namaPeminjam,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppTheme.secondaryTextColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingSm),
                  Text(
                    '$jumlah unit',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingMd),
              const Divider(),
              const SizedBox(height: AppTheme.spacingSm),
              _buildInfoRow(
                context,
                icon: Icons.calendar_today_outlined,
                label: 'Tanggal Pinjam',
                value: _formatTanggalAman(tglPinjam),
              ),
              const SizedBox(height: 6),
              _buildInfoRow(
                context,
                icon: Icons.event_outlined,
                label: 'Batas Kembali',
                value: _formatTanggalAman(batasKembali),
              ),
              if (tglKembali != null && tglKembali.isNotEmpty) ...[
                const SizedBox(height: 6),
                _buildInfoRow(
                  context,
                  icon: Icons.event_available_outlined,
                  label: 'Tanggal Kembali',
                  value: _formatTanggalAman(tglKembali),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppTheme.secondaryTextColor),
        const SizedBox(width: 6),
        Expanded(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppTheme.spacingSm,
            runSpacing: 2,
            children: [
              Text(label, style: theme.textTheme.bodySmall),
              Text(
                value,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppTheme.textColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
