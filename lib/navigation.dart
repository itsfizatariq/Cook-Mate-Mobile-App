import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'app_scope.dart';
import 'seed_data.dart';
import 'store.dart';
import 'theme.dart';

/// Top-level destinations. These replace the stack instead of opening on top
/// of another tab, so tab roots never show a back button.
const Set<String> cmTabRoots = {'/', '/recipes', '/planner', '/profile'};

/// Switches between the four top-level tabs.
void cmSelectTab(BuildContext context, String route) {
  Navigator.of(context).pushNamedAndRemoveUntil(route, (r) => false);
}

/// Shared mobile frame: a compact app bar, scrollable page body, footer and
/// persistent bottom navigation for the main tabs.
class SiteScaffold extends StatefulWidget {
  const SiteScaffold({
    super.key,
    required this.pageKey,
    required this.child,
    this.showBottomNav = true,
  });

  final String pageKey;
  final Widget child;
  final bool showBottomNav;

  @override
  State<SiteScaffold> createState() => _SiteScaffoldState();
}

class _SiteScaffoldState extends State<SiteScaffold> {
  String? _flash;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final message = AppScope.read(context).consumeFlash();
      if (message != null && mounted) setState(() => _flash = message);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        toolbarHeight: 60,
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: c.line),
        ),
        title: Row(
          children: [
            if (canPop)
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded),
                color: c.text,
                tooltip: 'Back',
              )
            else
              const SizedBox(width: 12),
            Flexible(child: _BrandMark(onTap: () => cmSelectTab(context, '/'))),
          ],
        ),
      ),
      body: ColoredBox(
        color: c.background,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_flash != null) _FlashBanner(message: _flash!),
              widget.child,
              const CmFooter(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: widget.showBottomNav
          ? CmBottomNav(pageKey: widget.pageKey)
          : null,
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    return Semantics(
      button: true,
      label: 'CookMate home',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(
                  appIconAsset,
                  height: 32,
                  width: 32,
                  colorFilter: c.isDark
                      ? ColorFilter.mode(c.brand, BlendMode.srcIn)
                      : null,
                ),
                const SizedBox(width: 8),
                Text.rich(
                  TextSpan(
                    style: cmText(
                      c,
                      size: 24,
                      weight: FontWeight.w800,
                      letterSpacing: -0.6,
                      height: 1.1,
                    ),
                    children: [
                      TextSpan(
                        text: 'Cook',
                        style: TextStyle(color: c.text),
                      ),
                      TextSpan(
                        text: 'Mate',
                        style: TextStyle(color: c.brand),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CmBottomNav extends StatelessWidget {
  const CmBottomNav({super.key, required this.pageKey});
  final String pageKey;

  static const _routes = ['/', '/recipes', '/planner', '/profile'];
  static const _rootKeys = ['home', 'browse', 'planner', 'profile'];

  int get _index {
    switch (pageKey) {
      case 'browse':
      case 'saved':
      case 'detail':
        return 1;
      case 'planner':
      case 'shopping':
        return 2;
      case 'profile':
        return 3;
      case 'home':
      default:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final selected = _index;
    final atRoot = _rootKeys[selected] == pageKey;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: NavigationBarTheme(
        data: NavigationBarThemeData(
          height: 66,
          backgroundColor: c.surface,
          indicatorColor: c.brand.withValues(alpha: c.isDark ? 0.18 : 0.12),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final active = states.contains(WidgetState.selected);
            return cmText(
              c,
              size: 12,
              weight: active ? FontWeight.w700 : FontWeight.w600,
              color: active ? c.brand : c.muted,
              height: 1.2,
            );
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            final active = states.contains(WidgetState.selected);
            return IconThemeData(size: 24, color: active ? c.brand : c.muted);
          }),
        ),
        child: NavigationBar(
          selectedIndex: selected,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          onDestinationSelected: (index) {
            if (index == selected && atRoot) return;
            cmSelectTab(context, _routes[index]);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded),
              label: 'Recipes',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month_rounded),
              label: 'Planner',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Account',
            ),
          ],
        ),
      ),
    );
  }
}

class _FlashBanner extends StatelessWidget {
  const _FlashBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    return Container(
      width: double.infinity,
      color: c.greenSolid,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: cmText(c, color: c.onGreenSolid, weight: FontWeight.w600),
      ),
    );
  }
}

class CmFooter extends StatelessWidget {
  const CmFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    return Container(
      margin: const EdgeInsets.only(top: 32),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Column(
        children: [
          Text(
            'CookMate',
            style: cmText(c, size: 20, weight: FontWeight.w800, height: 1.2),
          ),
          const SizedBox(height: 6),
          Text(
            'Made with love by Fiza',
            textAlign: TextAlign.center,
            style: cmText(c, size: 14, color: c.muted),
          ),
        ],
      ),
    );
  }
}
