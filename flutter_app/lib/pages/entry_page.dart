import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/models.dart';
import '../core/profiles.dart';
import '../core/salon_menu.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/item_lines.dart';
import '../ui/widgets.dart';

/// The "new entry" screen. Shops: cash sale / credit sale / payment received / purchase. Other account types
/// have exactly two tabs: money in and money out (a person + an amount, plus an item where it makes sense).
class EntryPage extends StatefulWidget {
  const EntryPage({super.key, this.initialTab = 0});
  final int initialTab;
  @override
  State<EntryPage> createState() => _EntryPageState();
}

class _EntryPageState extends State<EntryPage> {
  late int tab = widget.initialTab;

  @override
  void didUpdateWidget(EntryPage old) {
    super.didUpdateWidget(old);
    if (old.initialTab != widget.initialTab) tab = widget.initialTab;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ShopStore>().profile;
    final labels = p.isRetail ? [p.cashTab, p.secondTab, 'বাকি আদায়', 'ক্রয় / খরচ'] : [p.cashTab, p.secondTab];
    final tones = p.isRetail ? [Tone.brand, Tone.brand, Tone.green, Tone.rose] : [Tone.green, Tone.rose];
    final t = tab.clamp(0, labels.length - 1);
    return SafeArea(
      bottom: false,
      child: ListView(padding: EdgeInsets.fromLTRB(16, 14, 16, pageBottomPad(context)), children: [
        Text(p.isRetail ? 'নতুন এন্ট্রি' : (t == 0 ? p.cashTitle : p.secondTitle), style: ts(22, weight: FontWeight.w800)),
        const SizedBox(height: 12),
        PillTabs(labels: labels, index: t, tones: tones, onChanged: (i) => setState(() => tab = i)),
        const SizedBox(height: 14),
        KeyedSubtree(key: ValueKey('${p.key}-$t'), child: _form(p, t)),
      ]),
    );
  }

  Widget _form(Profile p, int t) {
    if (p.isRetail) {
      return switch (t) {
        0 => const _InvoiceForm(credit: false),
        1 => const _InvoiceForm(credit: true),
        2 => const _PaymentForm(),
        _ => const _PurchaseForm(),
      };
    }
    return _SimpleForm(profile: p, expense: t == 1);
  }
}

double? _num(String s) => double.tryParse(toAsciiDigits(s).trim());

/// "১২৩" typed on a Bengali keyboard -> 123.
String toAsciiDigits(String s) {
  const bn = '০১২৩৪৫৬৭৮৯';
  return s.split('').map((ch) {
    final i = bn.indexOf(ch);
    return i >= 0 ? '$i' : ch;
  }).join();
}

// ---- personal / samity / salon / education ------------------------------------------------------------

class _SimpleForm extends StatefulWidget {
  const _SimpleForm({required this.profile, required this.expense});
  final Profile profile;
  final bool expense;
  @override
  State<_SimpleForm> createState() => _SimpleFormState();
}

class _SimpleFormState extends State<_SimpleForm> {
  final person = TextEditingController(); // who (member / student / customer / paid to)
  final name = TextEditingController(); // what it is for (খাত / সেবা / ফি)
  final amount = TextEditingController();
  String _filled = ''; // the amount we filled in ourselves (salon price), so a typed one is never replaced

  /// Salon income: picking a service fills in its price.
  void _fillPrice(String service) {
    if (!p.isSalon || expense || (amount.text.isNotEmpty && amount.text != _filled)) return;
    final price = salonPrice(service, context.read<ShopStore>().products);
    _filled = price == null ? '' : (price == price.roundToDouble() ? price.toInt().toString() : price.toString());
    amount.text = _filled;
  }

  Profile get p => widget.profile;
  bool get expense => widget.expense;

  /// Personal accounts: income has only the item name and the amount; money out also has the person.
  bool get needsPerson => switch (p.key) {
        ProfileKey.personal => false,
        ProfileKey.samity => true,
        ProfileKey.education => !expense,
        _ => false,
      };
  bool get hasPersonField => p.isPersonal ? expense : (needsPerson || (p.isSalon && !expense) || expense);

  String get personLabel {
    if (expense) return p.isPersonal ? 'ব্যক্তির নাম' : (p.isSamity ? 'সদস্যের নাম' : 'প্রাপকের নাম (ঐচ্ছিক)');
    return switch (p.key) {
      ProfileKey.samity => 'সদস্যের নাম',
      ProfileKey.education => 'শিক্ষার্থীর নাম',
      ProfileKey.retail => '${p.customerWord}ের নাম (ঐচ্ছিক)',
      _ => 'কাস্টমারের নাম (ঐচ্ছিক)',
    };
  }

  String get nameLabel => p.isPersonal || p.isSamity || expense ? 'খাতের নাম' : (p.isSalon ? 'সেবার নাম' : 'ফি-এর নাম');

  @override
  void dispose() {
    person.dispose();
    name.dispose();
    amount.dispose();
    super.dispose();
  }

  void save() {
    final store = context.read<ShopStore>();
    final v = _num(amount.text);
    final item = name.text.trim();
    final who = person.text.trim();
    if (item.isEmpty) return toast(context, '$nameLabel লিখুন', error: true);
    if (v == null || v <= 0) return toast(context, 'টাকার পরিমাণ লিখুন', error: true);
    if (needsPerson && who.isEmpty) return toast(context, '$personLabel লিখুন', error: true);
    final known = store.products.where((x) => x.name.trim().toLowerCase() == item.toLowerCase()).firstOrNull;
    final productId = known?.id ?? 'entry:$item';
    if (expense) {
      store.recordPurchase(supplier: who.isEmpty ? item : who, items: [PurchaseItem(productId: productId, name: item, qty: 1, unitCost: v)]);
    } else {
      final sale = store.recordSale(
        customer: who.isEmpty ? 'অজানা' : who,
        items: [SaleItem(productId: productId, name: item, qty: 1, unitPrice: v, unitCost: 0)],
        saleType: 'cash',
      );
      if (sale == null) return toast(context, 'সংরক্ষণ করা যায়নি', error: true);
    }
    person.clear();
    name.clear();
    amount.clear();
    toast(context, expense ? 'খরচ সংরক্ষিত হয়েছে' : '${p.cashTitle} সংরক্ষিত হয়েছে', detail: '$item · ${currency(v)}');
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ShopStore>();
    final tone = expense ? Tone.rose : Tone.green;
    final t = context.tone(tone);
    final people = store.customerNames;
    final items = {
      ...store.products.where((e) => !(p.isSalon && isRetiredService(e))).map((e) => e.name.trim()).where((e) => e.isNotEmpty),
      if (p.isSalon && !expense) ...salonServiceNames(store.hiddenServices),
    }.toList();
    return ToneCard(
      tone: tone,
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(formatDate(DateTime.now(), 'MMMM d, yyyy'), style: ts(18, weight: FontWeight.w700))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: context.isDark ? Colors.white.withValues(alpha: .08) : Colors.white.withValues(alpha: .7), borderRadius: BorderRadius.circular(20)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: t.ctaStart, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text(expense ? 'খরচ' : (p.isPersonal ? 'আয়' : p.cashTitle), style: ts(12, weight: FontWeight.w700, color: t.fg)),
            ]),
          ),
        ]),
        const SizedBox(height: 16),
        if (hasPersonField) ...[
          SuggestField(label: personLabel, controller: person, suggestions: people, hint: '$personLabel লিখুন', focusColor: t.ctaStart),
          const SizedBox(height: 14),
        ],
        SuggestField(label: nameLabel, controller: name, suggestions: items, hint: '$nameLabel লিখুন', focusColor: t.ctaStart, onChanged: _fillPrice),
        const SizedBox(height: 14),
        LabeledField(label: 'টাকার পরিমাণ', controller: amount, number: true, hint: 'টাকার পরিমাণ লিখুন', focusColor: t.ctaStart),
        const SizedBox(height: 18),
        Cta(label: expense ? 'খরচ সংরক্ষণ' : '${p.cashTitle} সংরক্ষণ', icon: '💾', tone: tone, onPressed: save),
      ]),
    );
  }
}

// ---- shop forms -------------------------------------------------------------------------------------------

class _InvoiceForm extends StatefulWidget {
  const _InvoiceForm({required this.credit});
  final bool credit;
  @override
  State<_InvoiceForm> createState() => _InvoiceFormState();
}

class _InvoiceFormState extends State<_InvoiceForm> {
  final customer = TextEditingController();
  final paid = TextEditingController();
  final lines = <Line>[];

  @override
  void dispose() {
    customer.dispose();
    paid.dispose();
    super.dispose();
  }

  double get total => lines.fold(0.0, (s, l) => s + l.qty * l.price);

  void save() {
    final store = context.read<ShopStore>();
    if (lines.isEmpty) return toast(context, 'কমপক্ষে একটি পণ্য যোগ করুন', error: true);
    if (widget.credit && customer.text.trim().isEmpty) return toast(context, '${store.profile.customerWord}ের নাম লিখুন', error: true);
    final adv = widget.credit ? (_num(paid.text) ?? 0) : null;
    final sale = store.recordSale(
      customer: customer.text.trim().isEmpty ? 'অজানা' : customer.text.trim(),
      items: [for (final l in lines) SaleItem(productId: l.product.id, name: l.product.name, qty: l.qty, unitPrice: l.price, unitCost: l.product.costPrice)],
      saleType: widget.credit ? 'credit' : 'cash',
      amountPaid: adv?.clamp(0, total).toDouble(),
    );
    if (sale == null) return toast(context, 'স্টকে যথেষ্ট নেই', error: true);
    toast(context, widget.credit ? 'বাকি বিক্রি সংরক্ষিত হয়েছে' : 'বিক্রি সংরক্ষিত হয়েছে', detail: currency(sale.total));
    setState(() {
      lines.clear();
      customer.clear();
      paid.clear();
    });
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ShopStore>();
    final p = store.profile;
    final tone = widget.credit ? Tone.brand : Tone.green;
    final t = context.tone(tone);
    return ToneCard(
      tone: tone,
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SuggestField(
          label: widget.credit ? '${store.profile.customerWord}ের নাম' : '${store.profile.customerWord}ের নাম (ঐচ্ছিক)',
          controller: customer,
          suggestions: store.customerNames,
          hint: '${store.profile.customerWord}ের নাম লিখুন',
          focusColor: t.ctaStart,
        ),
        const SizedBox(height: 14),
        ItemLines(lines: lines, onChanged: () => setState(() {}), products: store.products, tracksStock: p.tracksStock, itemWord: p.itemWord, tone: tone),
        const SizedBox(height: 14),
        if (widget.credit) ...[
          LabeledField(label: 'অগ্রিম জমা (ঐচ্ছিক)', controller: paid, number: true, hint: '৳০', focusColor: t.ctaStart, onChanged: (_) => setState(() {})),
          const SizedBox(height: 10),
        ],
        Row(children: [
          Text('মোট', style: ts(15, weight: FontWeight.w600)),
          const Spacer(),
          Text(currency(total), style: ts(22, weight: FontWeight.w800, color: t.fg)),
        ]),
        if (widget.credit && total > 0)
          Align(alignment: Alignment.centerRight, child: Text('বাকি ${currency((total - (_num(paid.text) ?? 0)).clamp(0, total))}', style: ts(12.5, color: context.colors.muted))),
        const SizedBox(height: 14),
        Cta(label: widget.credit ? 'বাকি বিক্রি সংরক্ষণ' : 'বিক্রি সংরক্ষণ', icon: '💾', tone: tone, onPressed: lines.isEmpty ? null : save),
      ]),
    );
  }
}

class _PaymentForm extends StatefulWidget {
  const _PaymentForm();
  @override
  State<_PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends State<_PaymentForm> {
  final who = TextEditingController();
  final amount = TextEditingController();
  final note = TextEditingController();

  @override
  void dispose() {
    who.dispose();
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ShopStore>();
    final due = store.dueByCustomer;
    final debtors = due.entries.where((e) => e.value > 0).map((e) => e.key).toList()..sort();
    final current = due[who.text.trim()] ?? 0;
    final t = context.tone(Tone.green);
    return ToneCard(
      tone: Tone.green,
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SuggestField(label: '${store.profile.customerWord}ের নাম', controller: who, suggestions: debtors, hint: 'যার কাছ থেকে টাকা পেলেন', focusColor: t.ctaStart, onChanged: (_) => setState(() {})),
        if (current > 0) Padding(padding: const EdgeInsets.only(top: 8, left: 4), child: Text('মোট বাকি ${currency(current)}', style: ts(13, weight: FontWeight.w600, color: Brand.rose600))),
        const SizedBox(height: 14),
        LabeledField(label: 'টাকার পরিমাণ', controller: amount, number: true, hint: 'টাকার পরিমাণ লিখুন', focusColor: t.ctaStart),
        const SizedBox(height: 14),
        LabeledField(label: 'নোট (ঐচ্ছিক)', controller: note, hint: 'নোট', focusColor: t.ctaStart),
        const SizedBox(height: 18),
        Cta(
          label: 'বাকি আদায় সংরক্ষণ',
          icon: '💾',
          tone: Tone.green,
          onPressed: () {
            final v = _num(amount.text);
            final name = who.text.trim();
            if (name.isEmpty) return toast(context, '${store.profile.customerWord}ের নাম লিখুন', error: true);
            if (v == null || v <= 0) return toast(context, 'টাকার পরিমাণ লিখুন', error: true);
            final applied = store.applyCustomerPayment(name, v, note: note.text);
            toast(context, 'আদায় সংরক্ষিত হয়েছে', detail: '$name · ${currency(applied)}');
            who.clear();
            amount.clear();
            note.clear();
            setState(() {});
            FocusScope.of(context).unfocus();
          },
        ),
      ]),
    );
  }
}

class _PurchaseForm extends StatefulWidget {
  const _PurchaseForm();
  @override
  State<_PurchaseForm> createState() => _PurchaseFormState();
}

class _PurchaseFormState extends State<_PurchaseForm> {
  final supplier = TextEditingController();
  final company = TextEditingController();
  final phone = TextEditingController();
  final lines = <Line>[];

  @override
  void dispose() {
    supplier.dispose();
    company.dispose();
    phone.dispose();
    super.dispose();
  }

  double get total => lines.fold(0.0, (s, l) => s + l.qty * l.price);

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ShopStore>();
    final t = context.tone(Tone.rose);
    final suppliers = store.purchases.map((e) => e.supplier.trim()).where((e) => e.isNotEmpty).toSet().toList();
    return ToneCard(
      tone: Tone.rose,
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SuggestField(label: 'পাইকারের নাম', controller: supplier, suggestions: suppliers, hint: 'পাইকারের নাম লিখুন', focusColor: t.ctaStart),
        const SizedBox(height: 14),
        LabeledField(label: 'কোম্পানি (ঐচ্ছিক)', controller: company, hint: 'কোম্পানির নাম', focusColor: t.ctaStart),
        const SizedBox(height: 14),
        LabeledField(label: 'ফোন (ঐচ্ছিক)', controller: phone, number: true, hint: 'ফোন নম্বর', focusColor: t.ctaStart),
        const SizedBox(height: 14),
        ItemLines(lines: lines, onChanged: () => setState(() {}), products: store.products, tracksStock: false, itemWord: store.profile.itemWord, purchase: true, tone: Tone.rose),
        const SizedBox(height: 14),
        Row(children: [
          Text('মোট', style: ts(15, weight: FontWeight.w600)),
          const Spacer(),
          Text(currency(total), style: ts(22, weight: FontWeight.w800, color: t.fg)),
        ]),
        const SizedBox(height: 14),
        Cta(
          label: 'ক্রয় সংরক্ষণ',
          icon: '💾',
          tone: Tone.rose,
          onPressed: lines.isEmpty
              ? null
              : () {
                  if (supplier.text.trim().isEmpty) return toast(context, 'পাইকারের নাম লিখুন', error: true);
                  final pur = store.recordPurchase(
                    supplier: supplier.text.trim(),
                    company: company.text.trim().isEmpty ? null : company.text.trim(),
                    phone: phone.text.trim().isEmpty ? null : phone.text.trim(),
                    items: [for (final l in lines) PurchaseItem(productId: l.product.id, name: l.product.name, qty: l.qty, unitCost: l.price)],
                  );
                  toast(context, 'ক্রয় সংরক্ষিত হয়েছে', detail: currency(pur.total));
                  setState(() {
                    lines.clear();
                    supplier.clear();
                    company.clear();
                    phone.clear();
                  });
                  FocusScope.of(context).unfocus();
                },
        ),
      ]),
    );
  }
}
