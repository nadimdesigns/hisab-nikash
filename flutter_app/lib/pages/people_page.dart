import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/models.dart';
import '../core/roles.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/txns.dart';
import '../ui/txn_tile.dart';
import '../ui/widgets.dart';
import 'role_people.dart';

/// Customers / members / students (with what each owes); the shop app adds employee and supplier tabs. Personal accounts see their savings here instead.
class PeoplePage extends StatefulWidget {
  const PeoplePage({super.key});
  @override
  State<PeoplePage> createState() => _PeoplePageState();
}

class _PeoplePageState extends State<PeoplePage> {
  String q = '';
  int tab = 0; // shop app: 0 সদস্য, 1 কর্মচারী, 2 সরবরাহকারী

  @override
  Widget build(BuildContext context) {
    final s = context.watch<ShopStore>();
    final p = s.profile;
    if (p.isPersonal) return const _Savings();
    final c = context.colors;
    final all = s.customers;
    final list = all.where((e) => q.trim().isEmpty || e.name.toLowerCase().contains(q.trim().toLowerCase())).toList();
    final totalDue = all.fold(0.0, (a, e) => a + e.due);
    return SafeArea(
      bottom: false,
      child: ListView(padding: EdgeInsets.fromLTRB(16, 14, 16, pageBottomPad(context)), children: [
        Padding(padding: const EdgeInsets.only(right: kAvatarGutter), child: Text(p.peopleLabel, style: ts(22, weight: FontWeight.w800))),
        const SizedBox(height: 12),
        if (p.isRetail) ...[
          PillTabs(
            labels: [
              '${AccountRole.customer.label} (${bnNumber(all.length)})',
              '${AccountRole.employee.label} (${bnNumber(s.employees.length)})',
              '${AccountRole.supplier.label} (${bnNumber(s.suppliers.length)})',
            ],
            index: tab,
            onChanged: (i) => setState(() {
              tab = i;
              q = '';
            }),
          ),
          const SizedBox(height: 12),
        ],
        if (p.isRetail && tab != 0)
          ...roleSection(context, AccountRole.listed[tab], q, (v) => setState(() => q = v))
        else ...[
        if (totalDue > 0)
          ToneCard(
            tone: Tone.rose,
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Text('মোট ${p.dueWord}', style: ts(14, weight: FontWeight.w600, color: context.tone(Tone.rose).fg)),
              const Spacer(),
              Text(currency(totalDue), style: ts(22, weight: FontWeight.w800, color: context.tone(Tone.rose).fg)),
            ]),
          ),
        const SizedBox(height: 12),
        TextField(onChanged: (v) => setState(() => q = v), style: ts(15), decoration: InputDecoration(hintText: '${p.customerWord} খুঁজুন', prefixIcon: const Icon(Icons.search))),
        const SizedBox(height: 12),
        FilledButton.icon(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: () => _add(context), icon: const Icon(Icons.person_add_alt_1, size: 20), label: Text('নতুন ${p.customerWord}', style: ts(15, weight: FontWeight.w700))),
        const SizedBox(height: 12),
        if (all.isEmpty)
          EmptyState(emoji: p.peopleIcon, text: 'এখনো কোনো ${p.customerWord} নেই')
        else
          for (final r in list)
            AppCard(
              margin: const EdgeInsets.only(bottom: 8),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PersonPage(name: r.name))),
              child: Row(children: [
                EmojiBadge(p.peopleIcon, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14.5, weight: FontWeight.w700)),
                    Text('${bnNumber(r.purchases + r.dueEntries)}টি এন্ট্রি · মোট ${currency(r.totalBilled)}', style: ts(12, color: c.muted)),
                  ]),
                ),
                if (r.due > 0)
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(p.dueWord, style: ts(10.5, color: c.muted)),
                    Text(currency(r.due), style: ts(14.5, weight: FontWeight.w800, color: Brand.rose600)),
                  ])
                else
                  Icon(Icons.chevron_right, color: c.muted),
              ]),
            ),
        ],
      ]),
    );
  }

  void _add(BuildContext context) {
    final store = context.read<ShopStore>();
    final name = TextEditingController();
    final phone = TextEditingController();
    showAppSheet<void>(context, builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('নতুন ${store.profile.customerWord}', style: ts(18, weight: FontWeight.w800)),
          const SizedBox(height: 14),
          LabeledField(label: 'নাম', controller: name, hint: 'নাম লিখুন', autofocus: true),
          const SizedBox(height: 12),
          LabeledField(label: 'ফোন (ঐচ্ছিক)', controller: phone, number: true, hint: '০১XXXXXXXXX'),
          const SizedBox(height: 18),
          Cta(
            label: 'সংরক্ষণ',
            onPressed: () {
              if (name.text.trim().isEmpty) return toast(ctx, 'নাম লিখুন', error: true);
              store.upsertProfile(name.text, CustomerProfile(phone: phone.text.trim().isEmpty ? null : phone.text.trim()));
              Navigator.pop(ctx);
            },
          ),
        ]),
      ),
    );
  }
}

/// One person: what they owe, their entries, receive a payment.
class PersonPage extends StatelessWidget {
  const PersonPage({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<ShopStore>();
    final p = s.profile;
    final c = context.colors;
    final key = name == 'Walk-in' ? '' : name;
    bool mine(String who) => (who.isEmpty ? 'Walk-in' : who) == name;
    final sales = s.sales.where((e) => mine(e.customer)).toList();
    final pays = s.payments.where((e) => mine(e.customer)).toList();
    final purchases = s.purchases.where((e) => e.supplier == key && key.isNotEmpty).toList();
    final due = s.dueByCustomer[name] ?? 0;
    final prof = s.customerProfiles[name];
    final txns = buildTxns(sales: sales, purchases: purchases, payments: pays);
    return Scaffold(
      appBar: AppBar(title: Text(name, style: ts(18, weight: FontWeight.w800)), backgroundColor: Colors.transparent, scrolledUnderElevation: 0),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 40), children: [
        ToneCard(
          tone: due > 0 ? Tone.rose : Tone.green,
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(due > 0 ? 'মোট ${p.dueWord}' : 'কোনো ${p.dueWord} নেই', style: ts(13, weight: FontWeight.w600, color: context.tone(due > 0 ? Tone.rose : Tone.green).fg)),
            Text(currency(due), style: ts(32, weight: FontWeight.w800, color: context.tone(due > 0 ? Tone.rose : Tone.green).fg)),
            if ((prof?.phone ?? '').isNotEmpty) Text('📞 ${toBengaliDigits(prof!.phone!)}', style: ts(13, color: c.muted)),
          ]),
        ),
        if (due > 0) ...[
          const SizedBox(height: 12),
          Cta(label: '${p.dueWord} আদায় করুন', icon: '💰', tone: Tone.green, onPressed: () => _receive(context, due)),
        ],
        SectionTitle('লেনদেন (${bnNumber(txns.length)})'),
        if (txns.isEmpty) const EmptyState(emoji: '🧾', text: 'কোনো লেনদেন নেই') else for (final t in txns) TxnTile(txn: t),
      ]),
    );
  }

  void _receive(BuildContext context, double due) {
    final store = context.read<ShopStore>();
    final amount = TextEditingController(text: due == due.roundToDouble() ? '${due.toInt()}' : '$due');
    showAppSheet<void>(context, builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('$nameর কাছ থেকে আদায়', style: ts(18, weight: FontWeight.w800)),
          const SizedBox(height: 14),
          LabeledField(label: 'টাকার পরিমাণ', controller: amount, number: true, autofocus: true, focusColor: Brand.em600),
          const SizedBox(height: 18),
          Cta(
            label: 'আদায় সংরক্ষণ',
            tone: Tone.green,
            onPressed: () {
              final v = double.tryParse(amount.text.trim());
              if (v == null || v <= 0) return toast(ctx, 'টাকার পরিমাণ লিখুন', error: true);
              final applied = store.applyCustomerPayment(name, v);
              Navigator.pop(ctx);
              toast(context, 'আদায় সংরক্ষিত হয়েছে', detail: currency(applied));
            },
          ),
        ]),
      ),
    );
  }
}

/// Personal accounts: all income - all expenses = savings.
class _Savings extends StatelessWidget {
  const _Savings();
  @override
  Widget build(BuildContext context) {
    final s = context.watch<ShopStore>();
    final r = savingsOf(s.sales, s.purchases);
    final tone = r.savings >= 0 ? Tone.green : Tone.rose;
    final t = context.tone(tone);
    final byMonth = <String, double>{};
    for (final x in s.sales) {
      final d = parseDate(x.date);
      if (d != null) byMonth[formatDate(d, 'MMM yy')] = (byMonth[formatDate(d, 'MMM yy')] ?? 0) + receivedOf(x);
    }
    return SafeArea(
      bottom: false,
      child: ListView(padding: EdgeInsets.fromLTRB(16, 14, 16, pageBottomPad(context)), children: [
        Text('সঞ্চয়', style: ts(22, weight: FontWeight.w800)),
        const SizedBox(height: 14),
        ToneCard(
          tone: tone,
          padding: const EdgeInsets.all(22),
          child: Column(children: [
            Row(children: [Text('মোট আয়', style: ts(15)), const Spacer(), Text(currency(r.income), style: ts(16, weight: FontWeight.w700, color: context.tone(Tone.green).fg))]),
            const SizedBox(height: 12),
            Row(children: [Text('মোট খরচ', style: ts(15)), const Spacer(), Text('− ${currency(r.expense)}', style: ts(16, weight: FontWeight.w700, color: context.tone(Tone.rose).fg))]),
            Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Divider(color: t.border, height: 1)),
            Row(children: [Text('সঞ্চয়', style: ts(16, weight: FontWeight.w700)), const Spacer(), Text(currency(r.savings), style: ts(28, weight: FontWeight.w800, color: t.fg))]),
          ]),
        ),
      ]),
    );
  }
}
