import 'package:flutter/material.dart';

import '../../widgets/empty_state.dart';

/// Halaman Daftar Peminjaman (placeholder fondasi F1, dimiliki modul Peminjaman).
class PeminjamanPage extends StatelessWidget {
  const PeminjamanPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Peminjaman')),
      body: const EmptyState(
        icon: Icons.assignment_outlined,
        title: 'Modul Transaksi Peminjaman',
        message: 'Daftar transaksi, peminjaman baru, dan pengembalian alat akan tersedia pada tahap modul Peminjaman.',
      ),
    );
  }
}
