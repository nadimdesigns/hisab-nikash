// Over-the-air Dart updates (Shorebird). A patch is downloaded here and takes effect the next time the app starts,
// so after downloading one the app asks to be closed. Builds not made with `shorebird release` report unavailable.
import 'package:shorebird_code_push/shorebird_code_push.dart';

/// The release this code was built as (`version:` in pubspec.yaml). A patch does not change it.
const appVersion = '2.1.0 (300)';

enum UpdateResult {
  /// Nothing newer (or this build cannot be patched).
  none,

  /// A patch is on the phone and starts with the next launch.
  ready,

  /// The check or the download failed (usually no internet).
  failed,
}

abstract class AppUpdater {
  /// Looks for a newer patch and downloads it. [onDownloading] is called when a download starts.
  Future<UpdateResult> check({void Function()? onDownloading});
}

class ShorebirdAppUpdater implements AppUpdater {
  ShorebirdAppUpdater([ShorebirdUpdater? updater]) : _updater = updater ?? ShorebirdUpdater();
  final ShorebirdUpdater _updater;

  @override
  Future<UpdateResult> check({void Function()? onDownloading}) async {
    if (!_updater.isAvailable) return UpdateResult.none;
    try {
      var status = await _updater.checkForUpdate();
      if (status == UpdateStatus.outdated) {
        onDownloading?.call();
        try {
          await _updater.update();
        } on UpdateException {
          // The automatic start-up download may have got there first: the status below decides.
        }
        status = await _updater.checkForUpdate();
        if (status == UpdateStatus.outdated) return UpdateResult.failed;
      }
      return status == UpdateStatus.restartRequired ? UpdateResult.ready : UpdateResult.none;
    } catch (_) {
      return UpdateResult.failed;
    }
  }

  /// The number of the patch that is running now; null for the unpatched release.
  Future<int?> currentPatch() async {
    if (!_updater.isAvailable) return null;
    try {
      return (await _updater.readCurrentPatch())?.number;
    } catch (_) {
      return null;
    }
  }
}
