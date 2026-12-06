import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/txns.dart';
import '../ui/txn_tile.dart';
import '../ui/widgets.dart';

/// All entries, newest first, filtered by period and type; long-press (or the sheet) deletes an entry.
class AccountingPage extends StatefulWidget {
  const AccountingPage({super.key});
  @override
  State<AccountingPage> createState() => _AccountingPageState();
}

class _AccountingPageState extends State<AccountingPage> {
  Period period = Period.month;
  int filter = 0; // 0 all, 1 in, 2 out

  @override
  Widget build(BuildContext context) {
    final s = context.watch<ShopStore>();
    final p = s.profile;
    final sales = s.sales.where((x) => inPeriod(x.date, period)).toList();
    final purchases = s.purchases.where((x) => inPeriod(x.date, period)).toList();
    final payments = s.payments.where((x) => inPeriod(x.date, period)).toList();
    final totals = totalsFor(sales, purchases);
    var list = buildTxns(sales: sales, purchases: purchases, payments: payments);
    if (filter == 1) list = list.where((e) => e.isIncome).toList();
    if (filter == 2) list = list.where((e) => !e.isIncome).toList();
    final incomeWithPayments = totals.income + payments.fold(0.0, (a, x) => a + (x.allocatedToDues ?? 0));

    return SafeArea(
      bottom: false,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 120), children: [
        Text(p.accountingLabel, style: ts(22, weight: FontWeight.w800)),
        const SizedBox(height: 12),
        PillTabs(labels: const ['আজ', 'এই মাস', 'এই বছর', 'সকল'], index: Period.values.indexOf(period), onChanged: (i) => setState(() => period = Period.values[i])),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _Box(label: 'আয়', value: currency(incomeWithPayments), tone: Tone.green)),
          const SizedBox(width: 10),
          Expanded(child: _Box(label: 'খরচ', value: currency(totals.expense), tone: Tone.rose)),
        ]),
        const SizedBox(height: 12),
        PillTabs(labels: const ['সব', 'আয়', 'খরচ'], index: filter, tones: const [Tone.brand, Tone.green, Tone.rose], onChanged: (i) => setState(() => filter = i)),
        const SizedBox(height: 14),
        if (list.isEmpty)
          const EmptyState(emoji: '📒', text: 'এই সময়ে কোনো লেনদেন নেই')
        else
          for (final x in list)
            TxnTile(
              key: ValueKey('${x.kind}-${x.id}'),
              txn: x,
              onTap: () => _detail(context, x),
              onLongPress: () => _delete(context, x),
            ),
      ]),
    );
  }

  Future<void> _delete(BuildContext context, Txn x) async {
    final s = context.read<ShopStore>();
    if (x.kind == TxnKind.payment) return toast(context, 'আদায়ের এন্ট্রি মোছা যায় না', error: true);
    if (!await confirm(context, 'এন্ট্রি মুছবেন?', body: '${x.title} · ${currency(x.amount)}', yes: 'মুছুন')) return;
    if (x.kind == TxnKind.purchase) {
      s.deletePurchase(x.id);
    } else {
      s.deleteSale(x.id);
    }
    if (context.mounted) toast(context, 'এন্ট্রি মোছা হয়েছে');
  }

  void _detail(BuildContext context, Txn x) {
    final sale = x.sale;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(x.title, style: ts(18, weight: FontWeight.w800)),
          Text(formatDate(parseDate(x.date) ?? DateTime.now(), 'MMMM d, yyyy'), style: ts(12.5, color: context.colors.muted)),
          const SizedBox(height: 12),
          if (sale != null)
            for (final i in sale.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  Expanded(child: Text('${i.name}  ×${bnNumber(i.qty, 3)}', style: ts(14))),
                  Text(currency(i.qty * i.unitPrice), style: ts(14, weight: FontWeight.w600)),
                ]),
              )
          else
            Text(x.subtitle, style: ts(14)),
          const Divider(height: 24),
          Row(children: [Text('মোট', style: ts(15, weight: FontWeight.w600)), const Spacer(), Text(currency(x.amount), style: ts(18, weight: FontWeight.w800))]),
          if (sale != null && sale.isCredit) ...[
            const SizedBox(height: 6),
            Row(children: [Text('জমা', style: ts(13, color: context.colors.muted)), const Spacer(), Text(currency(sale.paid), style: ts(13, weight: FontWeight.w600))]),
            Row(children: [Text('বাকি', style: ts(13, color: context.colors.muted)), const Spacer(), Text(currency(sale.outstanding), style: ts(13, weight: FontWeight.w700, color: Brand.rose600))]),
          ],
          const SizedBox(height: 14),
          if (x.kind != TxnKind.payment)
            OutlinedButton(
              onPressed: () {
                Navigator.pop(context);
                _delete(context, x);
              },
              child: Text('মুছুন', style: ts(14, weight: FontWeight.w700, color: Brand.rose600)),
            ),
        ]),
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.label, required this.value, required this.tone});
  final String label;
  final String value;
  final Tone tone;
  @override
  Widget build(BuildContext context) {
    final t = context.tone(tone);
    return ToneCard(
      tone: tone,
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: ts(12, weight: FontWeight.w600, color: t.fg)),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: ts(20, weight: FontWeight.w800, color: t.fg))),
      ]),
    );
  }
}
