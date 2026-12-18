import 'package:flutter/material.dart';

import 'app_scope.dart';
import 'feedback_layer.dart';
import 'pages/auth_page.dart';
import 'pages/browse_page.dart';
import 'pages/detail_page.dart';
import 'pages/help_page.dart';
import 'pages/home_page.dart';
import 'pages/planner_page.dart';
import 'pages/profile_page.dart';
import 'pages/saved_page.dart';
import 'pages/share_page.dart';
import 'pages/shopping_page.dart';
import 'storage_native.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore(await openCookMateStorage());
  runApp(CookMateApp(store: store));
}

class CookMateApp extends StatelessWidget {
  const CookMateApp({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => MaterialApp(
        title: 'CookMate',
        debugShowCheckedModeBanner: false,
        theme: buildCmTheme(CmColors.light),
        darkTheme: buildCmTheme(CmColors.dark),
        themeMode: store.themeMode,
        initialRoute: '/',
        onGenerateRoute: _generateRoute,
        builder: (context, child) => AppScope(
          store: store,
          child: Stack(
            children: [
              ?child,
              FeedbackLayer(store: store),
            ],
          ),
        ),
      ),
    );
  }
}

Route<dynamic> _generateRoute(RouteSettings settings) {
  final name = settings.name ?? '/';
  final args = settings.arguments;
  final uri = Uri.parse(name);
  final path = uri.path.isEmpty ? '/' : uri.path;
  final query = uri.queryParameters;
  final Widget page;
  switch (path) {
    case '/recipes':
      page = const BrowsePage();
    case '/recipe':
      page = RecipeDetailPage(
        recipeId: query['id'] ?? (args is String ? args : null),
      );
    case '/saved':
      page = const SavedPage();
    case '/planner':
      page = const PlannerPage();
    case '/shopping':
      page = const ShoppingPage();
    case '/share':
      page = SharePage(editId: query['edit'] ?? (args is String ? args : null));
    case '/help':
      page = const HelpPage();
    case '/login':
      page = const AuthPage(signup: false);
    case '/signup':
      page = const AuthPage(signup: true);
    case '/profile':
      page = const ProfilePage();
    default:
      page = const HomePage();
  }
  return MaterialPageRoute<void>(
    settings: RouteSettings(name: name, arguments: args),
    builder: (_) => page,
  );
}
