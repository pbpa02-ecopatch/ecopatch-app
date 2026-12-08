import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:ecopatch_app/theme/app_icons.dart';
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
      child: SizedBox(
        width: width,
        height: width * .75,
        child: _places.contains(space)
            ? SvgPicture.asset('assets/my_ecopatch/place-$space.svg')
            : Center(child: ModuleIcon(EcoModule.myEcoPatch, size: width / 2)),
      ),
    );
  }
}
