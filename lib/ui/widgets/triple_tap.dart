import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// 连续点击三次触发回调；间隔超过 [maxInterval] 重新计数。
class TripleTapDetector extends StatefulWidget {
  const TripleTapDetector({
    super.key,
    required this.child,
    required this.onTripleTap,
    this.maxInterval = const Duration(milliseconds: 700),
  });

  final Widget child;
  final VoidCallback onTripleTap;
  final Duration maxInterval;

  @override
  State<TripleTapDetector> createState() => _TripleTapDetectorState();
}

class _TripleTapDetectorState extends State<TripleTapDetector> {
  int _taps = 0;
  Timer? _timer;

  void _handleTap() {
    _taps++;
    _timer?.cancel();
    if (_taps >= 3) {
      _taps = 0;
      widget.onTripleTap();
      return;
    }
    _timer = Timer(widget.maxInterval, () {
      _taps = 0;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _handleTap,
      child: widget.child,
    );
  }
}
