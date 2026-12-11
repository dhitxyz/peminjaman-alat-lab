import 'package:flutter/material.dart';

import '../../database/peminjam_dao.dart';
import '../../models/peminjam.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';

/// Halaman Daftar Peminjam Laboratorium.
class PeminjamPage extends StatefulWidget {
  const PeminjamPage({
    super.key,
    this.dao = const PeminjamDao(),
    this.onTambahPeminjam,
  });

  final PeminjamDao dao;
  final Future<bool?> Function(BuildContext context)? onTambahPeminjam;

  @override
  State<PeminjamPage> createState() => _PeminjamPageState();
}

class _PeminjamPageState extends State<PeminjamPage> {
  List<Peminjam> _daftarPeminjam = const <Peminjam>[];
  bool _isLoading = true;
  String? _errorMessage;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _loadPeminjam();
  }

  Future<void> _loadPeminjam({bool showLoading = true}) async {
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
      final items = await widget.dao.getAllPeminjam();
      if (!mounted || currentRequestId != _requestId) return;
      setState(() {
        _daftarPeminjam = items;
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
    return 'Data peminjam tidak dapat dimuat saat ini. Silakan coba lagi.';
  }

  Future<void> _handleTambahPeminjam() async {
    final handler = widget.onTambahPeminjam;
    if (handler != null) {
      final saved = await handler(context);
      if (!mounted || saved != true) return;
      await _loadPeminjam(showLoading: false);
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Form tambah peminjam akan tersedia pada tahap B4.'),
        ),
      );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(AppTheme.pagePadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              CircularProgressIndicator(),
              SizedBox(height: AppTheme.spacingMd),
              Text('Memuat data peminjam...'),
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return EmptyState.error(
        title: 'Gagal memuat data peminjam',
        message: _errorMessage,
        actionLabel: 'Coba Lagi',
        onAction: _loadPeminjam,
      );
    }

    if (_daftarPeminjam.isEmpty) {
      return EmptyState(
        icon: Icons.people_outline,
        title: 'Belum ada data peminjam',
        message: 'Tambahkan data peminjam laboratorium agar dapat digunakan dalam transaksi peminjaman.',
        actionLabel: 'Tambah Peminjam',
        onAction: _handleTambahPeminjam,
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadPeminjam(showLoading: false),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppTheme.pagePadding,
          AppTheme.pagePadding,
          AppTheme.pagePadding,
          96,
        ),
        itemCount: _daftarPeminjam.length + 1,
        separatorBuilder: (BuildContext context, int index) => SizedBox(
          height: index == 0 ? AppTheme.spacingSm : AppTheme.spacingMd,
        ),
        itemBuilder: (BuildContext context, int index) {
          if (index == 0) {
            return Text(
              'Menampilkan ${_daftarPeminjam.length} peminjam',
              style: Theme.of(context).textTheme.bodySmall,
            );
          }
          final peminjam = _daftarPeminjam[index - 1];
          return _PeminjamCard(peminjam: peminjam);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Peminjam'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: _isLoading ? null : _loadPeminjam,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _handleTambahPeminjam,
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Tambah Peminjam'),
      ),
    );
  }
}

class _PeminjamCard extends StatelessWidget {
  const _PeminjamCard({required this.peminjam});

  final Peminjam peminjam;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'NIM: ${peminjam.nim}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppTheme.accentColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(peminjam.nama, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppTheme.spacingSm),
            Wrap(
              spacing: AppTheme.spacingLg,
              runSpacing: AppTheme.spacingSm,
              children: <Widget>[
                _MetaInfo(icon: Icons.school_outlined, text: peminjam.prodi),
                _MetaInfo(icon: Icons.phone_outlined, text: peminjam.noHp),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaInfo extends StatelessWidget {
  const _MetaInfo({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 16, color: AppTheme.secondaryTextColor),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppTheme.secondaryTextColor),
          ),
        ),
      ],
    );
  }
}
