import 'package:flutter/material.dart';

import '../../widgets/empty_state.dart';

/// Halaman Daftar Alat (placeholder fondasi F1, dimiliki modul Alat).
class AlatPage extends StatelessWidget {
  const AlatPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Alat')),
      body: const EmptyState(
        icon: Icons.biotech_outlined,
        title: 'Modul Alat Laboratorium',
        message: 'Daftar, pencarian, dan pengelolaan data alat akan tersedia pada tahap modul Alat.',
      ),
    );
  }
}
