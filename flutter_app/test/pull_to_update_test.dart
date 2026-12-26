import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabnikash/core/updater.dart';
import 'package:hisabnikash/ui/pull_to_update.dart';

class _Fake implements AppUpdater {
  _Fake(this.result);
  final UpdateResult result;
  int calls = 0;
  @override
  Future<UpdateResult> check({void Function()? onDownloading}) async {
    calls++;
    return result;
  }
}

void main() {
  Future<void> swipe(WidgetTester t, _Fake fake, VoidCallback close) async {
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        // The same shape as the shell: the pull is caught from a list inside an IndexedStack, even a short one.
        body: PullToUpdate(updater: fake, closeApp: close, child: IndexedStack(children: [ListView(children: const [Text('row')])])),
      ),
    ));
    await t.fling(find.text('row'), const Offset(0, 400), 1000);
    await t.pumpAndSettle();
  }

  testWidgets('a downloaded update asks to close the app', (t) async {
    var closed = 0;
    final fake = _Fake(UpdateResult.ready);
    await swipe(t, fake, () => closed++);
    expect(fake.calls, 1);
    expect(find.text('নতুন আপডেট প্রস্তুত'), findsOneWidget);
    await t.tap(find.text('অ্যাপ বন্ধ করুন'));
    await t.pumpAndSettle();
    expect(closed, 1);
  });

  testWidgets('no popup when there is nothing new', (t) async {
    var closed = 0;
    await swipe(t, _Fake(UpdateResult.none), () => closed++);
    expect(find.text('নতুন আপডেট প্রস্তুত'), findsNothing);
    expect(closed, 0);
  });
}
