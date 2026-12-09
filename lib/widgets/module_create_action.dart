import 'package:flutter/material.dart';

import 'package:ecopatch_app/seed_exchange/widgets/seed_colors.dart';

/// The create action sits above the bottom navigation in each module tab.
class ModuleCreateAction extends StatefulWidget {
  const ModuleCreateAction({
    super.key,
    required this.heroTag,
    required this.tooltip,
    required this.onPressed,
  });

  static const double scrollClearance = 96;

  final String heroTag;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  State<ModuleCreateAction> createState() => _ModuleCreateActionState();
}

class _ModuleCreateActionState extends State<ModuleCreateAction>
    with WidgetsBindingObserver {
  bool _keyboardVisible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _keyboardVisible = View.of(context).viewInsets.bottom > 0;
  }

  @override
  void didChangeMetrics() {
    // A Scaffold consumes MediaQuery's keyboard inset before laying out its body.
    final visible = View.of(context).viewInsets.bottom > 0;
    if (visible != _keyboardVisible) {
      setState(() => _keyboardVisible = visible);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_keyboardVisible) return const SizedBox.shrink();

    return Positioned(
      right: 20,
      bottom: 20,
      child: FloatingActionButton(
        heroTag: widget.heroTag,
        tooltip: widget.tooltip,
        onPressed: widget.onPressed,
        backgroundColor: SeedColors.brandStrong,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add, size: 28),
      ),
    );
  }
}
