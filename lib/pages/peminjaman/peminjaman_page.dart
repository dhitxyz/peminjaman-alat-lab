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

enum _FilterStatusPeminjaman { semua, dipinjam, terlambat, dikembalikan }

class _PeminjamanPageState extends State<PeminjamanPage> {
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _daftarPeminjaman = const <Map<String, dynamic>>[];
  String _keyword = '';
  _FilterStatusPeminjaman _selectedFilter = _FilterStatusPeminjaman.semua;
  bool _isLoading = true;
  bool _isNavigating = false;
  String? _errorMessage;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _loadPeminjaman();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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

  int _hitungHariTerlambatAman({
    required String status,
    required String batasKembali,
  }) {
    if (status != PeminjamanDao.statusDipinjam) {
      return 0;
    }
    try {
      return DateHelper.hitungHariTerlambat(
        batasKembali,
        status: status,
        hariIni: widget.hariIni,
      );
    } on FormatException {
      return 0;
    }
  }

  List<Map<String, dynamic>> get _filteredPeminjaman {
    final query = _keyword.trim().toLowerCase();
    return _daftarPeminjaman.where((row) {
      final status =
          (row['status'] as String?)?.trim() ?? PeminjamanDao.statusDipinjam;
      final batasKembali = (row['batas_kembali'] as String?)?.trim() ?? '';
      final isTerlambat =
          _hitungHariTerlambatAman(status: status, batasKembali: batasKembali) >
          0;

      final matchesFilter = switch (_selectedFilter) {
        _FilterStatusPeminjaman.semua => true,
        _FilterStatusPeminjaman.dipinjam =>
          status == PeminjamanDao.statusDipinjam && !isTerlambat,
        _FilterStatusPeminjaman.terlambat =>
          status == PeminjamanDao.statusDipinjam && isTerlambat,
        _FilterStatusPeminjaman.dikembalikan =>
          status == PeminjamanDao.statusDikembalikan,
      };
      if (!matchesFilter) return false;

      if (query.isEmpty) return true;
      final namaAlat = ((row['nama_alat'] as String?) ?? '').toLowerCase();
      final namaPeminjam = ((row['nama_peminjam'] as String?) ?? '')
          .toLowerCase();
      return namaAlat.contains(query) || namaPeminjam.contains(query);
    }).toList();
  }

  bool get _hasActiveFilterOrSearch =>
      _selectedFilter != _FilterStatusPeminjaman.semua ||
      _keyword.trim().isNotEmpty;

  void _resetFilterAndSearch() {
    _searchController.clear();
    setState(() {
      _keyword = '';
      _selectedFilter = _FilterStatusPeminjaman.semua;
    });
  }

  StatusBadge _buildStatusBadge({
    required String status,
    required String batasKembali,
  }) {
    if (status == PeminjamanDao.statusDikembalikan) {
      return const StatusBadge.dikembalikan();
    }

    final hariTerlambat = _hitungHariTerlambatAman(
      status: status,
      batasKembali: batasKembali,
    );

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

    final filtered = _filteredPeminjaman;

    return Column(
      children: [
        _buildSearchAndFilterBar(context),
        Expanded(child: _buildListContent(context, filtered)),
      ],
    );
  }

  Widget _buildSearchAndFilterBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.pagePadding,
        AppTheme.pagePadding,
        AppTheme.pagePadding,
        AppTheme.spacingSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('search_peminjaman'),
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: (String value) {
              setState(() {
                _keyword = value;
              });
            },
            decoration: InputDecoration(
              hintText: 'Cari nama alat atau peminjam...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _keyword.isNotEmpty
                  ? IconButton(
                      key: const Key('clear_search_peminjaman'),
                      tooltip: 'Hapus pencarian',
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _keyword = '';
                        });
                      },
                      icon: const Icon(Icons.clear),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: AppTheme.spacingMd),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip(
                  key: const Key('filter_semua'),
                  label: 'Semua',
                  filter: _FilterStatusPeminjaman.semua,
                ),
                const SizedBox(width: AppTheme.spacingSm),
                _buildFilterChip(
                  key: const Key('filter_dipinjam'),
                  label: 'Dipinjam',
                  filter: _FilterStatusPeminjaman.dipinjam,
                ),
                const SizedBox(width: AppTheme.spacingSm),
                _buildFilterChip(
                  key: const Key('filter_terlambat'),
                  label: 'Terlambat',
                  filter: _FilterStatusPeminjaman.terlambat,
                ),
                const SizedBox(width: AppTheme.spacingSm),
                _buildFilterChip(
                  key: const Key('filter_dikembalikan'),
                  label: 'Dikembalikan',
                  filter: _FilterStatusPeminjaman.dikembalikan,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required Key key,
    required String label,
    required _FilterStatusPeminjaman filter,
  }) {
    final isSelected = _selectedFilter == filter;
    return ChoiceChip(
      key: key,
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        if (_selectedFilter == filter) return;
        setState(() {
          _selectedFilter = filter;
        });
      },
    );
  }

  Widget _buildListContent(
    BuildContext context,
    List<Map<String, dynamic>> filtered,
  ) {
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

    if (filtered.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _loadPeminjaman(showLoading: false),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: EmptyState(
                  icon: Icons.search_off_outlined,
                  title: 'Transaksi tidak ditemukan',
                  message: _hasActiveFilterOrSearch
                      ? 'Tidak ada transaksi yang cocok dengan filter atau pencarian saat ini.'
                      : 'Belum ada data transaksi yang dapat ditampilkan.',
                  actionLabel: _hasActiveFilterOrSearch ? 'Reset Filter' : null,
                  onAction: _hasActiveFilterOrSearch
                      ? _resetFilterAndSearch
                      : null,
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
        key: const Key('list_peminjaman'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppTheme.pagePadding,
          AppTheme.spacingSm,
          AppTheme.pagePadding,
          88,
        ),
        itemCount: filtered.length,
        separatorBuilder: (BuildContext context, int index) =>
            const SizedBox(height: AppTheme.spacingMd),
        itemBuilder: (BuildContext context, int index) {
          return _buildTransaksiCard(context, filtered[index]);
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
