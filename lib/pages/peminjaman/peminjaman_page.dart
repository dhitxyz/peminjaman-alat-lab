import 'package:flutter/material.dart';

import '../../database/alat_dao.dart';
import '../../database/peminjam_dao.dart';
import '../../database/peminjaman_dao.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_helper.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/form_section_card.dart';
import '../../widgets/search_filter_bar.dart';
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
    this.showFloatingActionButton = true,
  });

  final PeminjamanDao dao;
  final AlatDao alatDao;
  final PeminjamDao peminjamDao;
  final DateTime? hariIni;
  final bool showFloatingActionButton;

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

  ({String text, Color color}) _durasiInfo({
    required String status,
    required String tglPinjam,
    required String batasKembali,
    required String? tglKembali,
    required bool isLate,
    required String lateLabel,
  }) {
    if (isLate) {
      return (text: lateLabel, color: AppTheme.dangerColor);
    }

    if (status == PeminjamanDao.statusDikembalikan) {
      try {
        final today = DateHelper.today(now: widget.hariIni);
        final returned = DateHelper.parseIso(
          (tglKembali != null && tglKembali.isNotEmpty)
              ? tglKembali
              : batasKembali,
        );
        final daysAgo = today.difference(returned).inDays;
        final label = daysAgo <= 0
            ? 'Dikembalikan hari ini'
            : 'Dikembalikan $daysAgo hari lalu';
        return (text: label, color: AppTheme.successColor);
      } on FormatException {
        return (text: 'Dikembalikan', color: AppTheme.successColor);
      }
    }

    try {
      final today = DateHelper.today(now: widget.hariIni);
      final due = DateHelper.parseIso(batasKembali);
      final sisaHari = due.difference(today).inDays;
      if (sisaHari <= 0) {
        return (text: 'Batas hari ini', color: AppTheme.warningColor);
      }
      return (text: 'Sisa $sisaHari hari lagi', color: AppTheme.primaryColor);
    } on FormatException {
      return (text: 'Sedang dipinjam', color: AppTheme.primaryColor);
    }
  }

  String _formatTanggalAman(String isoDate) {
    try {
      return DateHelper.formatDisplay(isoDate);
    } on FormatException {
      return isoDate;
    }
  }

  List<Map<String, dynamic>> get _filteredPeminjaman {
    final query = _keyword.trim().toLowerCase();
    return _daftarPeminjaman.where((row) {
      final status =
          (row['status'] as String?)?.trim() ?? PeminjamanDao.statusDipinjam;
      final batasKembali = (row['batas_kembali'] as String?)?.trim() ?? '';
      final statusTampil = DateHelper.statusTampilan(
        status: status,
        batasKembali: batasKembali,
        hariIni: widget.hariIni,
      );

      final matchesFilter = switch (_selectedFilter) {
        _FilterStatusPeminjaman.semua => true,
        _FilterStatusPeminjaman.dipinjam => statusTampil == 'Dipinjam',
        _FilterStatusPeminjaman.terlambat => statusTampil == 'Terlambat',
        _FilterStatusPeminjaman.dikembalikan => statusTampil == 'Dikembalikan',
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

  ({Color bg, Color fg, String label, bool isLate}) _statusVisual({
    required String status,
    required String batasKembali,
  }) {
    final statusTampil = DateHelper.statusTampilan(
      status: status,
      batasKembali: batasKembali,
      hariIni: widget.hariIni,
    );
    final label = DateHelper.labelStatusTampilan(
      status: status,
      batasKembali: batasKembali,
      hariIni: widget.hariIni,
    );
    switch (statusTampil) {
      case 'Terlambat':
        return (
          bg: AppTheme.dangerBackground,
          fg: AppTheme.dangerColor,
          label: label,
          isLate: true,
        );
      case 'Dikembalikan':
        return (
          bg: AppTheme.successBackground,
          fg: AppTheme.successColor,
          label: label,
          isLate: false,
        );
      default:
        return (
          bg: AppTheme.infoBackground,
          fg: AppTheme.infoColor,
          label: label,
          isLate: false,
        );
    }
  }

  Future<void> _handleTambahPeminjaman() async {
    if (_isNavigating) return;
    _isNavigating = true;
    try {
      final saved = await Navigator.of(context).push<bool>(
        createFormSheetRoute<bool>(
          FormPeminjamanPage(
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
        createFormSheetRoute<bool>(
          DetailPeminjamanPage(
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
      floatingActionButton: widget.showFloatingActionButton
          ? FloatingActionButton.extended(
              key: const Key('fab_tambah_peminjaman'),
              onPressed: _handleTambahPeminjaman,
              tooltip: 'Tambah Peminjaman',
              icon: const Icon(Icons.add),
              label: const Text('Pinjam'),
            )
          : null,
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

  Future<void> _showFilterSheet() {
    return showFilterOverlaySheet(
      context: context,
      title: 'Filter Status',
      builder: (BuildContext sheetContext) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _buildFilterChip(
                  key: const Key('filter_semua'),
                  label: 'Semua',
                  filter: _FilterStatusPeminjaman.semua,
                  sheetContext: sheetContext,
                ),
                _buildFilterChip(
                  key: const Key('filter_dipinjam'),
                  label: 'Dipinjam',
                  filter: _FilterStatusPeminjaman.dipinjam,
                  sheetContext: sheetContext,
                ),
                _buildFilterChip(
                  key: const Key('filter_terlambat'),
                  label: 'Terlambat',
                  filter: _FilterStatusPeminjaman.terlambat,
                  sheetContext: sheetContext,
                ),
                _buildFilterChip(
                  key: const Key('filter_dikembalikan'),
                  label: 'Dikembalikan',
                  filter: _FilterStatusPeminjaman.dikembalikan,
                  sheetContext: sheetContext,
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildSearchAndFilterBar(BuildContext context) {
    return SearchFilterBar(
      searchKey: const Key('search_peminjaman'),
      clearKey: const Key('clear_search_peminjaman'),
      filterKey: const Key('filter_button_peminjaman'),
      controller: _searchController,
      hintText: 'Cari nama alat atau peminjam...',
      hasQuery: _keyword.isNotEmpty,
      hasActiveFilter: _selectedFilter != _FilterStatusPeminjaman.semua,
      onChanged: (String value) {
        setState(() {
          _keyword = value;
        });
      },
      onClear: () {
        _searchController.clear();
        setState(() {
          _keyword = '';
        });
      },
      onFilterTap: _showFilterSheet,
    );
  }

  Widget _buildFilterChip({
    required Key key,
    required String label,
    required _FilterStatusPeminjaman filter,
    required BuildContext sheetContext,
  }) {
    final isSelected = _selectedFilter == filter;
    return ChoiceChip(
      key: key,
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        if (_selectedFilter != filter) {
          setState(() {
            _selectedFilter = filter;
          });
        }
        Navigator.of(sheetContext).pop();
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
                child: EmptyState(
                  icon: Icons.assignment_outlined,
                  title: 'Belum ada transaksi peminjaman',
                  message: 'Daftar transaksi peminjaman alat laboratorium akan tampil di sini.',
                  actionLabel: 'Tambah Peminjaman',
                  onAction: _handleTambahPeminjaman,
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

    final terlambat = <Map<String, dynamic>>[];
    final dipinjam = <Map<String, dynamic>>[];
    final dikembalikan = <Map<String, dynamic>>[];

    for (final row in filtered) {
      final status =
          (row['status'] as String?)?.trim() ?? PeminjamanDao.statusDipinjam;
      final batasKembali = (row['batas_kembali'] as String?)?.trim() ?? '';
      final statusTampil = DateHelper.statusTampilan(
        status: status,
        batasKembali: batasKembali,
        hariIni: widget.hariIni,
      );
      if (statusTampil == 'Terlambat') {
        terlambat.add(row);
      } else if (statusTampil == 'Dikembalikan') {
        dikembalikan.add(row);
      } else {
        dipinjam.add(row);
      }
    }

    final groups = <List<Map<String, dynamic>>>[
      if (terlambat.isNotEmpty) terlambat,
      if (dipinjam.isNotEmpty) dipinjam,
      if (dikembalikan.isNotEmpty) dikembalikan,
    ];

    final listChildren = <Widget>[];
    for (var g = 0; g < groups.length; g++) {
      final group = groups[g];
      for (var i = 0; i < group.length; i++) {
        listChildren.add(_buildTransaksiCard(context, group[i]));
        if (i < group.length - 1) {
          listChildren.add(const SizedBox(height: 10));
        }
      }
      if (g < groups.length - 1) {
        listChildren.add(
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 14),
            child: Divider(height: 1, color: Color(0xFFE2E8F0)),
          ),
        );
      }
    }

    return RefreshIndicator(
      onRefresh: () => _loadPeminjaman(showLoading: false),
      child: ListView(
        key: const Key('list_peminjaman'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppTheme.pagePadding,
          AppTheme.spacingSm,
          AppTheme.pagePadding,
          96,
        ),
        children: listChildren,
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

    final visual = _statusVisual(status: status, batasKembali: batasKembali);
    final durasi = _durasiInfo(
      status: status,
      tglPinjam: tglPinjam,
      batasKembali: batasKembali,
      tglKembali: tglKembali,
      isLate: visual.isLate,
      lateLabel: visual.label,
    );
    final isReturned = tglKembali != null && tglKembali.isNotEmpty;
    final rightDateLabel = isReturned ? 'Dikembalikan' : 'Batas Kembali';
    final rightDateValue = isReturned
        ? _formatTanggalAman(tglKembali)
        : _formatTanggalAman(batasKembali);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _handleOpenDetail(row),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          namaAlat,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 15.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$jumlah unit',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 13,
                          color: AppTheme.textColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          namaPeminjam,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 13,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        durasi.text,
                        maxLines: 1,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 11.5,
                          color: durasi.color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFC),
                border: Border(top: BorderSide(color: AppTheme.borderColor)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
                          _formatTanggalAman(tglPinjam),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12.5,
                            color: AppTheme.textColor,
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
                          rightDateLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 11,
                            color: AppTheme.secondaryTextColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          rightDateValue,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12.5,
                            color: visual.isLate
                                ? AppTheme.dangerColor
                                : AppTheme.textColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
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
