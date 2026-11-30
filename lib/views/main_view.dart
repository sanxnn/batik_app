import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/address_controller.dart';

import 'home_view.dart';
import 'profile_view.dart';
import 'cart_view.dart';
import 'order_view.dart';
import 'refund_history_view.dart';
import '../widgets/home/home_style.dart';
import '../widgets/stitch/stitch_style.dart';
import '../widgets/stitch/stitch_symbols.dart';

class MainView extends StatefulWidget {
  const MainView({super.key});

  @override
  State<MainView> createState() => _MainViewState();
}

class _MainViewState extends State<MainView> {
  int _currentIndex = 0;

  late final List<Widget> _pages = [
    HomeView(onCart: () => _selectTab(1), onOrders: () => _selectTab(2)),
    CartView(onBrowse: () => _selectTab(0)),
    const OrderView(),
    ProfileView(onOrders: () => _selectTab(2)),
  ];

  void _selectTab(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
    if (index == 3) context.read<AddressController?>()?.fetchAddresses();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          for (final (index, page) in _pages.indexed)
            ExcludeFocus(
              excluding: index != _currentIndex,
              child: TickerMode(enabled: index == _currentIndex, child: page),
            ),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: StitchStyle.border)),
        ),
        child: NavigationBar(
          height:
              57 +
              (MediaQuery.textScalerOf(context).scale(12) - 12).clamp(0, 36),
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          indicatorColor: Colors.transparent,
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => HomeStyle.text(
              12,
              weight: FontWeight.w600,
              color: states.contains(WidgetState.selected) && _currentIndex != 1
                  ? HomeStyle.link
                  : HomeStyle.muted,
            ),
          ),
          selectedIndex: switch (_currentIndex) {
            2 => 1,
            3 => 3,
            _ => 0,
          },
          onDestinationSelected: (index) {
            switch (index) {
              case 0:
                _selectTab(0);
              case 1:
                _selectTab(2);
              case 2:
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const RefundHistoryView(),
                  ),
                );
              case 3:
                _selectTab(3);
            }
          },
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          animationDuration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 200),
          destinations: [
            _destination(StitchSymbols.home, 'Beranda'),
            _destination(StitchSymbols.receiptLong, 'Pesanan'),
            _destination(
              StitchSymbols.history,
              'Riwayat',
              tooltip: 'Riwayat refund',
            ),
            _destination(StitchSymbols.person, 'Profil'),
          ],
        ),
      ),
    );
  }

  NavigationDestination _destination(
    IconData icon,
    String label, {
    String? tooltip,
  }) {
    return NavigationDestination(
      icon: Icon(icon, size: 22, color: HomeStyle.muted),
      selectedIcon: Icon(
        icon,
        size: 22,
        fill: _currentIndex == 1 ? 0 : 1,
        color: _currentIndex == 1 ? HomeStyle.muted : HomeStyle.link,
      ),
      label: label,
      tooltip: tooltip,
    );
  }
}
