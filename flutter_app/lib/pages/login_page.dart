import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/auth.dart';
import '../core/catalog_data.dart';
import '../core/flavor.dart';
import '../ui/pull_to_update.dart';
import '../core/profiles.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/widgets.dart';

enum _Step { mother, shop, phone, pin }

/// Onboarding (what is the account for?) + phone and PIN sign up / log in. A number that already has an
/// account is just logged in: its own type and data are never replaced by the onboarding choice.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.skipOnboarding = false});
  final bool skipOnboarding;
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late _Step step = widget.skipOnboarding ? _Step.phone : (flavor.isShop ? _Step.shop : _Step.phone);
  String type = flavor.fixedType ?? 'grocery';
  final phone = TextEditingController();
  final pin = TextEditingController();
  final confirmPin = TextEditingController();
  bool? existing;
  bool checking = false;
  bool busy = false;
  String? error;
  int _token = 0;

  @override
  void dispose() {
    phone.dispose();
    pin.dispose();
    confirmPin.dispose();
    super.dispose();
  }

  Future<void> _onPhone(String raw) async {
    final v = normalizePhone(raw);
    if (v != phone.text) {
      phone.value = TextEditingValue(text: v, selection: TextSelection.collapsed(offset: v.length));
    }
    final token = ++_token;
    setState(() {
      existing = null;
      checking = false;
      error = null;
      pin.clear();
      confirmPin.clear();
    });
    if (v.length != 11) return;
    if (!validBdPhone(v)) return setState(() => error = 'সঠিক মোবাইল নম্বর দিন (যেমন: 01712345678)');
    setState(() => checking = true);
    final has = await context.read<AuthService>().phoneHasAccount(v);
    if (token != _token || !mounted) return;
    setState(() {
      existing = has;
      checking = false;
      step = _Step.pin;
    });
  }

  Future<void> _submit() async {
    if (busy || existing == null) return;
    final auth = context.read<AuthService>();
    final store = context.read<ShopStore>();
    final p = toAsciiDigitsLocal(pin.text);
    if (!RegExp(r'^\d{4}$').hasMatch(p)) return setState(() => error = 'পিন ৪ সংখ্যার হতে হবে');
    if (existing == false && toAsciiDigitsLocal(confirmPin.text) != p) {
      confirmPin.clear();
      return setState(() => error = 'পিন দুটি মিলছে না।');
    }
    setState(() {
      busy = true;
      error = null;
    });
    final r = existing == true ? await auth.signIn(phone.text, p) : await auth.signUp(phone.text, p);
    if (!r.isOk) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = r.error;
        pin.clear();
        confirmPin.clear();
      });
      return;
    }
    if (existing == false && !r.alreadyRegistered && r.userId != null) {
      // Only a brand-new account takes the onboarding choices (type + starting items). This runs even when signing
      // in has already replaced this page. A shop starts with an empty stock page and picks from its catalog there.
      final shop = isRetailShopType(type);
      store.seedNewAccount(r.userId!, type, shop ? const [] : (starterItemsByType[type] ?? const []), openStock: shop);
      if (flavor.isShop) await auth.saveShopType(type); // permanent: every device that signs in gets this type
    }
    if (mounted) setState(() => busy = false);
  }

  String toAsciiDigitsLocal(String s) {
    const bn = '০১২৩৪৫৬৭৮৯';
    return s.split('').map((ch) => bn.contains(ch) ? '${bn.indexOf(ch)}' : ch).join();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: PullToUpdate(
          child: Center(
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Container(
                decoration: BoxDecoration(
                  color: context.isDark ? Brand.b950.withValues(alpha: .35) : Brand.b50.withValues(alpha: .7),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: context.isDark ? Brand.b800.withValues(alpha: .3) : Brand.b200),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 22),
                    decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: context.isDark ? [Brand.start.withValues(alpha: .28), Brand.end.withValues(alpha: .14)] : [Color.lerp(Brand.start, Colors.white, .84)!, Color.lerp(Brand.end, Colors.white, .86)!])),
                    child: Column(children: [
                      Image.asset(flavor.logo, width: 84, height: 84),
                      const SizedBox(height: 10),
                      Text(flavor.name, style: ts(24, weight: FontWeight.w800)),
                    ]),
                  ),
                  Padding(padding: const EdgeInsets.fromLTRB(18, 20, 18, 22), child: _body(c)),
                ]),
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }

  Widget _body(AppColors c) {
    switch (step) {
      case _Step.mother:
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('কিসের হিসাব রাখতে চান?', textAlign: TextAlign.center, style: ts(19, weight: FontWeight.w800)),
          const SizedBox(height: 14),
          _grid(motherTypes, (t) {
            if (t.id == 'dokan') {
              setState(() => step = _Step.shop);
            } else {
              setState(() {
                type = t.id == 'other' ? 'other' : t.id;
                step = _Step.phone;
              });
            }
          }),
          const SizedBox(height: 14),
          Center(child: TextButton(onPressed: () => setState(() => step = _Step.phone), child: Text('ইতিমধ্যে অ্যাকাউন্ট আছে? লগইন করুন', style: ts(14, weight: FontWeight.w600, color: Brand.b600)))),
        ]);
      case _Step.shop:
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('কী ধরনের দোকান?', textAlign: TextAlign.center, style: ts(19, weight: FontWeight.w800)),
          const SizedBox(height: 14),
          _grid(shopTypes, (t) => setState(() {
                type = t.id;
                step = _Step.phone;
              })),
          const SizedBox(height: 10),
          Center(child: TextButton(onPressed: () => setState(() => step = _Step.phone), child: Text('ইতিমধ্যে অ্যাকাউন্ট আছে? লগইন করুন', style: ts(14, weight: FontWeight.w600, color: Brand.b600)))),
        ]);
      case _Step.phone:
      case _Step.pin:
        final pinStep = step == _Step.pin && existing != null;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(existing == null ? 'মোবাইল নম্বর দিন' : (existing! ? 'স্বাগতম! পিন দিন' : 'নতুন অ্যাকাউন্ট · পিন দিন'), textAlign: TextAlign.center, style: ts(19, weight: FontWeight.w800)),
          if (existing == false) Padding(padding: const EdgeInsets.only(top: 4), child: Text(flavor.isShop ? typeTitle(type) : flavor.subtitle, textAlign: TextAlign.center, style: ts(13, color: c.muted))),
          const SizedBox(height: 16),
          LabeledField(label: 'মোবাইল নম্বর', controller: phone, number: true, hint: '01XXXXXXXXX', maxLength: 11, onChanged: _onPhone),
          if (checking) Padding(padding: const EdgeInsets.only(top: 10), child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: Brand.b500)))),
          if (pinStep) ...[
            const SizedBox(height: 14),
            LabeledField(label: '৪ সংখ্যার পিন', controller: pin, number: true, obscure: true, maxLength: 4, hint: '••••', onChanged: (v) {
              if (existing == true && v.length == 4) _submit();
            }),
            if (existing == false) ...[
              const SizedBox(height: 14),
              LabeledField(label: 'পিন আবার দিন', controller: confirmPin, number: true, obscure: true, maxLength: 4, hint: '••••', onChanged: (v) {
                if (v.length == 4) _submit();
              }),
            ],
            const SizedBox(height: 18),
            Cta(label: existing! ? 'লগইন' : 'অ্যাকাউন্ট তৈরি করুন', busy: busy, onPressed: _submit),
          ],
          if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, textAlign: TextAlign.center, style: ts(13.5, weight: FontWeight.w600, color: Brand.rose600))),
          const SizedBox(height: 8),
          if (flavor.isShop)
            Center(child: TextButton(onPressed: () => setState(() { step = _Step.shop; existing = null; error = null; }), child: Text('← দোকানের ধরন বদলান', style: ts(13.5, weight: FontWeight.w600)))),
        ]);
    }
  }

  Widget _grid(List<TypeChoice> items, void Function(TypeChoice) onTap) => GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.25,
        children: [
          for (final t in items)
            GestureDetector(
              onTap: () => onTap(t),
              child: Container(
                decoration: BoxDecoration(color: context.isDark ? Colors.white.withValues(alpha: .07) : Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: context.isDark ? Brand.b800.withValues(alpha: .5) : Brand.b200)),
                padding: const EdgeInsets.all(10),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(t.emoji, style: const TextStyle(fontSize: 34)),
                  const SizedBox(height: 8),
                  Text(t.title, textAlign: TextAlign.center, style: ts(12.5, weight: FontWeight.w500, height: 1.3)),
                ]),
              ),
            ),
        ],
      );
}
