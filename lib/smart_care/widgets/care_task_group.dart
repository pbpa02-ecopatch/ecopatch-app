import 'package:flutter/material.dart';

import 'package:ecopatch_app/smart_care/widgets/care_art.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Kelompok tugas dengan judul, jumlah, dan garis tipis (Terlewat, Hari ini,
/// Selesai). [foldable] membuatnya bisa dilipat seperti "Selesai" di web.
class CareTaskGroup extends StatefulWidget {
  const CareTaskGroup({
    super.key,
    required this.title,
    required this.count,
    required this.color,
    required this.children,
    this.icon,
    this.foldable = false,
    this.initiallyOpen = true,
  });

  final String title;
  final int count;
  final Color color;
  final String? icon;
  final List<Widget> children;
  final bool foldable;
  final bool initiallyOpen;

  @override
  State<CareTaskGroup> createState() => _CareTaskGroupState();
}

class _CareTaskGroupState extends State<CareTaskGroup> {
  late bool _open = widget.foldable ? widget.initiallyOpen : true;

  @override
  void didUpdateWidget(CareTaskGroup old) {
    super.didUpdateWidget(old);
    // Kelompok lain habis: "Selesai" terbuka supaya halaman tidak terlihat kosong.
    if (widget.foldable && widget.initiallyOpen && !old.initiallyOpen) {
      _open = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final header = Row(
      children: [
        if (widget.icon != null) ...[
          CareLineIcon(widget.icon!, size: 19, color: widget.color),
          const SizedBox(width: 7),
        ],
        Text(
          widget.title,
          style: AppTheme.heading(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: widget.color,
            height: 1.1,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 1),
          decoration: BoxDecoration(
            color: widget.color.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            '${widget.count}',
            style: AppTheme.body(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: widget.color,
              height: 1.45,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(height: 1, color: const Color(0x61B69A63)),
        ),
        if (widget.foldable) ...[
          const SizedBox(width: 6),
          AnimatedRotation(
            turns: _open ? 0.5 : 0,
            duration: const Duration(milliseconds: 200),
            child: CareLineIcon('chevron-down', size: 20, color: widget.color),
          ),
        ],
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        widget.foldable
            ? InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(() => _open = !_open),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: header,
                ),
              )
            : Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: header,
              ),
        AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _open
              ? Container(
                  margin: const EdgeInsets.only(top: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0x61B69A63)),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < widget.children.length; i++) ...[
                        if (i > 0)
                          const Divider(
                            height: 1,
                            indent: 14,
                            endIndent: 14,
                            color: Color(0x40B69A63),
                          ),
                        widget.children[i],
                      ],
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}
