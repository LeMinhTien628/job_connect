import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Widget thay thế DropdownButtonFormField bằng PopupMenuButton
/// Giữ nguyên validation và styling như DropdownButtonFormField
class PopupMenuFormField<T> extends FormField<T> {
  final String? labelText;
  final String? hintText;
  final IconData? prefixIcon;
  final Color? fillColor;
  final List<PopupMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final InputBorder? border;
  final TextStyle? labelStyle;
  final Color? prefixIconColor;
  final String Function(T)? displayText;

  PopupMenuFormField({
    super.key,
    required T? value,
    required this.items,
    this.labelText,
    this.hintText,
    this.prefixIcon,
    this.fillColor,
    this.onChanged,
    this.border,
    this.labelStyle,
    this.prefixIconColor,
    this.displayText,
    super.validator,
    super.onSaved,
  }) : super(
          initialValue: value,
          builder: (FormFieldState<T> state) {
            final currentValue = state.value;
            final displayValue = currentValue != null
                ? (displayText != null
                    ? displayText(currentValue)
                    : _getDisplayText(currentValue, items))
                : (hintText ?? 'Chọn...');

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (labelText != null)
                  Padding(
                    padding: EdgeInsets.only(bottom: 8.h),
                    child: Text(
                      labelText,
                      style: labelStyle ?? TextStyle(
                        fontSize: 14.sp,
                        color: Colors.grey[600],
                      ),
                    ),
                  ),
                PopupMenuButton<T>(
                  onSelected: (T selectedValue) {
                    state.didChange(selectedValue);
                    onChanged?.call(selectedValue);
                  },
                  itemBuilder: (BuildContext context) => items,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
                    decoration: BoxDecoration(
                      color: fillColor ?? Colors.grey[100],
                      borderRadius: BorderRadius.circular(12.r),
                      border: border is OutlineInputBorder
                          ? Border.all(
                              color: border.borderSide.color,
                              width: border.borderSide.width,
                            )
                          : null,
                    ),
                    child: Row(
                      children: [
                        if (prefixIcon != null) ...[
                          Icon(
                            prefixIcon,
                            color: prefixIconColor ?? Colors.grey[700],
                            size: 24.sp,
                          ),
                          SizedBox(width: 12.w),
                        ],
                        Expanded(
                          child: Text(
                            displayValue,
                            style: TextStyle(
                              fontSize: 16.sp,
                              color: currentValue != null ? Colors.black87 : Colors.grey[600],
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_drop_down,
                          color: Colors.grey[700],
                          size: 24.sp,
                        ),
                      ],
                    ),
                  ),
                ),
                if (state.hasError)
                  Padding(
                    padding: EdgeInsets.only(top: 4.h, left: 12.w),
                    child: Text(
                      state.errorText ?? '',
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: 12.sp,
                      ),
                    ),
                  ),
              ],
            );
          },
        );

  static String _getDisplayText<T>(T value, List<PopupMenuItem<T>> items) {
    final item = items.firstWhere(
      (item) => item.value == value,
      orElse: () => items.first,
    );
    if (item.child is Text) {
      return (item.child as Text).data ?? value.toString();
    }
    return value.toString();
  }
}

