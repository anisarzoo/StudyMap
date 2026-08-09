import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';

class CustomDropdownFormField<T> extends StatelessWidget {
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final void Function(T?) onChanged;
  final String? hint;

  const CustomDropdownFormField({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint,
  });

  void _showPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.6,
          ),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).dividerColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final isSelected = item.value == value;
                    return InkWell(
                      onTap: () {
                        onChanged(item.value);
                        Navigator.pop(context);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                        color: isSelected ? AppColors.primary.withValues(alpha: 0.05) : Colors.transparent,
                        child: Row(
                          children: [
                            Expanded(
                              child: DefaultTextStyle(
                                style: TextStyle(
                                  fontSize: 16,
                                  color: isSelected ? AppColors.primary : Theme.of(context).textTheme.bodyLarge?.color,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                ),
                                child: item.child,
                              ),
                            ),
                            if (isSelected)
                              const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 20),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget? displayChild;
    if (value != null) {
      try {
        displayChild = items.firstWhere((item) => item.value == value).child;
      } catch (e) {
        // Not found
      }
    }

    return InkWell(
      onTap: () => _showPicker(context),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Expanded(
              child: displayChild != null
                  ? DefaultTextStyle(
                      style: TextStyle(fontSize: 16, color: Theme.of(context).textTheme.bodyLarge?.color, fontWeight: FontWeight.w500),
                      child: displayChild,
                    )
                  : Text(
                      hint ?? '',
                      style: TextStyle(fontSize: 16, color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.5), fontWeight: FontWeight.w500),
                    ),
            ),
            Icon(Icons.expand_more_rounded, color: Theme.of(context).iconTheme.color),
          ],
        ),
      ),
    );
  }
}
