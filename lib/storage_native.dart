import 'package:shared_preferences/shared_preferences.dart';

import 'storage.dart';

Future<KeyValueStore> openCookMateStorage() async =>
    PrefsStore(await SharedPreferences.getInstance());
