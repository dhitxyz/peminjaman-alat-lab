import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Membuat route halaman form transparan (overlay sheet) sehingga halaman utama
/// tetap terlihat di bagian atas, sekaligus tetap merupakan halaman/route terpisah.
Route<T> createFormSheetRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    opaque: false,
    barrierDismissible: true,
    barrierColor: const Color(0x660F172A),
    transitionDuration: const Duration(milliseconds: 260),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
    ) => page,
    transitionsBuilder:
        (
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
          Widget child,
        ) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          );
        },
  );
}

/// Kerangka form bergaya sheet melengkung dari bawah dengan latar atas tembus pandang,
/// input soft-pill, dan tinggi menyesuaikan isi (tanpa ruang kosong berlebih).
class FormOverlayShell extends StatelessWidget {
  const FormOverlayShell({
    super.key,
    this.title,
    required this.child,
    this.bottomAction,
    this.canDismiss = true,
  });

  final String? title;
  final Widget child;
  final Widget? bottomAction;
  final bool canDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxSheetHeight = MediaQuery.sizeOf(context).height * 0.88;

    final pillBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTheme.inputRadius),
      borderSide: BorderSide.none,
    );

    final sheetTheme = theme.copyWith(
      focusColor: AppTheme.primaryColor.withValues(alpha: 0.08),
      hoverColor: AppTheme.primaryColor.withValues(alpha: 0.06),
      highlightColor: AppTheme.primaryColor.withValues(alpha: 0.08),
      splashColor: AppTheme.primaryColor.withValues(alpha: 0.10),
      textTheme: theme.textTheme.copyWith(
        bodyLarge: theme.textTheme.bodyLarge?.copyWith(
          fontSize: 14,
          color: AppTheme.textColor,
        ),
        titleMedium: theme.textTheme.titleMedium?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: AppTheme.textColor,
        ),
      ),
      inputDecorationTheme: theme.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: const Color(0xFFF1F5F9),
        floatingLabelBehavior: FloatingLabelBehavior.never,
        labelStyle: const TextStyle(fontSize: 14, color: Color(0xFF64748B)),
        hintStyle: const TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
        errorStyle: const TextStyle(fontSize: 12, color: AppTheme.dangerColor),
        errorMaxLines: 2,
        prefixIconColor: const Color(0xFF64748B),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 13,
        ),
        border: pillBorder,
        enabledBorder: pillBorder,
        disabledBorder: pillBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTheme.inputRadius),
          borderSide: const BorderSide(
            color: AppTheme.primaryColor,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTheme.inputRadius),
          borderSide: const BorderSide(color: AppTheme.dangerColor, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTheme.inputRadius),
          borderSide: const BorderSide(color: AppTheme.dangerColor, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: true,
      body: Column(
        children: <Widget>[
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: canDismiss ? () => Navigator.of(context).maybePop() : null,
              child: const SizedBox.expand(),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxSheetHeight),
            child: Theme(
              data: sheetTheme,
              child: Material(
                color: AppTheme.surfaceColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                clipBehavior: Clip.antiAlias,
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const SizedBox(height: 10),
                      Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      if (title != null && title!.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                          child: Text(
                            title!,
                            textAlign: TextAlign.center,
                            style: AppTheme.subPageTitleStyle.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      else
                        const SizedBox(height: 12),
                      Flexible(
                        child: SingleChildScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                          child: child,
                        ),
                      ),
                      if (bottomAction != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                          child: SizedBox(
                            width: double.infinity,
                            child: bottomAction,
                          ),
                        ),
                    ],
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

/// Pilihan dropdown bergaya dialog mengambang yang tidak melebar ke tepi layar.
class AppPickerOption<T> {
  const AppPickerOption({required this.value, required this.label});

  final T value;
  final String label;
}

class AppPickerField<T> extends StatelessWidget {
  const AppPickerField({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    required this.sheetTitle,
    this.hintText,
    this.prefixIcon,
    this.validator,
    this.enabled = true,
  });

  final T? value;
  final List<AppPickerOption<T>> options;
  final ValueChanged<T?>? onChanged;
  final String sheetTitle;
  final String? hintText;
  final IconData? prefixIcon;
  final FormFieldValidator<T>? validator;
  final bool enabled;

  String? get _selectedLabel {
    if (value == null) return null;
    for (final option in options) {
      if (option.value == value) return option.label;
    }
    return null;
  }

  Future<void> _openPicker(
    BuildContext context,
    FormFieldState<T> field,
  ) async {
    FocusScope.of(context).unfocus();
    final picked = await showDialog<T>(
      context: context,
      barrierColor: const Color(0x550F172A),
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: AppTheme.surfaceColor,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 32,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 380),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      sheetTitle,
                      textAlign: TextAlign.center,
                      style: AppTheme.subPageTitleStyle.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: options.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 4),
                      itemBuilder: (BuildContext context, int index) {
                        final option = options[index];
                        final isSelected = option.value == value;
                        return Material(
                          color: isSelected
                              ? AppTheme.primaryColor.withValues(alpha: 0.1)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () =>
                                Navigator.of(dialogContext).pop(option.value),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      option.label,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: isSelected
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                        color: isSelected
                                            ? AppTheme.primaryColor
                                            : AppTheme.textColor,
                                      ),
                                    ),
                                  ),
                                  if (isSelected)
                                    const Icon(
                                      Icons.check_rounded,
                                      size: 18,
                                      color: AppTheme.primaryColor,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (picked == null) return;
    field.didChange(picked);
    onChanged?.call(picked);
  }

  @override
  Widget build(BuildContext context) {
    return FormField<T>(
      initialValue: value,
      validator: validator,
      builder: (FormFieldState<T> field) {
        final label = _selectedLabel;
        final hasError = field.hasError;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Material(
              color: const Color(0xFFF1F5F9),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.inputRadius),
                side: hasError
                    ? const BorderSide(color: AppTheme.dangerColor, width: 1.2)
                    : BorderSide.none,
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppTheme.inputRadius),
                onTap: enabled && onChanged != null
                    ? () => _openPicker(context, field)
                    : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  child: Row(
                    children: <Widget>[
                      if (prefixIcon != null) ...<Widget>[
                        Icon(
                          prefixIcon,
                          size: 20,
                          color: const Color(0xFF64748B),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Text(
                          label ?? hintText ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: label != null
                                ? FontWeight.w500
                                : FontWeight.w400,
                            color: label != null
                                ? AppTheme.textColor
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: Color(0xFF64748B),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (hasError && field.errorText != null)
              Padding(
                padding: const EdgeInsets.only(left: 14, top: 6),
                child: Text(
                  field.errorText!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.dangerColor,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
