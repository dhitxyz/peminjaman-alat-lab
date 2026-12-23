import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Bar pencarian berbentuk pil dengan tombol filter bulat di kanan.
class SearchFilterBar extends StatelessWidget {
  const SearchFilterBar({
    super.key,
    required this.controller,
    required this.hintText,
    required this.hasQuery,
    required this.onChanged,
    required this.onClear,
    required this.onFilterTap,
    this.hasActiveFilter = false,
    this.searchKey,
    this.clearKey,
    this.filterKey,
  });

  final TextEditingController controller;
  final String hintText;
  final bool hasQuery;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final VoidCallback onFilterTap;
  final bool hasActiveFilter;
  final Key? searchKey;
  final Key? clearKey;
  final Key? filterKey;

  @override
  Widget build(BuildContext context) {
    final pillBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: BorderSide.none,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.pagePadding,
        AppTheme.spacingSm,
        AppTheme.pagePadding,
        AppTheme.spacingSm,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: SizedBox(
              height: 44,
              child: TextField(
                key: searchKey,
                controller: controller,
                textInputAction: TextInputAction.search,
                onChanged: onChanged,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppTheme.textColor,
                  fontWeight: FontWeight.w400,
                ),
                decoration: InputDecoration(
                  hintText: hintText,
                  hintStyle: const TextStyle(
                    fontSize: 14,
                    color: AppTheme.secondaryTextColor,
                    fontWeight: FontWeight.w400,
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF1F5F9),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: AppTheme.secondaryTextColor,
                  ),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 42,
                    minHeight: 44,
                  ),
                  suffixIcon: hasQuery
                      ? IconButton(
                          key: clearKey,
                          tooltip: 'Hapus Pencarian',
                          onPressed: onClear,
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppTheme.secondaryTextColor,
                          ),
                        )
                      : null,
                  border: pillBorder,
                  enabledBorder: pillBorder,
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(
                      color: AppTheme.primaryColor,
                      width: 1.4,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: hasActiveFilter
                ? AppTheme.primaryColor.withValues(alpha: 0.12)
                : const Color(0xFFF1F5F9),
            shape: const CircleBorder(),
            child: InkWell(
              key: filterKey,
              customBorder: const CircleBorder(),
              onTap: onFilterTap,
              child: SizedBox(
                width: 44,
                height: 44,
                child: Center(
                  child: Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: hasActiveFilter
                        ? AppTheme.primaryColor
                        : const Color(0xFF475569),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shell konsisten untuk modal filter di semua halaman daftar.
Future<void> showFilterOverlaySheet({
  required BuildContext context,
  required String title,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.surfaceColor,
    barrierColor: const Color(0x660F172A),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (BuildContext sheetContext) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTheme.subPageTitleStyle.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              builder(sheetContext),
            ],
          ),
        ),
      );
    },
  );
}
