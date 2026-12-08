import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:ecopatch_app/theme/app_icons.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/widgets/module_icon.dart';

class EcoPatchPlaceArt extends StatelessWidget {
  const EcoPatchPlaceArt({super.key, required this.space, required this.width});

  final String space;
  final double width;

  static const _places = {
    'balcony',
    'indoor',
    'terrace',
    'rooftop',
    'small_yard'
  };

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: width,
        height: width,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.surface300,
          borderRadius: BorderRadius.circular(width >= 100 ? 20 : 15),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(width >= 100 ? 20 : 15),
          border: Border.all(color: AppColors.border),
        ),
        child: _places.contains(space)
            ? SvgPicture.asset(
                'assets/my_ecopatch/place-$space.svg',
                fit: BoxFit.cover,
              )
            : Center(child: ModuleIcon(EcoModule.myEcoPatch, size: width / 2)),
      ),
    );
  }
}
