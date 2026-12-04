import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';

/// Pill-shaped selector opening a clean Material 3 rounded bottom-sheet picker.
class McDropdownField<T> extends StatelessWidget {
  const McDropdownField({
    super.key,
    required this.hintText,
    required this.items,
    required this.onChanged,
    this.value,
    this.prefixIcon,
    this.validator,
  });

  final String hintText;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final T? value;
  final IconData? prefixIcon;
  final String? Function(T?)? validator;

  static OutlineInputBorder _pillBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  String _extractItemText(DropdownMenuItem<T> item) {
    final child = item.child;
    if (child is Text) {
      return child.data ?? child.textSpan?.toPlainText() ?? '${item.value}';
    }
    return '${item.value}';
  }

  Future<void> _openPickerSheet(
    BuildContext context,
    FormFieldState<T> field,
    List<DropdownMenuItem<T>> dedupedItems,
    T? currentValue,
  ) async {
    FocusScope.of(context).unfocus();
    final picked = await showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusLg + 4),
        ),
      ),
      builder: (sheetCtx) => _McPickerSheet<T>(
        title: hintText,
        items: dedupedItems,
        selectedValue: currentValue,
        extractLabel: _extractItemText,
      ),
    );
    if (picked != null) {
      field.didChange(picked);
      onChanged?.call(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dedupedItems = <DropdownMenuItem<T>>[];
    final seenValues = <Object?>{};
    for (final item in items) {
      if (seenValues.add(item.value)) {
        dedupedItems.add(item);
      }
    }

    final matchingCount = value == null
        ? 0
        : dedupedItems.where((item) => item.value == value).length;
    final safeValue = matchingCount == 1 ? value : null;
    final hasItems = dedupedItems.isNotEmpty && onChanged != null;

    return FormField<T>(
      key: ValueKey<int>(
        Object.hash(safeValue, Object.hashAll(dedupedItems.map((e) => e.value))),
      ),
      initialValue: safeValue,
      validator: validator,
      builder: (field) {
        final effectiveValue = field.value;
        DropdownMenuItem<T>? selectedItem;
        if (effectiveValue != null) {
          for (final item in dedupedItems) {
            if (item.value == effectiveValue) {
              selectedItem = item;
              break;
            }
          }
        }

        return InkWell(
          onTap: hasItems
              ? () => _openPickerSheet(
                    context,
                    field,
                    dedupedItems,
                    selectedItem?.value,
                  )
              : null,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          child: InputDecorator(
            isEmpty: selectedItem == null,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.surface,
              errorText: field.errorText,
              contentPadding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm + 4,
                AppSpacing.md,
                AppSpacing.sm + 4,
              ),
              prefixIcon: prefixIcon != null
                  ? Icon(
                      prefixIcon,
                      color: hasItems ? AppColors.primaryBlue : AppColors.mutedText,
                      size: 20,
                    )
                  : null,
              suffixIcon: Padding(
                padding: const EdgeInsets.only(right: AppSpacing.xs),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: hasItems ? AppColors.skyTint : AppColors.background,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: hasItems ? AppColors.primaryBlue : AppColors.mutedText,
                    size: 20,
                  ),
                ),
              ),
              suffixIconConstraints: const BoxConstraints(
                minWidth: 36,
                minHeight: 36,
              ),
              border: _pillBorder(AppColors.border),
              enabledBorder: _pillBorder(AppColors.border),
              disabledBorder: _pillBorder(
                AppColors.border.withValues(alpha: 0.7),
              ),
              focusedBorder: _pillBorder(AppColors.primaryBlue, width: 1.5),
              errorBorder: _pillBorder(AppColors.danger),
              focusedErrorBorder: _pillBorder(AppColors.danger, width: 1.5),
            ),
            child: selectedItem != null
                ? DefaultTextStyle.merge(
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.controlNavy,
                          fontWeight: FontWeight.w500,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    child: selectedItem.child,
                  )
                : Text(
                    hintText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 14,
                    ),
                  ),
          ),
        );
      },
    );
  }
}

class _McPickerSheet<T> extends StatefulWidget {
  const _McPickerSheet({
    required this.title,
    required this.items,
    required this.selectedValue,
    required this.extractLabel,
  });

  final String title;
  final List<DropdownMenuItem<T>> items;
  final T? selectedValue;
  final String Function(DropdownMenuItem<T>) extractLabel;

  @override
  State<_McPickerSheet<T>> createState() => _McPickerSheetState<T>();
}

class _McPickerSheetState<T> extends State<_McPickerSheet<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final showSearch = widget.items.length > 6;
    final trimmed = _query.trim().toLowerCase();
    final filtered = trimmed.isEmpty
        ? widget.items
        : widget.items
            .where((item) => widget.extractLabel(item).toLowerCase().contains(trimmed))
            .toList();
    final bottomPad = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm + 2,
            AppSpacing.lg,
            AppSpacing.lg + bottomPad,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.controlNavy,
                          ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close_rounded, color: AppColors.slate),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              if (showSearch) ...[
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Search...',
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.primaryBlue,
                      size: 20,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Flexible(
                child: filtered.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                        child: Text(
                          'No matching options',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.mutedText),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.xs),
                        itemBuilder: (ctx, index) {
                          final item = filtered[index];
                          final isSelected = item.value == widget.selectedValue;
                          return Material(
                            color: isSelected
                                ? AppColors.skyTint
                                : AppColors.background,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusMd),
                              side: BorderSide(
                                color: isSelected
                                    ? AppColors.primaryBlue
                                    : AppColors.border,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: item.enabled
                                  ? () => Navigator.of(context).pop(item.value)
                                  : null,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.md,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: DefaultTextStyle.merge(
                                        style: TextStyle(
                                          color: isSelected
                                              ? AppColors.primaryBlue
                                              : AppColors.controlNavy,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          fontSize: 14.5,
                                        ),
                                        child: item.child,
                                      ),
                                    ),
                                    if (isSelected)
                                      const Icon(
                                        Icons.check_circle_rounded,
                                        color: AppColors.primaryBlue,
                                        size: 20,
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
  }
}
