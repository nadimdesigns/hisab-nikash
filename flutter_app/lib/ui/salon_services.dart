import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/salon_menu.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../pages/items_page.dart' show ProductEditSheet;
import 'salon_art.dart';
import 'widgets.dart';

/// The salon's "সেবা" page body: category pills and a two-column picture grid of services with their prices.
class SalonServices extends StatefulWidget {
  const SalonServices({super.key});
  @override
  State<SalonServices> createState() => _SalonServicesState();
}

class _SalonServicesState extends State<SalonServices> {
  String tab = salonMenu.first.name;

  void _edit(SalonEntry e) {
    showAppSheet<void>(context, builder: (_) => ProductEditSheet(existing: e.product, initialName: e.name, initialCategory: tab == ownServicesTab ? '' : tab, initialPrice: e.price, onDelete: () => _remove(e)));
  }

  /// Takes the service off the page: the owner's own record is deleted and a menu service is hidden.
  Future<bool> _remove(SalonEntry e) async {
    final store = context.read<ShopStore>();
    final messenger = ScaffoldMessenger.of(context);
    if (!await confirm(context, '${e.name} মুছবেন?', yes: 'মুছুন')) return false;
    final m = e.product;
    final index = m == null ? -1 : store.products.indexWhere((x) => x.id == m.id);
    if (m != null) store.deleteProduct(m.id);
    final menu = isMenuService(e.name);
    if (menu) store.hideService(e.name);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text('${e.name} মোছা হয়েছে', style: ts(14)), action: SnackBarAction(label: 'ফিরিয়ে আনুন', onPressed: () {
      if (menu) store.unhideService(e.name);
      if (m != null) store.restoreProduct(m, index);
    })));
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ShopStore>();
    final tabs = salonTabs(store.products, store.hiddenServices);
    final current = tabs.containsKey(tab) ? tab : tabs.keys.first;
    final list = tabs[current]!;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final name in tabs.keys)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                showCheckmark: false,
                shape: const StadiumBorder(),
                label: Text('${salonMenu.where((c) => c.name == name).firstOrNull?.emoji ?? '🧾'} $name', style: ts(13, weight: FontWeight.w700)),
                selected: current == name,
                onSelected: (_) => setState(() => tab = name),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 12),
      for (var i = 0; i < list.length; i += 2)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: _card(list[i])),
              const SizedBox(width: 10),
              Expanded(child: i + 1 < list.length ? _card(list[i + 1]) : const SizedBox()),
            ]),
          ),
        ),
      Text('দাম বদলাতে বা মুছতে কার্ডে চাপ দিন।', textAlign: TextAlign.center, style: ts(12, color: context.colors.muted)),
    ]);
  }

  Widget _card(SalonEntry e) {
    final t = context.tone(Tone.brand);
    return GestureDetector(
      key: ValueKey('service-${e.product?.id ?? e.name}'),
      behavior: HitTestBehavior.opaque,
      onTap: () => _edit(e),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [t.cardStart, t.cardEnd]), borderRadius: BorderRadius.circular(18)),
        foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: t.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          AspectRatio(aspectRatio: 1, child: SalonArt(e.art)),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: ts(13.5, weight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(currency(e.price), style: ts(16, weight: FontWeight.w800, color: t.fg)),
            ]),
          ),
        ]),
      ),
    );
  }
}
