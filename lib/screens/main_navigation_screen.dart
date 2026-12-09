import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/widgets/locked_page.dart';

import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_icons.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/widgets/account_button.dart';
import 'package:ecopatch_app/widgets/module_icon.dart';
import 'package:ecopatch_app/plant_library/screens/plant_library_page.dart';
import 'package:ecopatch_app/my_ecopatch/screens/my_ecopatch_page.dart';
import 'package:ecopatch_app/smart_care/screens/smart_care_page.dart';
import 'package:ecopatch_app/garden_journal/screens/garden_journal_page.dart';
import 'package:ecopatch_app/seed_exchange/screens/seed_exchange_page.dart';

class MainNavigationScreen extends StatefulWidget {
  final int initialIndex;
  const MainNavigationScreen({super.key, this.initialIndex = 0});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  static const List<EcoModule> _modules = EcoModule.values;

  late int _currentIndex;

  /// Modul yang isinya data pribadi.
  static const Set<EcoModule> _private = {
    EcoModule.myEcoPatch,
    EcoModule.smartCare,
    EcoModule.gardenJournal,
  };

  late final List<Widget> _pages = [
    const PlantLibraryPage(),
    MyEcoPatchPage(
        onOpenSmartCare: () => setState(() {
              _currentIndex = _modules.indexOf(EcoModule.smartCare);
            })),
    const SmartCarePage(),
    const GardenJournalPage(),
    const SeedExchangePage(),
  ];

  AuthProvider? _auth;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _auth = context.read<AuthProvider?>()?..addListener(_onAuthChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onAuthChanged());
  }

  @override
  void dispose() {
    _auth?.removeListener(_onAuthChanged);
    super.dispose();
  }

  /// Setelah daftar, buka tab EcoPatch-ku untuk membuat kebun pertama.
  void _onAuthChanged() {
    if (!mounted || _auth?.takeMyPatchTabRequest() != true) return;
    setState(() => _currentIndex = _modules.indexOf(EcoModule.myEcoPatch));
  }

  @override
  Widget build(BuildContext context) {
    final guest = context.watch<AuthProvider?>()?.status == AuthStatus.guest;

    return Scaffold(
      backgroundColor: AppColors.surface100,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Bar atas tipis: logo, nama app, dan tombol akun (masuk / profil /
            // keluar). Garis tipis di bawahnya memisahkan bar dari hero tiap modul.
            Container(
              height: 56,
              padding: const EdgeInsets.fromLTRB(16, 0, 12, 0),
              decoration: const BoxDecoration(
                color: AppColors.surface100,
                border: Border(
                  bottom: BorderSide(color: AppColors.sideLine),
                ),
              ),
              child: Row(
                children: [
                  SvgPicture.asset('assets/images/logo.svg', height: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'EcoPatch',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.heading(
                        fontSize: 20,
                        color: AppColors.sideActiveEdge,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const AccountButton(),
                ],
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: _currentIndex,
                children: [
                  for (var i = 0; i < _pages.length; i++)
                    guest && _private.contains(_modules[i])
                        ? LockedPage(module: _modules[i])
                        : _pages[i],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface200,
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: AppColors.border, width: 1.2),
              boxShadow: AppTheme.cardShadow,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(32),
              child: NavigationBar(
                selectedIndex: _currentIndex,
                backgroundColor: AppColors.surface200,
                elevation: 0,
                height: 68,
                onDestinationSelected: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                },
                destinations: [
                  for (final module in _modules)
                    NavigationDestination(
                      icon: ModuleIcon(module, size: 22),
                      selectedIcon: ModuleIcon(module, size: 24),
                      label: module.shortLabel,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
