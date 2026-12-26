import 'dart:io' show exit;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/updater.dart';

/// Swipe down on a page: sync the data and look for an app update. A downloaded update only starts with the next
/// launch, so a popup asks to close the app.
class PullToUpdate extends StatefulWidget {
  const PullToUpdate({super.key, required this.child, this.onRefresh, this.updater, this.closeApp});
  final Widget child;

  /// Extra work for the same swipe (cloud sync). It runs alongside the update check and is never waited for.
  final Future<void> Function()? onRefresh;
  final AppUpdater? updater;
  final VoidCallback? closeApp;

  @override
  State<PullToUpdate> createState() => _PullToUpdateState();
}

class _PullToUpdateState extends State<PullToUpdate> {
  late final AppUpdater _updater = widget.updater ?? ShorebirdAppUpdater();
  bool _asking = false;

  Future<void> _refresh() async {
    widget.onRefresh?.call().ignore();
    final messenger = ScaffoldMessenger.maybeOf(context);
    void say(String text) => messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text, style: ts(14, color: Colors.white)), duration: const Duration(seconds: 3)));
    final result = await _updater.check(onDownloading: () => say('নতুন আপডেট নামছে…'));
    if (!mounted) return;
    switch (result) {
      case UpdateResult.ready:
        messenger?.hideCurrentSnackBar();
        _askToClose().ignore(); // the spinner does not wait for the popup
      case UpdateResult.failed:
        say('আপডেট দেখা গেল না। ইন্টারনেট দেখে আবার টানুন।');
      case UpdateResult.none:
        break;
    }
  }

  Future<void> _askToClose() async {
    if (_asking) return;
    _asking = true;
    final close = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        title: Text('নতুন আপডেট প্রস্তুত', style: ts(18, weight: FontWeight.w800)),
        content: Text('আপডেট চালু করতে অ্যাপটি বন্ধ করুন, তারপর আবার খুলুন।', style: ts(14.5)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text('পরে', style: ts(14, weight: FontWeight.w600))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text('অ্যাপ বন্ধ করুন', style: ts(14, weight: FontWeight.w700, color: Colors.white))),
        ],
      ),
    );
    _asking = false;
    // Ends the process (SystemNavigator.pop only hides the app, and the patch would not start).
    if (close == true) (widget.closeApp ?? () => exit(0))();
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(onRefresh: _refresh, child: widget.child);
}
