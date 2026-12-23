import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../database/alat_dao.dart';
import '../../database/dashboard_dao.dart';
import '../../database/peminjam_dao.dart';
import '../../database/peminjaman_dao.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_helper.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/form_section_card.dart';
import '../alat/form_alat_page.dart';
import '../peminjam/form_peminjam_page.dart';
import '../peminjaman/detail_peminjaman_page.dart';
import '../peminjaman/form_peminjaman_page.dart';

/// Halaman Dashboard ringkasan data alat dan transaksi peminjaman laboratorium.
class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
    this.dao = const DashboardDao(),
    this.alatDao = const AlatDao(),
    this.peminjamDao = const PeminjamDao(),
    this.peminjamanDao = const PeminjamanDao(),
    this.hariIni,
  });

  final DashboardDao dao;
  final AlatDao alatDao;
  final PeminjamDao peminjamDao;
  final PeminjamanDao peminjamanDao;
  final DateTime? hariIni;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  Map<String, int> _ringkasan = const <String, int>{
    DashboardDao.keyTotalJenisAlat: 0,
    DashboardDao.keyTotalUnitDipinjam: 0,
    DashboardDao.keyTotalTerlambat: 0,
  };
  List<Map<String, dynamic>> _pinjamanAktif = const <Map<String, dynamic>>[];
  int _unitTersedia = 0;
  int _unitRusak = 0;
  bool _isLoading = true;
  bool _isNavigating = false;
  String? _errorMessage;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _loadRingkasan();
  }

  Future<void> _loadRingkasan({bool showLoading = true}) async {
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
      final data = await widget.dao.getRingkasan(hariIni: widget.hariIni);
      List<Map<String, dynamic>> aktif = const <Map<String, dynamic>>[];
      var tersedia = 0;
      var rusak = 0;

      try {
        final semuaAlat = await widget.alatDao.getAllAlat();
        for (final alat in semuaAlat) {
          if (alat.kondisi == 'Rusak') {
            rusak += alat.stok;
          } else {
            tersedia += alat.stok;
          }
        }
      } catch (_) {
        tersedia = 0;
        rusak = 0;
      }

      try {
        final semuaPinjam = await widget.peminjamanDao.getAllPeminjaman();
        aktif =
            semuaPinjam.where((row) {
              final status = (row['status'] as String?)?.trim() ?? '';
              return status == PeminjamanDao.statusDipinjam;
            }).toList()..sort((a, b) {
              final batasA = (a['batas_kembali'] as String?)?.trim() ?? '';
              final batasB = (b['batas_kembali'] as String?)?.trim() ?? '';
              return batasA.compareTo(batasB);
            });
      } catch (_) {
        aktif = const <Map<String, dynamic>>[];
      }

      if (!mounted || currentRequestId != _requestId) return;
      setState(() {
        _ringkasan = data;
        _pinjamanAktif = aktif;
        _unitTersedia = tersedia;
        _unitRusak = rusak;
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
    return 'Ringkasan dashboard tidak dapat dimuat saat ini. Silakan coba lagi.';
  }

  static const List<String> _namaHari = <String>[
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  String _formatTanggalAman(String isoDate) {
    try {
      return DateHelper.formatDisplay(isoDate);
    } on FormatException {
      return isoDate;
    }
  }

  ({String text, Color color, Color bg, IconData icon}) _statusInfo(
    String batasKembali,
  ) {
    final statusTampil = DateHelper.statusTampilan(
      status: PeminjamanDao.statusDipinjam,
      batasKembali: batasKembali,
      hariIni: widget.hariIni,
    );
    if (statusTampil == 'Terlambat') {
      final label = DateHelper.labelStatusTampilan(
        status: PeminjamanDao.statusDipinjam,
        batasKembali: batasKembali,
        hariIni: widget.hariIni,
      );
      return (
        text: label,
        color: AppTheme.dangerColor,
        bg: AppTheme.dangerBackground,
        icon: Icons.schedule_rounded,
      );
    }
    try {
      final today = DateHelper.today(now: widget.hariIni);
      final due = DateHelper.parseIso(batasKembali);
      final sisa = due.difference(today).inDays;
      if (sisa <= 0) {
        return (
          text: 'Batas hari ini',
          color: AppTheme.warningColor,
          bg: AppTheme.warningBackground,
          icon: Icons.schedule_rounded,
        );
      }
      return (
        text: 'Sisa $sisa hari lagi',
        color: AppTheme.primaryColor,
        bg: AppTheme.infoBackground,
        icon: Icons.sync_alt_rounded,
      );
    } on FormatException {
      return (
        text: 'Dipinjam',
        color: AppTheme.primaryColor,
        bg: AppTheme.infoBackground,
        icon: Icons.sync_alt_rounded,
      );
    }
  }

  Future<void> _openQuickForm(Widget page, String successMessage) async {
    if (_isNavigating) return;
    _isNavigating = true;
    try {
      final saved = await Navigator.of(context)
          .push<bool>(createFormSheetRoute<bool>(page));
      if (!mounted || saved != true) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(successMessage)));
      await _loadRingkasan(showLoading: false);
    } finally {
      _isNavigating = false;
    }
  }

  Future<void> _handleOpenDetail(Map<String, dynamic> row) async {
    if (_isNavigating) return;
    _isNavigating = true;
    try {
      final returned = await Navigator.of(context).push<bool>(
        createFormSheetRoute<bool>(
          DetailPeminjamanPage(
            transaksi: row,
            dao: widget.peminjamanDao,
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
      await _loadRingkasan(showLoading: false);
    } finally {
      _isNavigating = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = DateHelper.today(now: widget.hariIni);
    final namaHari = _namaHari[today.weekday - 1];
    final tanggalHariIni = DateHelper.formatDisplay(
      DateHelper.formatIso(today),
    );

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: AppTheme.pagePadding,
        title: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            const Expanded(
              child: Text(
                'Dashboard',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textColor,
                  letterSpacing: -0.5,
                  height: 1.0,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(
                  namaHari,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF64748B),
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  tanggalHariIni,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textColor,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      body: _buildBody(context),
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
                'Memuat ringkasan dashboard...',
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
        title: 'Gagal memuat dashboard',
        message: _errorMessage,
        onAction: () => _loadRingkasan(),
      );
    }

    final totalJenisAlat = _ringkasan[DashboardDao.keyTotalJenisAlat] ?? 0;
    final totalUnitDipinjam =
        _ringkasan[DashboardDao.keyTotalUnitDipinjam] ?? 0;
    final totalTerlambat = _ringkasan[DashboardDao.keyTotalTerlambat] ?? 0;
    final totalUnit = totalUnitDipinjam + _unitTersedia + _unitRusak;
    final isEmptyData =
        totalJenisAlat == 0 && totalUnitDipinjam == 0 && totalTerlambat == 0;
    final previewAktif = _pinjamanAktif.take(4).toList();

    return RefreshIndicator(
      onRefresh: () => _loadRingkasan(showLoading: false),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppTheme.pagePadding,
          AppTheme.spacingSm,
          AppTheme.pagePadding,
          32,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _QuadrantSummaryCard(
              totalUnit: totalUnit,
              dipinjam: totalUnitDipinjam,
              tersedia: _unitTersedia,
              rusak: _unitRusak,
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Row(
              children: <Widget>[
                Expanded(
                  child: _QuickActionCard(
                    icon: CupertinoIcons.doc_text,
                    label: 'Pinjam',
                    color: AppTheme.primaryColor,
                    onTap: () => _openQuickForm(
                      FormPeminjamanPage(
                        alatDao: widget.alatDao,
                        peminjamDao: widget.peminjamDao,
                        peminjamanDao: widget.peminjamanDao,
                        hariIni: widget.hariIni,
                      ),
                      'Transaksi peminjaman berhasil disimpan.',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickActionCard(
                    icon: CupertinoIcons.lab_flask,
                    label: 'Tambah Alat',
                    color: const Color(0xFF0891B2),
                    onTap: () => _openQuickForm(
                      FormAlatPage(dao: widget.alatDao),
                      'Alat berhasil ditambahkan.',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickActionCard(
                    icon: CupertinoIcons.person_add,
                    label: 'Peminjam',
                    color: const Color(0xFF7C3AED),
                    onTap: () => _openQuickForm(
                      FormPeminjamPage(dao: widget.peminjamDao),
                      'Peminjam berhasil ditambahkan.',
                    ),
                  ),
                ),
              ],
            ),
            if (isEmptyData) ...<Widget>[
              const SizedBox(height: AppTheme.spacingLg),
              const Card(
                child: EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'Belum ada data laboratorium',
                  message: 'Tambahkan data alat, peminjam, dan transaksi peminjaman untuk melihat ringkasan aktivitas terbaru.',
                ),
              ),
            ] else if (previewAktif.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppTheme.spacingMd),
              Card(
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: const BorderSide(color: AppTheme.borderColor),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    for (var i = 0; i < previewAktif.length; i++) ...<Widget>[
                      _buildAktifRow(context, previewAktif[i]),
                      if (i < previewAktif.length - 1)
                        const Divider(
                          height: 1,
                          indent: 66,
                          endIndent: 16,
                          color: AppTheme.borderColor,
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAktifRow(BuildContext context, Map<String, dynamic> row) {
    final theme = Theme.of(context);
    final namaAlat = (row['nama_alat'] as String?)?.trim() ?? '-';
    final namaPeminjam = (row['nama_peminjam'] as String?)?.trim() ?? '-';
    final jumlah = row['jumlah'] as int? ?? 0;
    final batasKembali = (row['batas_kembali'] as String?)?.trim() ?? '-';
    final status = _statusInfo(batasKembali);

    return InkWell(
      onTap: () => _handleOpenDetail(row),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: <Widget>[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: status.bg,
                shape: BoxShape.circle,
              ),
              child: Icon(status.icon, size: 18, color: status.color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    namaAlat,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$namaPeminjam · $jumlah unit',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12.5,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(
                  status.text,
                  maxLines: 1,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: status.color,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _formatTanggalAman(batasKembali),
                  maxLines: 1,
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu ringkasan 2x2 dengan garis silang tipis dan aksen bar bawah.
class _QuadrantSummaryCard extends StatelessWidget {
  const _QuadrantSummaryCard({
    required this.totalUnit,
    required this.dipinjam,
    required this.tersedia,
    required this.rusak,
  });

  final int totalUnit;
  final int dipinjam;
  final int tersedia;
  final int rusak;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppTheme.borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            IntrinsicHeight(
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _QuadrantCell(
                      label: 'Total unit',
                      value: '$totalUnit',
                      color: AppTheme.primaryColor,
                      padding: const EdgeInsets.fromLTRB(4, 4, 16, 18),
                    ),
                  ),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: AppTheme.borderColor,
                  ),
                  Expanded(
                    child: _QuadrantCell(
                      key: const Key('card_total_unit_dipinjam'),
                      label: 'Dipinjam',
                      value: '$dipinjam',
                      color: AppTheme.textColor,
                      padding: const EdgeInsets.fromLTRB(20, 4, 4, 18),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: AppTheme.borderColor),
            IntrinsicHeight(
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _QuadrantCell(
                      label: 'Tersedia',
                      value: '$tersedia',
                      color: AppTheme.successColor,
                      padding: const EdgeInsets.fromLTRB(4, 18, 16, 4),
                    ),
                  ),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: AppTheme.borderColor,
                  ),
                  Expanded(
                    child: _QuadrantCell(
                      label: 'Rusak',
                      value: '$rusak',
                      color: AppTheme.dangerColor,
                      padding: const EdgeInsets.fromLTRB(20, 18, 4, 4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuadrantCell extends StatelessWidget {
  const _QuadrantCell({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    required this.padding,
  });

  final String label;
  final String value;
  final Color color;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.w700,
              color: color,
              height: 1.05,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: 34,
            height: 4,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 19, color: color),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
