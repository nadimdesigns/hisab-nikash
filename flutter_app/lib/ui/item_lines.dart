import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../pages/items_page.dart' show ProductEditSheet;
import 'package:provider/provider.dart';
import 'widgets.dart';

/// One chosen item of an invoice / purchase.
class Line {
  Line(this.product, {this.qty = 1, double? price}) : price = price ?? 0;
  final Product product;
  double qty;
  double price; // sell price (sale) or cost price (purchase)
}

/// The step of the quantity buttons: 0.25 for kg/litre, 1 otherwise.
double qtyStep(String unit) => unitDef(unit).step;

class ItemLines extends StatelessWidget {
  const ItemLines({super.key, required this.lines, required this.onChanged, required this.products, required this.tracksStock, required this.itemWord, this.purchase = false, this.tone = Tone.brand});
  final List<Line> lines;
  final VoidCallback onChanged;
  final List<Product> products;
  final bool tracksStock;
  final String itemWord;
  final bool purchase;
  final Tone tone;

  Future<void> _add(BuildContext context) async {
    final picked = await showModalBottomSheet<Product>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _Picker(products: products, tracksStock: tracksStock && !purchase, taken: lines.map((l) => l.product.id).toSet(), itemWord: itemWord),
    );
    if (picked == null) return;
    lines.add(Line(picked, price: purchase ? picked.costPrice : picked.sellPrice));
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.tone(tone);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final l in lines)
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: context.isDark ? Colors.white.withValues(alpha: .08) : Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: t.border)),
          child: Column(children: [
            Row(children: [
              Expanded(child: Text(l.product.name, style: ts(14.5, weight: FontWeight.w600))),
              GestureDetector(
                onTap: () {
                  lines.remove(l);
                  onChanged();
                },
                child: Icon(Icons.close, size: 20, color: c.muted),
              ),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              _Stepper(
                value: l.qty,
                step: qtyStep(l.product.unit),
                max: tracksStock && !purchase ? l.product.stock : null,
                onChanged: (v) {
                  l.qty = v;
                  onChanged();
                },
              ),
              const SizedBox(width: 6),
              Text(unitLabel(l.product.unit), style: ts(12, color: c.muted)),
              const Spacer(),
              Text('× ${currency(l.price)}', style: ts(12.5, color: c.muted)),
              const SizedBox(width: 10),
              Text(currency(l.qty * l.price), style: ts(15, weight: FontWeight.w700, color: t.fg)),
            ]),
          ]),
        ),
      GestureDetector(
        onTap: () => _add(context),
        child: Container(
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: t.border, width: 1.4)),
          child: Text('+ $itemWord যোগ করুন', style: ts(14, weight: FontWeight.w600, color: t.fg)),
        ),
      ),
    ]);
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.value, required this.step, required this.onChanged, this.max});
  final double value;
  final double step;
  final double? max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData i, VoidCallback? f) => GestureDetector(
          onTap: f,
          child: Container(width: 34, height: 34, decoration: BoxDecoration(color: Brand.b500.withValues(alpha: f == null ? .06 : .14), borderRadius: BorderRadius.circular(10)), child: Icon(i, size: 18, color: f == null ? context.colors.muted : Brand.b600)),
        );
    return Row(children: [
      btn(Icons.remove, value - step >= step - 1e-9 ? () => onChanged(roundQty(value - step)) : null),
      SizedBox(width: 56, child: Text(bnNumber(value, 3), textAlign: TextAlign.center, style: ts(15, weight: FontWeight.w700))),
      btn(Icons.add, max == null || value + step <= max! + 1e-9 ? () => onChanged(roundQty(value + step)) : null),
    ]);
  }
}

class _Picker extends StatefulWidget {
  const _Picker({required this.products, required this.tracksStock, required this.taken, required this.itemWord});
  final List<Product> products;
  final bool tracksStock;
  final Set<String> taken;
  final String itemWord;
  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Read live so a product added from this sheet shows up right away.
    final all = context.watch<ShopStore>().products;
    final list = all.where((p) {
      if (widget.taken.contains(p.id)) return false;
      final s = q.trim().toLowerCase();
      return s.isEmpty || p.name.toLowerCase().contains(s) || p.category.toLowerCase().contains(s) || (p.aliases ?? const []).any((a) => a.toLowerCase().contains(s));
    }).toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * .7,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TextField(autofocus: false, onChanged: (v) => setState(() => q = v), style: ts(15), decoration: InputDecoration(hintText: '${widget.itemWord} খুঁজুন', prefixIcon: const Icon(Icons.search))),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  showDragHandle: true,
                  builder: (_) => const ProductEditSheet(),
                ),
                icon: const Icon(Icons.add, size: 18),
                label: Text('নতুন ${widget.itemWord} যোগ করুন', style: ts(14, weight: FontWeight.w700)),
              ),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? EmptyState(emoji: '📦', text: all.isEmpty ? 'এখনো কোনো ${widget.itemWord} নেই — উপরের বোতামে যোগ করুন' : 'কিছু পাওয়া যায়নি')
                : ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final p = list[i];
                      final out = widget.tracksStock && p.stock <= 0;
                      return ListTile(
                        enabled: !out,
                        onTap: () => Navigator.pop(context, p),
                        title: Text(p.name, style: ts(15, weight: FontWeight.w600)),
                        subtitle: Text(widget.tracksStock ? '${p.category.isEmpty ? '' : '${p.category} · '}স্টক ${bnNumber(p.stock)} ${unitLabel(p.unit)}' : p.category, style: ts(12, color: c.muted)),
                        trailing: Text(currency(p.sellPrice), style: ts(14, weight: FontWeight.w700)),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}
