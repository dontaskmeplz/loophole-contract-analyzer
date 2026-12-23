import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class LoopholeMark extends StatelessWidget {
  const LoopholeMark({this.size = 40, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: AppColors.ink,
      borderRadius: BorderRadius.circular(size * 0.28),
    ),
    child: Icon(
      Icons.find_in_page_outlined,
      color: AppColors.white,
      size: size * 0.52,
    ),
  );
}
