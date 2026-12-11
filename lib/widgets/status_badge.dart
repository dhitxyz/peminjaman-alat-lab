import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Jenis status standar sesuai kontrak warna UI.
enum StatusBadgeType {
  baik,
  dikembalikan,
  dipinjam,
  terlambat,
  rusak,
  stokKosong,
}

/// Badge status bersama dengan warna dan teks eksplisit yang mudah dibaca.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, required this.type});

  const StatusBadge.baik({super.key, this.label = 'Baik'})
    : type = StatusBadgeType.baik;

  const StatusBadge.dikembalikan({super.key, this.label = 'Dikembalikan'})
    : type = StatusBadgeType.dikembalikan;

  const StatusBadge.dipinjam({super.key, this.label = 'Dipinjam'})
    : type = StatusBadgeType.dipinjam;

  const StatusBadge.terlambat({super.key, this.label = 'Terlambat'})
    : type = StatusBadgeType.terlambat;

  const StatusBadge.rusak({super.key, this.label = 'Rusak'})
    : type = StatusBadgeType.rusak;

  const StatusBadge.stokKosong({super.key, this.label = 'Stok Kosong'})
    : type = StatusBadgeType.stokKosong;

  /// Membuat badge otomatis dari nilai teks status standar.
  factory StatusBadge.fromStatus(String status, {Key? key, String? label}) {
    final normalized = status.trim().toLowerCase();
    final resolvedType = switch (normalized) {
      'baik' => StatusBadgeType.baik,
      'dikembalikan' => StatusBadgeType.dikembalikan,
      'dipinjam' => StatusBadgeType.dipinjam,
      'terlambat' => StatusBadgeType.terlambat,
      'rusak' => StatusBadgeType.rusak,
      'stok kosong' || 'kosong' || 'habis' => StatusBadgeType.stokKosong,
      _ => StatusBadgeType.stokKosong,
    };
    return StatusBadge(
      key: key,
      label: label ?? status.trim(),
      type: resolvedType,
    );
  }

  final String label;
  final StatusBadgeType type;

  Color get foregroundColor {
    switch (type) {
      case StatusBadgeType.baik:
      case StatusBadgeType.dikembalikan:
        return AppTheme.successColor;
      case StatusBadgeType.dipinjam:
        return AppTheme.infoColor;
      case StatusBadgeType.terlambat:
      case StatusBadgeType.rusak:
        return AppTheme.dangerColor;
      case StatusBadgeType.stokKosong:
        return AppTheme.neutralColor;
    }
  }

  Color get backgroundColor {
    switch (type) {
      case StatusBadgeType.baik:
      case StatusBadgeType.dikembalikan:
        return AppTheme.successBackground;
      case StatusBadgeType.dipinjam:
        return AppTheme.infoBackground;
      case StatusBadgeType.terlambat:
      case StatusBadgeType.rusak:
        return AppTheme.dangerBackground;
      case StatusBadgeType.stokKosong:
        return AppTheme.neutralBackground;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: foregroundColor.withValues(alpha: 0.30)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: foregroundColor, fontWeight: FontWeight.w600),
      ),
    );
  }
}
