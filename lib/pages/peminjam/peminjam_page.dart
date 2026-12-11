import 'package:flutter/material.dart';

import '../../database/peminjam_dao.dart';
import '../../models/peminjam.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';
import 'form_peminjam_page.dart';

/// Halaman Daftar Peminjam Laboratorium.
class PeminjamPage extends StatefulWidget {
  const PeminjamPage({super.key, this.dao = const PeminjamDao()});

  final PeminjamDao dao;

  @override
  State<PeminjamPage> createState() => _PeminjamPageState();
}

class _PeminjamPageState extends State<PeminjamPage> {
  final TextEditingController _searchController = TextEditingController();

  List<Peminjam> _daftarPeminjam = const <Peminjam>[];
  String _keyword = '';
  bool _isLoading = true;
  bool _isDeleting = false;
  String? _errorMessage;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _loadPeminjam();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPeminjam({bool showLoading = true}) async {
    final currentRequestId = ++_requestId;
    final activeKeyword = _keyword.trim();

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
      final items = await widget.dao.getAllPeminjam(
        keyword: activeKeyword.isEmpty ? null : activeKeyword,
      );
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

  void _handleSearchChanged(String value) {
    setState(() {
      _keyword = value;
    });
    _loadPeminjam(showLoading: false);
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _keyword = '';
    });
    _loadPeminjam(showLoading: false);
  }

  String _formatErrorMessage(Object error) {
    if (error is StateError && error.message.trim().isNotEmpty) {
      return error.message;
    }
    return 'Data peminjam tidak dapat dimuat saat ini. Silakan coba lagi.';
  }

  Future<void> _handleTambahPeminjam() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (BuildContext context) => FormPeminjamPage(dao: widget.dao),
      ),
    );
    if (!mounted || saved != true) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Peminjam berhasil ditambahkan.')),
      );
    await _loadPeminjam(showLoading: false);
  }

  Future<void> _handleEditPeminjam(Peminjam peminjam) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (BuildContext context) =>
            FormPeminjamPage(peminjam: peminjam, dao: widget.dao),
      ),
    );
    if (!mounted || saved != true) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Data peminjam berhasil diperbarui.')),
      );
    await _loadPeminjam(showLoading: false);
  }

  Future<void> _handleDeletePeminjam(Peminjam peminjam) async {
    final id = peminjam.id;
    if (id == null || _isDeleting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          scrollable: true,
          title: const Text('Hapus Peminjam?'),
          content: Text(
            'Apakah Anda yakin ingin menghapus "${peminjam.nama}" '
            '(NIM: ${peminjam.nim})? Tindakan ini tidak dapat dibatalkan.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.dangerColor,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    setState(() {
      _isDeleting = true;
    });

    try {
      final punyaRiwayat = await widget.dao.isPeminjamPunyaRiwayat(id);
      if (punyaRiwayat) {
        throw StateError(
          'Peminjam "${peminjam.nama}" tidak dapat dihapus karena sudah memiliki riwayat peminjaman.',
        );
      }

      await widget.dao.deletePeminjam(id);
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Peminjam "${peminjam.nama}" berhasil dihapus.'),
          ),
        );
      await _loadPeminjam(showLoading: false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
      });
      final message = error is StateError && error.message.trim().isNotEmpty
          ? error.message
          : 'Gagal menghapus data peminjam. Silakan coba lagi.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: AppTheme.dangerColor,
          ),
        );
    }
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
      final activeKeyword = _keyword.trim();
      if (activeKeyword.isNotEmpty) {
        return EmptyState(
          icon: Icons.search_off_outlined,
          title: 'Peminjam tidak ditemukan',
          message: 'Tidak ada peminjam dengan nama atau NIM "$activeKeyword".',
          actionLabel: 'Reset Pencarian',
          onAction: _clearSearch,
        );
      }

      return EmptyState(
        icon: Icons.people_outline,
        title: 'Belum ada data peminjam',
        message: 'Tambahkan data peminjam laboratorium agar dapat digunakan dalam transaksi peminjaman.',
        actionLabel: 'Tambah Peminjam',
        onAction: _handleTambahPeminjam,
      );
    }

    final activeKeyword = _keyword.trim();
    final summaryText = activeKeyword.isEmpty
        ? 'Menampilkan ${_daftarPeminjam.length} peminjam'
        : 'Ditemukan ${_daftarPeminjam.length} peminjam untuk "$activeKeyword"';

    return RefreshIndicator(
      onRefresh: () => _loadPeminjam(showLoading: false),
      child: ListView.separated(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppTheme.pagePadding,
          AppTheme.spacingSm,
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
              summaryText,
              style: Theme.of(context).textTheme.bodySmall,
            );
          }
          final peminjam = _daftarPeminjam[index - 1];
          return _PeminjamCard(
            peminjam: peminjam,
            onEdit: () => _handleEditPeminjam(peminjam),
            onDelete: _isDeleting
                ? null
                : () => _handleDeletePeminjam(peminjam),
          );
        },
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.pagePadding,
        AppTheme.pagePadding,
        AppTheme.pagePadding,
        AppTheme.spacingSm,
      ),
      child: TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        onChanged: _handleSearchChanged,
        decoration: InputDecoration(
          hintText: 'Cari nama atau NIM peminjam...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _keyword.isNotEmpty
              ? IconButton(
                  tooltip: 'Hapus Pencarian',
                  onPressed: _clearSearch,
                  icon: const Icon(Icons.clear),
                )
              : null,
        ),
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
      body: Column(
        children: <Widget>[
          _buildSearchBar(),
          Expanded(child: _buildBody()),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _handleTambahPeminjam,
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Tambah Peminjam'),
      ),
    );
  }
}

class _PeminjamCard extends StatelessWidget {
  const _PeminjamCard({
    required this.peminjam,
    required this.onEdit,
    required this.onDelete,
  });

  final Peminjam peminjam;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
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
                    ),
                  ),
                  IconButton(
                    tooltip: 'Ubah Peminjam',
                    onPressed: onEdit,
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hapus Peminjam',
                    onPressed: onDelete,
                    icon: const Icon(
                      Icons.delete_outline,
                      color: AppTheme.dangerColor,
                    ),
                  ),
                ],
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
