import 'package:flutter/material.dart';

class Bouncing extends StatefulWidget {
  final Widget? child;
  final VoidCallback? onTap;

  const Bouncing({required this.child, Key? key, this.onTap})
    : assert(child != null),
      super(key: key);

  @override
  _BouncingState createState() => _BouncingState();
}

class _BouncingState extends State<Bouncing>
    with SingleTickerProviderStateMixin {
  double? _scale;
  AnimationController? _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 100),
      lowerBound: 0.0,
      upperBound: 0.1,
    );
    _controller!.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _controller!.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _scale = 1 - _controller!.value;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap != null ? (_) => _controller!.forward() : null,
      onTapUp: widget.onTap != null
          ? (_) {
              _controller!.reverse();
              widget.onTap!();
            }
          : null,
      onTapCancel: widget.onTap != null ? () => _controller!.reverse() : null,
      child: Transform.scale(scale: _scale, child: widget.child),
    );
  }
}
