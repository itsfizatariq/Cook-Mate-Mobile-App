import 'dart:async';

import 'package:cookmate/app_scope.dart';
import 'package:cookmate/feedback_layer.dart';
import 'package:cookmate/meal_picker.dart';
import 'package:cookmate/pages/auth_page.dart';
import 'package:cookmate/pages/browse_page.dart';
import 'package:cookmate/pages/detail_page.dart';
import 'package:cookmate/pages/help_page.dart';
import 'package:cookmate/pages/home_page.dart';
import 'package:cookmate/pages/planner_page.dart';
import 'package:cookmate/pages/profile_page.dart';
import 'package:cookmate/pages/saved_page.dart';
import 'package:cookmate/pages/share_page.dart';
import 'package:cookmate/pages/shopping_page.dart';
import 'package:cookmate/storage.dart';
import 'package:cookmate/store.dart';
import 'package:cookmate/theme.dart';
import 'package:cookmate/ui.dart';
import 'package:flutter/material.dart';

const _screens = [
  'profile_light',
  'profile',
  'browse',
  'planner',
  'shopping',
  'shopping_complete',
  'detail',
  'share',
  'help',
  'login',
  'picker',
  'confirm',
  'saved',
];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore(MemoryStore(), pbkdf2Iterations: 10);
  store.setSaved(['biryani']);
  store.setPlan({'Monday|Breakfast': 'biryani', 'Tuesday|Dinner': 'pasta'});
  store.shoppingState;
  store.setPlan({
    'Monday|Breakfast': 'biryani',
    'Tuesday|Dinner': 'pasta',
    'Wednesday|Lunch': 'omelette',
  });
  final keys = store.shoppingState.items.keys.toList();
  store.setChecked({for (final key in keys.take(2)) key: true});
  runApp(_QaCycle(store: store));
}

class _QaCycle extends StatefulWidget {
  const _QaCycle({required this.store});
  final AppStore store;

  @override
  State<_QaCycle> createState() => _QaCycleState();
}

class _QaCycleState extends State<_QaCycle> {
  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _announce());
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || _index >= _screens.length - 1) return;
      setState(() {
        _index++;
        if (_screens[_index] == 'shopping_complete') {
          final keys = widget.store.shoppingState.items.keys;
          widget.store.setChecked({for (final key in keys) key: true});
        }
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _announce());
    });
  }

  void _announce() {
    if (!mounted) return;
    // ignore: avoid_print
    print('QA_SHOW ${_screens[_index]}');
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Widget _page(String screen) {
    return switch (screen) {
      'profile' || 'profile_light' => const ProfilePage(),
      'browse' => const BrowsePage(),
      'planner' => const PlannerPage(),
      'shopping' || 'shopping_complete' => const ShoppingPage(),
      'detail' => const RecipeDetailPage(recipeId: 'biryani'),
      'share' => const SharePage(),
      'help' => const HelpPage(),
      'login' => const AuthPage(signup: false),
      'signup' => const AuthPage(signup: true),
      'saved' => const SavedPage(),
      'picker' => const _DialogPreview(
        child: PlannerPage(),
        kind: _DialogKind.picker,
      ),
      'confirm' => const _DialogPreview(
        child: HomePage(),
        kind: _DialogKind.confirm,
      ),
      _ => const HomePage(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final screen = _screens[_index];
    final dark = screen != 'profile_light';
    return MaterialApp(
      key: ValueKey(screen),
      debugShowCheckedModeBanner: false,
      theme: buildCmTheme(dark ? CmColors.dark : CmColors.light),
      home: KeyedSubtree(key: ValueKey(screen), child: _page(screen)),
      builder: (context, child) => AppScope(
        store: widget.store,
        child: Stack(
          children: [
            ?child,
            FeedbackLayer(store: widget.store),
          ],
        ),
      ),
    );
  }
}

enum _DialogKind { picker, confirm }

class _DialogPreview extends StatefulWidget {
  const _DialogPreview({required this.child, required this.kind});
  final Widget child;
  final _DialogKind kind;

  @override
  State<_DialogPreview> createState() => _DialogPreviewState();
}

class _DialogPreviewState extends State<_DialogPreview> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.kind == _DialogKind.picker) {
        showDialog<String>(
          context: context,
          barrierColor: Colors.black.withValues(alpha: 0.62),
          builder: (_) => const MealPickerDialog(slotKey: 'Monday|Breakfast'),
        );
      } else {
        showConfirmDialog(context, 'Remove this recipe from your saved list?');
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
