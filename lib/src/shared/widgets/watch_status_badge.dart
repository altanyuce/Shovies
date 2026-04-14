import 'package:flutter/material.dart';
import '../../models/media.dart';

class WatchStatusBadge extends StatelessWidget {
  const WatchStatusBadge({
    super.key,
    required this.status,
    this.onTap,
    this.showChevron = false,
  });

  final WatchStatus status;
  final VoidCallback? onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final _WatchStatusStyle style = _styleFor(status);
    final Widget label = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(style.icon, size: 16, color: style.foregroundColor),
        const SizedBox(width: 6),
        Text(
          status.label,
          style: TextStyle(
            color: style.foregroundColor,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (showChevron) ...[
          const SizedBox(width: 4),
          Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
            color: style.foregroundColor,
          ),
        ],
      ],
    );

    if (onTap == null) {
      return DecoratedBox(
        decoration: ShapeDecoration(
          color: style.backgroundColor,
          shape: const StadiumBorder(),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: label,
        ),
      );
    }

    return Material(
      color: style.backgroundColor,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: label,
        ),
      ),
    );
  }

  _WatchStatusStyle _styleFor(WatchStatus status) {
    switch (status) {
      case WatchStatus.wantToWatch:
        return const _WatchStatusStyle(
          icon: Icons.bookmark_add_outlined,
          backgroundColor: Color(0x26E50914),
          foregroundColor: Color(0xFFFF7B72),
        );
      case WatchStatus.watching:
        return const _WatchStatusStyle(
          icon: Icons.play_circle_outline_rounded,
          backgroundColor: Color(0x262196F3),
          foregroundColor: Color(0xFF79C0FF),
        );
      case WatchStatus.completed:
        return const _WatchStatusStyle(
          icon: Icons.check_circle_outline_rounded,
          backgroundColor: Color(0x261DB954),
          foregroundColor: Color(0xFF7EE787),
        );
    }
  }
}

class _WatchStatusStyle {
  const _WatchStatusStyle({
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
}
