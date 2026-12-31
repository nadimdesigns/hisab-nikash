import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/catalog_agri.dart';
import '../core/catalog_data.dart';
import '../core/catalog_more.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/item_art.dart';
import '../ui/salon_services.dart';
import '../ui/widgets.dart';

/// Stock (shops) / services / fees / heads (other types): the account's list of items, with add, edit and delete.
class ItemsPage extends StatefulWidget {
  const ItemsPage({super.key});
  @override
  State<ItemsPage> createState() => _ItemsPageState();
}

class _ItemsPageState extends State<ItemsPage> {
  String q = '';
  String cat = '';

  @override
  Widget build(BuildContext context) {
    final s = context.watch<ShopStore>();
    final p = s.profile;
    final c = context.colors;
    final cats = s.products.map((e) => e.category).where((e) => e.isNotEmpty).toSet().toList()..sort();
    if (cat.isNotEmpty && !cats.contains(cat)) cat = '';
    final list = s.products.where((m) {
      if (cat.isNotEmpty && m.category != cat) return false;
      final t = q.trim().toLowerCase();
      return t.isEmpty || m.name.toLowerCase().contains(t) || m.category.toLowerCase().contains(t);
    }).toList();
    // A shop picks from its catalog (which also offers writing its own item); the other types write the item.
    final addRow = FilledButton.icon(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      onPressed: () => p.isRetail && catalogFor(s.shopType).isNotEmpty ? _catalog(context) : _edit(context, null),
      icon: const Icon(Icons.add, size: 20),
      label: Text('${p.itemWord} যোগ', style: ts(15, weight: FontWeight.w700)),
    );
    return SafeArea(
      bottom: false,
      child: ListView(padding: EdgeInsets.fromLTRB(16, 14, 16, pageBottomPad(context)), children: [
        Padding(padding: const EdgeInsets.only(right: kAvatarGutter), child: Text(p.itemsLabel, style: ts(22, weight: FontWeight.w800))),
        if (!p.isSalon) ...[
          const SizedBox(height: 12),
          TextField(onChanged: (v) => setState(() => q = v), style: ts(15), decoration: InputDecoration(hintText: '${p.itemWord} খুঁজুন', prefixIcon: const Icon(Icons.search))),
        ],
        const SizedBox(height: 12),
        if (p.isSalon) ...[
          const SalonServices(),
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: addRow), // below all the service cards
        ] else if (!p.isRetail) ...[
          SizedBox(width: double.infinity, child: addRow),
        ],
        if (!p.isSalon && cats.length > 1) ...[
          if (!p.isRetail) const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final k in ['', ...cats])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    showCheckmark: !p.isRetail,
                    shape: p.isRetail ? const StadiumBorder() : null,
                    label: Text(k.isEmpty ? 'সব' : (p.isRetail ? '${categoryEmoji(k, s.products.firstWhere((m) => m.category == k).name)} $k' : k), style: ts(13, weight: FontWeight.w600)),
                    selected: cat == k,
                    onSelected: (_) => setState(() => cat = k),
                  ),
                ),
            ]),
          ),
        ],
        if (!p.isSalon) const SizedBox(height: 12),
        if (p.isSalon)
          const SizedBox.shrink()
        else if (s.products.isEmpty)
          EmptyState(emoji: p.itemsIcon, text: 'এখনো কিছু যোগ করা হয়নি।')
        else if (list.isEmpty)
          const EmptyState(emoji: '🔍', text: 'কিছু পাওয়া যায়নি')
        else if (p.isRetail)
          ...gridRows([
            for (final m in list)
              ItemCard(
                key: ValueKey('item-${m.id}'),
                name: m.name,
                category: m.category,
                price: currency(m.sellPrice),
                note: p.tracksStock ? 'স্টক ${bnNumber(m.stock)} ${unitLabel(m.unit)}' : null,
                noteColor: m.stock <= m.reorderLevel ? Brand.rose600 : null,
                onTap: () => _edit(context, m),
              ),
          ])
        else
          for (final m in list)
            Dismissible(
              key: ValueKey(m.id),
              direction: DismissDirection.endToStart,
              background: Container(alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), margin: const EdgeInsets.only(bottom: 8), decoration: BoxDecoration(color: Brand.rose600, borderRadius: BorderRadius.circular(18)), child: const Icon(Icons.delete, color: Colors.white)),
              confirmDismiss: (_) => confirm(context, '${m.name} মুছবেন?', yes: 'মুছুন'),
              onDismissed: (_) {
                final index = s.products.indexWhere((x) => x.id == m.id);
                s.deleteProduct(m.id);
                final messenger = ScaffoldMessenger.of(context);
                messenger.hideCurrentSnackBar();
                messenger.showSnackBar(SnackBar(content: Text('${m.name} মোছা হয়েছে', style: ts(14)), action: SnackBarAction(label: 'ফিরিয়ে আনুন', onPressed: () => s.restoreProduct(m, index))));
              },
              child: AppCard(
                margin: const EdgeInsets.only(bottom: 8),
                onTap: () => _edit(context, m),
                child: Row(children: [
                  EmojiBadge(p.itemsIcon, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(m.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14.5, weight: FontWeight.w700)),
                      Text([if (m.category.isNotEmpty) m.category, unitLabel(m.unit)].join(' · '), style: ts(12, color: c.muted)),
                    ]),
                  ),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(currency(m.sellPrice), style: ts(14.5, weight: FontWeight.w800)),
                    if (p.tracksStock) Text('স্টক ${bnNumber(m.stock)}', style: ts(12, weight: FontWeight.w600, color: m.stock <= m.reorderLevel ? Brand.rose600 : c.muted)),
                  ]),
                ]),
              ),
            ),
        if (p.isRetail) ...[const SizedBox(height: 6), SizedBox(width: double.infinity, child: addRow)], // below all the item cards
      ]),
    );
  }

  List<CatalogCategory> catalogFor(String? type) {
    final cats = allCatalogs[type ?? 'other'] ?? allCatalogs['other'] ?? const [];
    return [clothingCategory, ...cats];
  }

  Future<void> _catalog(BuildContext context) async {
    final s = context.read<ShopStore>();
    final cats = catalogFor(s.shopType);
    String? added;
    await showAppSheet<void>(context, builder: (_) => _CatalogSheet(categories: cats, store: s, onAdded: (c) => added = c));
    // Back on the stock page, open the pill of the category that was just added to.
    if (mounted && added != null) {
      setState(() {
        cat = added!;
        q = '';
      });
    }
  }

  void _edit(BuildContext context, Product? m) {
    final s = context.read<ShopStore>();
    // The grid cards cannot be swiped away, so a shop deletes from the sheet's ⋮ menu.
    final remove = m != null && s.profile.isRetail ? () => _remove(context, s, m) : null;
    showAppSheet<void>(context, builder: (_) => ProductEditSheet(existing: m, onDelete: remove));
  }

  Future<bool> _remove(BuildContext context, ShopStore s, Product m) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await confirm(context, '${m.name} মুছবেন?', yes: 'মুছুন')) return false;
    final index = s.products.indexWhere((x) => x.id == m.id);
    s.deleteProduct(m.id);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text('${m.name} মোছা হয়েছে', style: ts(14)), action: SnackBarAction(label: 'ফিরিয়ে আনুন', onPressed: () => s.restoreProduct(m, index))));
    return true;
  }
}

class _CatalogSheet extends StatefulWidget {
  const _CatalogSheet({required this.categories, required this.store, required this.onAdded});
  final List<CatalogCategory> categories;
  final ShopStore store;
  final ValueChanged<String> onAdded;
  @override
  State<_CatalogSheet> createState() => _CatalogSheetState();
}

class _CatalogSheetState extends State<_CatalogSheet> {
  int cat = 0;

  /// How far a swipe that began at the top of the cards has pulled past it.
  double _pull = 0;
  bool _atTop = false;
  bool _closing = false;

  /// The cards take every vertical drag, so the sheet cannot be dragged by them: a downward swipe on them closes it
  /// here. A swipe that starts further down only scrolls up.
  bool _onScroll(ScrollNotification n) {
    if (n is ScrollStartNotification) {
      _atTop = n.metrics.pixels <= n.metrics.minScrollExtent;
      _pull = 0;
    } else if (n is OverscrollNotification && n.dragDetails != null && n.overscroll < 0 && _atTop && !_closing) {
      _pull -= n.overscroll;
      if (_pull > 60) {
        _closing = true;
        Navigator.pop(context);
      }
    }
    return false;
  }

  void _add(TemplateItem t) {
    widget.store.addProducts([
      Product(
        id: 'p-${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}-${newId().substring(0, 4)}',
        name: t.name,
        sku: '',
        category: t.category,
        unit: t.unit,
        stock: t.initialStock,
        reorderLevel: t.reorderLevel,
        costPrice: t.costPrice,
        sellPrice: t.sellPrice,
      ),
    ]);
    widget.onAdded(t.category);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final cur = widget.categories[cat];
    final have = widget.store.products.map((e) => e.name.trim()).toSet();
    return SizedBox(
      height: MediaQuery.of(context).size.height * .8,
      child: Column(children: [
        SizedBox(
          height: 40,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
            for (var i = 0; i < widget.categories.length; i++)
              Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(widget.categories[i].category, style: ts(13, weight: FontWeight.w600)), selected: cat == i, onSelected: (_) => setState(() => cat = i))),
          ]),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: ListView(key: ValueKey(cat), physics: const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics()), padding: const EdgeInsets.symmetric(horizontal: 12), children: gridRows([
            for (final t in cur.items)
              ItemCard(
                key: ValueKey('catalog-${t.id}'),
                name: t.name,
                category: t.category,
                price: currency(t.sellPrice),
                note: have.contains(t.name) ? 'যোগ আছে' : unitLabel(t.unit),
                selected: have.contains(t.name),
                onTap: have.contains(t.name) ? null : () => _add(t),
                onAdd: () => _add(t),
              ),
            ])),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextButton.icon(
              onPressed: () async {
                await showAppSheet<void>(context, builder: (_) => const ProductEditSheet());
                if (mounted) setState(() {});
              },
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text('তালিকায় নেই? নিজে লিখে যোগ করুন', style: ts(13.5, weight: FontWeight.w700)),
            ),
            const SizedBox(height: 4),
            Cta(label: 'হয়ে গেছে', onPressed: () => Navigator.pop(context)),
          ]),
        ),
      ]),
    );
  }
}

class ProductEditSheet extends StatefulWidget {
  const ProductEditSheet({super.key, this.existing, this.initialName, this.initialCategory, this.initialPrice, this.onDelete});
  final Product? existing;

  /// Prefill of a new item (ignored when [existing] is given).
  final String? initialName;
  final String? initialCategory;
  final double? initialPrice;

  /// Adds a ⋮ menu with delete. Asks first and returns true when the item is gone (the sheet then closes).
  final Future<bool> Function()? onDelete;
  @override
  State<ProductEditSheet> createState() => ProductEditSheetState();
}

class ProductEditSheetState extends State<ProductEditSheet> {
  late final name = TextEditingController(text: widget.existing?.name ?? widget.initialName);
  late final category = TextEditingController(text: widget.existing?.category ?? widget.initialCategory);
  late final sell = TextEditingController(text: widget.existing != null ? _fmt(widget.existing!.sellPrice) : (widget.initialPrice == null ? '' : _fmt(widget.initialPrice!)));
  late final cost = TextEditingController(text: widget.existing == null ? '' : _fmt(widget.existing!.costPrice));
  late final stock = TextEditingController(text: widget.existing == null ? '' : _fmt(widget.existing!.stock));
  late final reorder = TextEditingController(text: widget.existing == null ? '' : _fmt(widget.existing!.reorderLevel));
  late String unit = widget.existing?.unit ?? 'piece';

  static String _fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  double _d(TextEditingController c) => double.tryParse(c.text.trim().replaceAllMapped(RegExp('[০-৯]'), (m) => '${'০১২৩৪৫৬৭৮৯'.indexOf(m[0]!)}')) ?? 0;

  @override
  Widget build(BuildContext context) {
    final s = context.read<ShopStore>();
    final p = s.profile;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(child: Text(widget.existing == null && widget.onDelete == null ? '${p.itemWord} যোগ করুন' : '${p.itemWord} সম্পাদনা', style: ts(18, weight: FontWeight.w800))),
            if (widget.onDelete != null)
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                onSelected: (_) async {
                  final navigator = Navigator.of(context);
                  if (await widget.onDelete!() && mounted) navigator.pop();
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'delete', child: Row(children: [const Icon(Icons.delete_outline, color: Brand.rose600, size: 20), const SizedBox(width: 10), Text('মুছুন', style: ts(14, weight: FontWeight.w600, color: Brand.rose600))])),
                ],
              ),
          ]),
          const SizedBox(height: 14),
          LabeledField(label: '${p.itemWord}র নাম', controller: name, hint: 'নাম লিখুন'),
          const SizedBox(height: 12),
          LabeledField(label: 'ক্যাটাগরি', controller: category, hint: 'ক্যাটাগরি (ঐচ্ছিক)'),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: LabeledField(label: p.sellPriceLabel, controller: sell, number: true, hint: '৳০')),
            const SizedBox(width: 10),
            Expanded(child: LabeledField(label: p.costPriceLabel, controller: cost, number: true, hint: '৳০')),
          ]),
          if (p.tracksStock) ...[
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: LabeledField(label: 'স্টক', controller: stock, number: true, hint: '০')),
              const SizedBox(width: 10),
              Expanded(child: LabeledField(label: 'কমলে সতর্ক', controller: reorder, number: true, hint: '১০')),
            ]),
            const SizedBox(height: 12),
            Text('একক', style: ts(12, weight: FontWeight.w600, color: context.colors.muted)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final u in units) ChoiceChip(label: Text(u.label, style: ts(13, weight: FontWeight.w600)), selected: unit == u.code, onSelected: (_) => setState(() => unit = u.code)),
            ]),
          ],
          const SizedBox(height: 18),
          Cta(
            label: 'সংরক্ষণ',
            onPressed: () {
              final n = name.text.trim();
              if (n.isEmpty) return toast(context, 'নাম লিখুন', error: true);
              final ex = widget.existing;
              if (ex == null) {
                s.addProduct(Product(
                  id: 'p-${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}-${newId().substring(0, 4)}',
                  name: n,
                  category: category.text.trim(),
                  unit: unit,
                  stock: _d(stock),
                  reorderLevel: p.tracksStock ? (reorder.text.trim().isEmpty ? 10 : _d(reorder)) : 0,
                  costPrice: _d(cost),
                  sellPrice: _d(sell),
                ));
                s.unhideService(n);
              } else {
                s.updateProduct(ex.id, (m) {
                  m.name = n;
                  m.category = category.text.trim();
                  m.unit = unit;
                  m.sellPrice = _d(sell);
                  m.costPrice = _d(cost);
                  if (p.tracksStock) {
                    m.stock = _d(stock);
                    m.reorderLevel = _d(reorder);
                  }
                });
              }
              Navigator.pop(context);
            },
          ),
        ]),
      ),
    );
  }
}
