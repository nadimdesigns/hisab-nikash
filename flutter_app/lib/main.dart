import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'app_state.dart';
import 'core/auth.dart';
import 'core/cloud_sync.dart';
import 'core/config.dart';
import 'core/store.dart';
import 'core/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    systemNavigationBarColor: Brand.navBottom,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarContrastEnforced: false,
  ));
  final prefs = await SharedPreferences.getInstance();
  try {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
  } catch (_) {
    // Offline start: the stored account still opens; sync retries later.
  }
  final auth = AuthService(prefs)..init();
  final store = ShopStore(prefs)..load(auth.userId);
  final sync = CloudSync(prefs, auth, store);
  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AppState(prefs)),
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider.value(value: store),
      ChangeNotifierProvider.value(value: sync),
    ],
    child: const HisabApp(),
  ));
}
