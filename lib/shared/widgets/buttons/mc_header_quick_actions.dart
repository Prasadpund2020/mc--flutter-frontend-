import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';

/// Descriptor for a compact icon+label quick action in [McWaveAppBar].
class McHeaderActionItem {
  const McHeaderActionItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

/// Reusable header quick-action strip (e.g. Add Customer, Add Order, Add Payment).
class McHeaderQuickActions extends StatelessWidget {
  const McHeaderQuickActions({
    super.key,
    required this.items,
  });

  final List<McHeaderActionItem> items;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 2),
          _HeaderActionTile(item: items[i]),
        ],
      ],
    );
  }
}

class _HeaderActionTile extends StatelessWidget {
  const _HeaderActionTile({required this.item});

  final McHeaderActionItem item;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: item.onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(item.icon, size: 20, color: AppColors.surface),
            const SizedBox(height: 2),
            Text(
              item.label,
              style: const TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: AppColors.surface,
                height: 1.05,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
