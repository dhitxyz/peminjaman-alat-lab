import 'package:flutter/material.dart';

import '../../widgets/empty_state.dart';

/// Halaman Daftar Peminjam (placeholder fondasi F1, dimiliki modul Peminjam).
class PeminjamPage extends StatelessWidget {
  const PeminjamPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Peminjam')),
      body: const EmptyState(
        icon: Icons.people_outline,
        title: 'Modul Data Peminjam',
        message: 'Daftar, pencarian, dan pengelolaan data peminjam akan tersedia pada tahap modul Peminjam.',
      ),
    );
  }
}
