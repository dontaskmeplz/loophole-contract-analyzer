import 'package:flutter/material.dart';

class LoopholeMark extends StatelessWidget {
  const LoopholeMark({this.size = 40, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(size * 0.28),
    child: Image.asset(
      'assets/images/loophole_logo.png',
      width: size,
      height: size,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.high,
      semanticLabel: 'Loophole',
    ),
  );
}
