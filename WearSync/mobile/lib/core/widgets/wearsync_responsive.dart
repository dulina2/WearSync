import 'package:flutter/material.dart';

/// Responsive width constraint centering content cleanly on tablets and large
/// viewports while keeping compact phone screens edge-to-edge.
class WearSyncResponsiveBody extends StatelessWidget {
  const WearSyncResponsiveBody({
    super.key,
    required this.child,
    this.maxWidth = 720,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
