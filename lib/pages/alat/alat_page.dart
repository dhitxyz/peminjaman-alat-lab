import 'package:flutter/material.dart';

import '../../database/alat_dao.dart';
import '../../models/alat.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/status_badge.dart';
import 'form_alat_page.dart';

/// Halaman Daftar Alat Laboratorium.
class AlatPage extends StatefulWidget {
  const AlatPage({super.key, this.dao = const AlatDao()});

  final AlatDao dao;

  @override
  State<AlatPage> createState() => _AlatPageState();
}

class _AlatPageState extends State<AlatPage> {
  final TextEditingController _searchController = TextEditingController();

  List<Alat> _daftarAlat = const <Alat>[];
  String _keyword = '';
  bool _isLoading = true;
  bool _isDeleting = false;
  String? _errorMessage;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _loadAlat();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAlat({bool showLoading = true}) async {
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
      final items = await widget.dao.getAllAlat(
        keyword: activeKeyword.isEmpty ? null : activeKeyword,
      );
      if (!mounted || currentRequestId != _requestId) return;
      setState(() {
        _daftarAlat = items;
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
    _loadAlat(showLoading: false);
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _keyword = '';
    });
    _loadAlat(showLoading: false);
  }

  String _formatErrorMessage(Object error) {
    if (error is StateError && error.message.trim().isNotEmpty) {
      return error.message;
    }
    return 'Data alat tidak dapat dimuat saat ini. Silakan coba lagi.';
  }

  Future<void> _handleTambahAlat() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (BuildContext context) => FormAlatPage(dao: widget.dao),
      ),
    );
    if (!mounted || saved != true) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Alat berhasil ditambahkan.')),
      );
    await _loadAlat(showLoading: false);
  }

  Future<void> _handleEditAlat(Alat alat) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (BuildContext context) =>
            FormAlatPage(alat: alat, dao: widget.dao),
      ),
    );
    if (!mounted || saved != true) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Data alat berhasil diperbarui.')),
      );
    await _loadAlat(showLoading: false);
  }

  Future<void> _handleDeleteAlat(Alat alat) async {
    final id = alat.id;
    if (id == null || _isDeleting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          scrollable: true,
          title: const Text('Hapus Alat?'),
          content: Text(
            'Apakah Anda yakin ingin menghapus "${alat.nama}" (${alat.kode})? '
            'Tindakan ini tidak dapat dibatalkan.',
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
      final dipakai = await widget.dao.isAlatDipakai(id);
      if (dipakai) {
        throw StateError(
          'Alat "${alat.nama}" tidak dapat dihapus karena sudah digunakan dalam riwayat peminjaman.',
        );
      }

      await widget.dao.deleteAlat(id);
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Alat "${alat.nama}" berhasil dihapus.')),
        );
      await _loadAlat(showLoading: false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
      });
      final message = error is StateError && error.message.trim().isNotEmpty
          ? error.message
          : 'Gagal menghapus data alat. Silakan coba lagi.';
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
              Text('Memuat data alat...'),
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return EmptyState.error(
        title: 'Gagal memuat data alat',
        message: _errorMessage,
        actionLabel: 'Coba Lagi',
        onAction: _loadAlat,
      );
    }

    if (_daftarAlat.isEmpty) {
      final activeKeyword = _keyword.trim();
      if (activeKeyword.isNotEmpty) {
        return EmptyState(
          icon: Icons.search_off_outlined,
          title: 'Alat tidak ditemukan',
          message: 'Tidak ada alat dengan nama atau kode "$activeKeyword".',
          actionLabel: 'Reset Pencarian',
          onAction: _clearSearch,
        );
      }

      return EmptyState(
        icon: Icons.biotech_outlined,
        title: 'Belum ada data alat',
        message: 'Tambahkan alat laboratorium agar dapat dikelola dan digunakan dalam peminjaman.',
        actionLabel: 'Tambah Alat',
        onAction: _handleTambahAlat,
      );
    }

    final activeKeyword = _keyword.trim();
    final summaryText = activeKeyword.isEmpty
        ? 'Menampilkan ${_daftarAlat.length} alat'
        : 'Ditemukan ${_daftarAlat.length} alat untuk "$activeKeyword"';

    return RefreshIndicator(
      onRefresh: () => _loadAlat(showLoading: false),
      child: ListView.separated(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppTheme.pagePadding,
          AppTheme.spacingSm,
          AppTheme.pagePadding,
          96,
        ),
        itemCount: _daftarAlat.length + 1,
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
          final alat = _daftarAlat[index - 1];
          return _AlatCard(
            alat: alat,
            onEdit: () => _handleEditAlat(alat),
            onDelete: _isDeleting ? null : () => _handleDeleteAlat(alat),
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
          hintText: 'Cari nama atau kode alat...',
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
        title: const Text('Daftar Alat'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: _isLoading ? null : _loadAlat,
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
        onPressed: _handleTambahAlat,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Alat'),
      ),
    );
  }
}

class _AlatCard extends StatelessWidget {
  const _AlatCard({
    required this.alat,
    required this.onEdit,
    required this.onDelete,
  });

  final Alat alat;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isStokKosong = alat.stok == 0;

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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Wrap(
                      spacing: AppTheme.spacingSm,
                      runSpacing: AppTheme.spacingSm,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withValues(
                              alpha: 0.10,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            alat.kode,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: AppTheme.accentColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        StatusBadge.fromStatus(alat.kondisi),
                        if (isStokKosong) const StatusBadge.stokKosong(),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Ubah Alat',
                    onPressed: onEdit,
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hapus Alat',
                    onPressed: onDelete,
                    icon: const Icon(
                      Icons.delete_outline,
                      color: AppTheme.dangerColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingSm),
              Text(alat.nama, style: theme.textTheme.titleMedium),
              const SizedBox(height: AppTheme.spacingSm),
              Wrap(
                spacing: AppTheme.spacingLg,
                runSpacing: AppTheme.spacingSm,
                children: <Widget>[
                  _MetaInfo(icon: Icons.category_outlined, text: alat.kategori),
                  _MetaInfo(
                    icon: Icons.inventory_2_outlined,
                    text: 'Stok: ${alat.stok} unit',
                    highlightNeutral: isStokKosong,
                  ),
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
  const _MetaInfo({
    required this.icon,
    required this.text,
    this.highlightNeutral = false,
  });

  final IconData icon;
  final String text;
  final bool highlightNeutral;

  @override
  Widget build(BuildContext context) {
    final color = highlightNeutral
        ? AppTheme.neutralColor
        : AppTheme.secondaryTextColor;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
