import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/cloud_sync.dart';
import '../core/profiles.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../pages/account_page.dart';
import '../pages/accounting_page.dart';
import '../pages/entry_page.dart';
import '../pages/home_page.dart';
import '../pages/items_page.dart';
import '../pages/people_page.dart';
import 'pull_to_update.dart';

/// Five tabs: home, items (or money out), the centre entry button, accounting, people (or savings); the account
/// page opens from the top-right button. Which words and icons show depends on the account type.
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int index = 0; // 0 home, 1 items/out, 2 entry, 3 accounting, 4 people, 5 account
  int entryTab = 0;

  void _go(int i, {int tab = 0}) => setState(() {
        index = i;
        entryTab = tab;
      });

  @override
  Widget build(BuildContext context) {
    final p = context.select<ShopStore, Profile>((s) => s.profile);
    if (context.select<ShopStore, bool>((s) => s.openStock)) {
      context.read<ShopStore>().openStock = false; // once
      index = 1;
    }
    final pages = <Widget>[
      HomePage(onSeeAll: () => _go(3), onStock: () => _go(1)),
      p.outflowNav ? EntryPage(initialTab: 1, key: const ValueKey('out')) : const ItemsPage(),
      EntryPage(initialTab: entryTab, key: ValueKey('entry-$entryTab')),
      const AccountingPage(),
      const PeoplePage(),
      const AccountPage(),
    ];
    return PopScope(
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(0);
      },
      child: Scaffold(
        extendBody: true,
        body: Stack(children: [
          PullToUpdate(
            onRefresh: () => context.read<CloudSync>().syncNow(),
            child: IndexedStack(index: index, children: pages),
          ),
          Positioned(
            top: 0,
            right: 6,
            child: SafeArea(
              child: IconButton(
                onPressed: () => _go(index == 5 ? 0 : 5),
                // A circle in the app icon's gradient (deepened so the white icon stands out on it).
                icon: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Brand.deep(Brand.start, maxLum: .3), Brand.deep(Brand.end, maxLum: .26)]),
                  ),
                  child: Icon(index == 5 ? Icons.close : Icons.person_outline_rounded, color: Colors.white, size: 24),
                ),
                padding: const EdgeInsets.all(5),
                tooltip: 'অ্যাকাউন্ট',
              ),
            ),
          ),
        ]),
        bottomNavigationBar: _Nav(profile: p, index: index, onTap: (i) => _go(i, tab: 0)),
      ),
    );
  }
}

class _Nav extends StatelessWidget {
  const _Nav({required this.profile, required this.index, required this.onTap});
  final Profile profile;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final items = [
      (p.homeLabel, p.homeIcon, 0),
      (p.outflowNav ? p.secondTab : p.itemsLabel, p.outflowNav ? p.expenseIcon : p.itemsIcon, 1),
      (p.accountingLabel, p.accountingIcon, 3),
      (p.peopleLabel, p.peopleIcon, 4),
    ];
    Widget tab((String, String, int) it) {
      final on = index == it.$3;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onTap(it.$3),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Opacity(opacity: on ? 1 : .6, child: Text(it.$2, style: TextStyle(fontSize: on ? 24 : 21))),
              const SizedBox(height: 2),
              Text(it.$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11, weight: on ? FontWeight.w700 : FontWeight.w500, color: on ? Colors.white : Colors.white70)),
            ]),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Brand.navTop, Brand.navBottom]),
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.only(left: 8, right: 8, top: 4, bottom: MediaQuery.of(context).padding.bottom + 4),
      child: Row(children: [
        tab(items[0]),
        tab(items[1]),
        Expanded(
          child: GestureDetector(
            onTap: () => onTap(2),
            child: Transform.translate(
              offset: const Offset(0, -14),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Brand.deep(Brand.start, maxLum: .3), Brand.deep(Brand.end, maxLum: .26)]),
                    border: Border.all(color: Brand.navBottom, width: 4),
                  ),
                  child: p.saleIcon == null ? Text('৳', style: ts(26, weight: FontWeight.w800, color: Colors.white)) : Text(p.saleIcon!, style: const TextStyle(fontSize: 24)),
                ),
                Text(p.saleLabel, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11, weight: index == 2 ? FontWeight.w700 : FontWeight.w500, color: index == 2 ? Colors.white : Colors.white70)),
              ]),
            ),
          ),
        ),
        tab(items[2]),
        tab(items[3]),
      ]),
    );
  }
}
