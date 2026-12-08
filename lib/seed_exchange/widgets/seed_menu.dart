import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:ecopatch_app/seed_exchange/widgets/seed_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Satu pilihan di dalam [SeedMenu].
class SeedMenuItem {
  const SeedMenuItem({
    required this.label,
    this.value,
    this.selected = false,
  });

  final String label;

  /// `null` dipakai untuk pilihan "Semua ..." pada filter.
  final String? value;

  final bool selected;
}

/// Menu dropdown bergaya web: panel krem bergaris, sudut 18, dan item hijau
/// lembut saat aktif.
///
/// Dipakai untuk filter di halaman daftar dan untuk field di form, jadi
/// keduanya punya tampilan yang sama dengan `.seed-menu` di web.
class SeedMenu extends StatefulWidget {
  const SeedMenu({
    super.key,
    required this.items,
    required this.onSelected,
    required this.builder,
    this.minWidth = 190,
    this.maxWidth,
    this.alignmentOffset = const Offset(0, 6),
  });

  final List<SeedMenuItem> items;
  final ValueChanged<String?> onSelected;

  /// Membangun pemicu menu; [isOpen] dipakai untuk memutar ikon panah dan
  /// [toggle] membuka atau menutup menu.
  final Widget Function(
    BuildContext context,
    bool isOpen,
    VoidCallback toggle,
  ) builder;

  final double minWidth;
  final double? maxWidth;
  final Offset alignmentOffset;

  @override
  State<SeedMenu> createState() => _SeedMenuState();
}

class _SeedMenuState extends State<SeedMenu> {
  final MenuController _controller = MenuController();

  void _toggle() {
    if (_controller.isOpen) {
      _controller.close();
    } else {
      _controller.open();
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxWidth = widget.maxWidth ?? math.max(widget.minWidth, 280);

    return MenuAnchor(
      controller: _controller,
      alignmentOffset: widget.alignmentOffset,
      onOpen: () {
        if (mounted) setState(() {});
      },
      onClose: () {
        if (mounted) setState(() {});
      },
      style: MenuStyle(
        backgroundColor: const WidgetStatePropertyAll(SeedColors.cream),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shadowColor: const WidgetStatePropertyAll(Color(0x7322301F)),
        elevation: const WidgetStatePropertyAll(10),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(8)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: SeedColors.line, width: 1.5),
          ),
        ),
        minimumSize: WidgetStatePropertyAll(Size(widget.minWidth, 0)),
        maximumSize: WidgetStatePropertyAll(Size(maxWidth, 360)),
      ),
      menuChildren: [
        for (final item in widget.items)
          MenuItemButton(
            onPressed: () {
              _controller.close();
              widget.onSelected(item.value);
            },
            style: _itemStyle(item.selected),
            child: Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(
                fontSize: 13.5,
                fontWeight:
                    item.selected ? FontWeight.w800 : FontWeight.w600,
                color: item.selected
                    ? SeedColors.brandStrong
                    : SeedColors.ink,
              ),
            ),
          ),
      ],
      builder: (context, controller, child) =>
          widget.builder(context, controller.isOpen, _toggle),
    );
  }

  ButtonStyle _itemStyle(bool selected) {
    return ButtonStyle(
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      ),
      minimumSize: const WidgetStatePropertyAll(Size(0, 0)),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      alignment: Alignment.centerLeft,
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (selected) return SeedColors.brandSoft;
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.focused)) {
          return SeedColors.brandSoft;
        }
        return Colors.transparent;
      }),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    );
  }
}
