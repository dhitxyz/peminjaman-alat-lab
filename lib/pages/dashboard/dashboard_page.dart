import 'package:flutter/material.dart';

import '../../database/dashboard_dao.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';

/// Halaman Dashboard ringkasan data alat dan transaksi peminjaman laboratorium.
class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
    this.dao = const DashboardDao(),
    this.hariIni,
  });

  final DashboardDao dao;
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
  bool _isLoading = true;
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
      if (!mounted || currentRequestId != _requestId) return;
      setState(() {
        _ringkasan = data;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _isLoading
                ? null
                : () => _loadRingkasan(showLoading: false),
            icon: const Icon(Icons.refresh),
          ),
        ],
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
    final isEmptyData =
        totalJenisAlat == 0 && totalUnitDipinjam == 0 && totalTerlambat == 0;

    return RefreshIndicator(
      onRefresh: () => _loadRingkasan(showLoading: false),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Ringkasan Laboratorium',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Pantau ketersediaan alat, unit aktif dipinjam, dan pinjaman terlambat.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            _SummaryCard(
              key: const Key('card_total_jenis_alat'),
              title: 'Total Jenis Alat',
              value: totalJenisAlat,
              unitLabel: 'jenis',
              subtitle: 'Jumlah jenis alat terdaftar di laboratorium',
              icon: Icons.biotech_outlined,
              accentColor: AppTheme.primaryColor,
              iconBackground: AppTheme.primaryColor.withValues(alpha: 0.12),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            _SummaryCard(
              key: const Key('card_total_unit_dipinjam'),
              title: 'Alat Sedang Dipinjam',
              value: totalUnitDipinjam,
              unitLabel: 'unit',
              subtitle: 'Total unit aktif yang sedang dipinjam',
              icon: Icons.assignment_outlined,
              accentColor: AppTheme.infoColor,
              iconBackground: AppTheme.infoBackground,
            ),
            const SizedBox(height: AppTheme.spacingMd),
            _SummaryCard(
              key: const Key('card_total_terlambat'),
              title: 'Peminjaman Terlambat',
              value: totalTerlambat,
              unitLabel: 'transaksi',
              subtitle: totalTerlambat > 0
                  ? 'Pinjaman aktif yang melewati batas kembali'
                  : 'Tidak ada pinjaman aktif yang terlambat',
              icon: totalTerlambat > 0
                  ? Icons.warning_amber_rounded
                  : Icons.check_circle_outline,
              accentColor: totalTerlambat > 0
                  ? AppTheme.dangerColor
                  : AppTheme.successColor,
              iconBackground: totalTerlambat > 0
                  ? AppTheme.dangerBackground
                  : AppTheme.successBackground,
            ),
            if (isEmptyData) ...[
              const SizedBox(height: AppTheme.spacingLg),
              const Card(
                child: EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'Belum ada data laboratorium',
                  message: 'Tambahkan data alat, peminjam, dan transaksi peminjaman untuk melihat ringkasan aktivitas terbaru.',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    super.key,
    required this.title,
    required this.value,
    required this.unitLabel,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.iconBackground,
  });

  final String title;
  final int value;
  final String unitLabel;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final Color iconBackground;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(AppTheme.radius),
              ),
              child: Icon(icon, color: accentColor, size: 24),
            ),
            const SizedBox(width: AppTheme.spacingMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    children: [
                      Text(
                        '$value',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: accentColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        unitLabel,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppTheme.secondaryTextColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
