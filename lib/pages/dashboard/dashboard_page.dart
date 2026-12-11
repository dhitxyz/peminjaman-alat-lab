import 'package:flutter/material.dart';

import '../../widgets/empty_state.dart';

/// Halaman Dashboard (placeholder fondasi F1, diisi pada tahap D1/D2).
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: const EmptyState(
        icon: Icons.dashboard_outlined,
        title: 'Ringkasan Dashboard',
        message: 'Ringkasan jumlah alat, alat sedang dipinjam, dan peminjaman terlambat akan tersedia pada tahap Dashboard.',
      ),
    );
  }
}
