import 'package:flutter/material.dart';

/// 默认收起。出现时先淡入，再把高度展开。
class RevealExpand extends StatefulWidget {
  const RevealExpand({
    super.key,
    required this.visible,
    required this.child,
  });

  final bool visible;
  final Widget child;

  @override
  State<RevealExpand> createState() => _RevealExpandState();
}

class _RevealExpandState extends State<RevealExpand>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
      reverseDuration: const Duration(milliseconds: 220),
    );
    if (widget.visible) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(RevealExpand oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible == oldWidget.visible) {
      return;
    }
    if (widget.visible) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appear = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.45, curve: Curves.easeOut),
      reverseCurve: const Interval(0, 0.45, curve: Curves.easeIn),
    );
    final expand = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.22, 1, curve: Curves.easeOutCubic),
      reverseCurve: const Interval(0.22, 1, curve: Curves.easeInCubic),
    );

    return ClipRect(
        child: SizeTransition(
          sizeFactor: expand,
          alignment: Alignment.topCenter,
          child: FadeTransition(
          opacity: appear,
          child: widget.child,
        ),
      ),
    );
  }
}
