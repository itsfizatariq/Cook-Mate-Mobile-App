import 'package:cookmate/main.dart';
import 'package:cookmate/storage.dart';
import 'package:cookmate/store.dart';
import 'package:cookmate/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<AppStore> pumpThemedApp(
  WidgetTester tester, {
  ThemeMode? mode,
  MemoryStore? storage,
  Size size = const Size(390, 5000),
}) async {
  final store = AppStore(storage ?? MemoryStore(), pbkdf2Iterations: 10);
  if (mode != null) store.setThemeMode(mode);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    store.dispose();
  });
  await tester.pumpWidget(CookMateApp(store: store));
  await tester.pumpAndSettle();
  return store;
}

double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void expectContrast(
  String label,
  Color foreground,
  Color background, {
  double minimum = 4.5,
}) {
  final ratio = contrastRatio(foreground, background);
  expect(
    ratio,
    greaterThanOrEqualTo(minimum),
    reason: '$label scored ${ratio.toStringAsFixed(2)}:1',
  );
}

CmColors colorsOf(WidgetTester tester) =>
    tester.element(find.byType(Scaffold).first).cm;

Brightness brightnessOf(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).first)).brightness;

Color? textColorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text).first).style?.color;

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

Future<void> flushTimers(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 16));
  await tester.pumpAndSettle();
}

void main() {
  group('CookMate palettes', () {
    test('light palette keeps the original website colors', () {
      expect(CmColors.light.background, const Color(0xFFFFF8EF));
      expect(CmColors.light.surface, const Color(0xFFFFFFFF));
      expect(CmColors.light.text, const Color(0xFF382B25));
      expect(CmColors.light.muted, const Color(0xFF6B5B50));
      expect(CmColors.light.brand, const Color(0xFFA7442E));
      expect(CmColors.light.green, const Color(0xFF45634A));
      expect(CmColors.light.line, const Color(0xFFE5D8CA));
    });

    test('light and dark text pairings pass WCAG AA contrast', () {
      for (final entry in [
        ('light', CmColors.light),
        ('dark', CmColors.dark),
      ]) {
        final name = entry.$1;
        final p = entry.$2;
        expectContrast('$name text on background', p.text, p.background);
        expectContrast('$name text on surface', p.text, p.surface);
        expectContrast('$name muted on background', p.muted, p.background);
        expectContrast('$name muted on surface', p.muted, p.surface);
        expectContrast('$name muted on disabled', p.muted, p.disabledBg);
        expectContrast('$name brand on background', p.brand, p.background);
        expectContrast('$name brand on surface', p.brand, p.surface);
        expectContrast('$name brand on tag', p.brand, p.tagBg);
        expectContrast('$name text on brand', p.onBrand, p.brand);
        expectContrast('$name green on background', p.green, p.background);
        expectContrast('$name green on surface', p.green, p.surface);
        expectContrast('$name green on progress', p.green, p.progressBg);
        expectContrast('$name green on tag', p.green, p.tagBg);
        expectContrast('$name tag text', p.tagText, p.tagBg);
        expectContrast('$name text on green', p.onGreen, p.green);
        expectContrast('$name flash text', p.onGreenSolid, p.greenSolid);
        expectContrast('$name undo notice text', p.onGreenSolid, p.greenSolid);
        expectContrast('$name undo action', p.onActionOnGreen, p.actionOnGreen);
        expectContrast('$name check mark', p.onCheckbox, p.checkbox);
        expectContrast('$name danger on surface', p.danger, p.surface);
        expectContrast('$name danger on error bg', p.danger, p.errorBg);
        expectContrast('$name error text', p.errorText, p.errorBg);
        expectContrast('$name notice text', p.noticeText, p.noticeBg);
        expectContrast('$name brand on review', p.brand, p.reviewBg);
        expectContrast('$name text on review', p.text, p.reviewBg);
        expectContrast('$name text on progress', p.text, p.progressBg);
      }
    });

    test('both palettes keep control borders and accents visible', () {
      for (final p in [CmColors.light, CmColors.dark]) {
        final name = p.isDark ? 'dark' : 'light';
        expectContrast(
          '$name input border on surface',
          p.inputBorder,
          p.surface,
          minimum: 3,
        );
        expectContrast(
          '$name control border on surface',
          p.controlBorder,
          p.surface,
          minimum: 3,
        );
        expectContrast(
          '$name focus ring on surface',
          p.green,
          p.surface,
          minimum: 3,
        );
        expectContrast(
          '$name brand outline on surface',
          p.brand,
          p.surface,
          minimum: 3,
        );
        expectContrast(
          '$name error border on surface',
          p.danger,
          p.surface,
          minimum: 3,
        );
        expectContrast(
          '$name progress fill on track',
          p.green,
          p.progressBorder,
          minimum: 3,
        );
        expectContrast(
          '$name checkbox on surface',
          p.checkbox,
          p.surface,
          minimum: 3,
        );
      }
    });
  });

  group('Appearance preference', () {
    test('theme mode defaults to system and persists across restarts', () {
      final storage = MemoryStore();
      final store = AppStore(storage, pbkdf2Iterations: 10);
      addTearDown(store.dispose);
      expect(store.themeMode, ThemeMode.system);

      store.setThemeMode(ThemeMode.dark);
      expect(store.themeMode, ThemeMode.dark);
      expect(storage.read('cookmate:themeMode'), '"dark"');

      final reloaded = AppStore(storage, pbkdf2Iterations: 10);
      addTearDown(reloaded.dispose);
      expect(reloaded.themeMode, ThemeMode.dark);

      reloaded.setThemeMode(ThemeMode.light);
      expect(storage.read('cookmate:themeMode'), '"light"');
      final again = AppStore(storage, pbkdf2Iterations: 10);
      addTearDown(again.dispose);
      expect(again.themeMode, ThemeMode.light);

      again.setThemeMode(ThemeMode.system);
      expect(storage.read('cookmate:themeMode'), '"system"');

      final unknown = MemoryStore({'cookmate:themeMode': '"sepia"'});
      final fallback = AppStore(unknown, pbkdf2Iterations: 10);
      addTearDown(fallback.dispose);
      expect(fallback.themeMode, ThemeMode.system);
    });

    testWidgets('appearance control switches themes without leaving Account', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final storage = MemoryStore();
      final store = await pumpThemedApp(tester, storage: storage);
      expect(store.themeMode, ThemeMode.system);
      expect(brightnessOf(tester), Brightness.light);
      expect(colorsOf(tester).brand, CmColors.light.brand);

      await openTab(tester, 'Account');
      expect(find.text('Appearance'), findsOneWidget);
      expect(
        find.text('Choose a theme for CookMate on this device.'),
        findsOneWidget,
      );
      for (final mode in ['system', 'light', 'dark']) {
        expect(find.byKey(Key('theme-option-$mode')), findsOneWidget);
      }

      Semantics tile(String mode) =>
          tester.widget<Semantics>(find.byKey(Key('theme-option-$mode')));
      expect(tile('system').properties.selected, isTrue);
      expect(tile('dark').properties.selected, isFalse);

      await tester.tap(find.byKey(const Key('theme-option-dark')));
      await tester.pumpAndSettle();

      expect(store.themeMode, ThemeMode.dark);
      expect(brightnessOf(tester), Brightness.dark);
      expect(colorsOf(tester).background, CmColors.dark.background);
      expect(colorsOf(tester).surface, CmColors.dark.surface);
      expect(textColorOf(tester, 'Appearance'), CmColors.dark.text);
      expect(find.text('Your profile'), findsOneWidget);
      expect(tile('dark').properties.selected, isTrue);
      expect(tile('light').properties.selected, isFalse);
      expect(storage.read('cookmate:themeMode'), '"dark"');

      expect(
        tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor,
        CmColors.dark.background,
      );
      expect(
        tester.widget<AppBar>(find.byType(AppBar).first).backgroundColor,
        CmColors.dark.surface,
      );
      expect(
        tester
            .widget<NavigationBarTheme>(find.byType(NavigationBarTheme))
            .data
            .backgroundColor,
        CmColors.dark.surface,
      );

      final selectedMaterial = tester.widget<Material>(
        find
            .descendant(
              of: find.byKey(const Key('theme-option-dark')),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(selectedMaterial.color, CmColors.dark.brand);
      expect(
        tester.widget<Text>(find.text('Dark')).style?.color,
        CmColors.dark.onBrand,
      );
      expect(
        tester.widget<Text>(find.text('Light')).style?.color,
        CmColors.dark.text,
      );

      await tester.tap(find.byKey(const Key('theme-option-light')));
      await tester.pumpAndSettle();
      expect(store.themeMode, ThemeMode.light);
      expect(brightnessOf(tester), Brightness.light);
      expect(textColorOf(tester, 'Appearance'), CmColors.light.text);
      expect(storage.read('cookmate:themeMode'), '"light"');
      expect(tile('light').properties.selected, isTrue);
    });

    testWidgets('system mode follows the phone while explicit modes override', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final store = await pumpThemedApp(tester);
      expect(store.themeMode, ThemeMode.system);
      expect(brightnessOf(tester), Brightness.dark);
      expect(colorsOf(tester).background, CmColors.dark.background);

      await openTab(tester, 'Account');
      await tester.tap(find.byKey(const Key('theme-option-light')));
      await tester.pumpAndSettle();
      expect(store.themeMode, ThemeMode.light);
      expect(brightnessOf(tester), Brightness.light);
      expect(colorsOf(tester).background, CmColors.light.background);

      await tester.tap(find.byKey(const Key('theme-option-system')));
      await tester.pumpAndSettle();
      expect(store.themeMode, ThemeMode.system);
      expect(brightnessOf(tester), Brightness.dark);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(brightnessOf(tester), Brightness.light);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(brightnessOf(tester), Brightness.dark);
    });
  });

  group('Dark theme rendering', () {
    testWidgets('dropdown menus use the dark surface and text colors', (
      tester,
    ) async {
      await pumpThemedApp(tester, mode: ThemeMode.dark);
      const dark = CmColors.dark;
      await openTab(tester, 'Recipes');

      final dropdown = tester.widget<DropdownButton<String>>(
        find.byType(DropdownButton<String>).first,
      );
      expect(dropdown.dropdownColor, dark.surface);
      expect(dropdown.style?.color, dark.text);
      expect((dropdown.icon as Icon).color, dark.text);

      await tester.tap(find.text('All categories'));
      await tester.pumpAndSettle();
      final dinner = find.text('Dinner').last;
      expect(dinner, findsOneWidget);
      expect(
        DefaultTextStyle.of(tester.element(dinner)).style.color,
        dark.text,
      );
      await tester.tap(dinner);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<DropdownButton<String>>(
              find.byType(DropdownButton<String>).first,
            )
            .value,
        'Dinner',
      );
      expect(
        DefaultTextStyle.of(
          tester.element(find.text('Dinner').first),
        ).style.color,
        dark.text,
      );
    });

    testWidgets('feedback notices and confirm dialogs use dark tokens', (
      tester,
    ) async {
      await pumpThemedApp(tester, mode: ThemeMode.dark);
      const dark = CmColors.dark;

      await tester.tap(find.text('Save').first);
      await tester.pumpAndSettle();
      expect(find.text('Recipe saved successfully.'), findsOneWidget);
      expect(
        textColorOf(tester, 'Recipe saved successfully.'),
        dark.noticeText,
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).color == dark.noticeBg,
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Saved').first);
      await tester.pumpAndSettle();
      expect(
        find.text('Remove this recipe from your saved list?'),
        findsOneWidget,
      );
      expect(
        tester.widget<Dialog>(find.byType(Dialog)).backgroundColor,
        dark.surface,
      );
      expect(
        textColorOf(tester, 'Remove this recipe from your saved list?'),
        dark.text,
      );
      final cancelButton = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Cancel'),
      );
      expect(cancelButton.style?.foregroundColor?.resolve({}), dark.brand);
      expect(cancelButton.style?.side?.resolve({})?.color, dark.brand);
      final confirmButton = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Confirm'),
      );
      expect(confirmButton.style?.backgroundColor?.resolve({}), dark.brand);
      expect(confirmButton.style?.foregroundColor?.resolve({}), dark.onBrand);

      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      const removed = 'Chicken Biryani removed from saved recipes.';
      expect(find.text(removed), findsOneWidget);
      expect(textColorOf(tester, removed), dark.onGreenSolid);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).color == dark.greenSolid,
        ),
        findsOneWidget,
      );
      expect(textColorOf(tester, '↶ Undo'), dark.onActionOnGreen);
      final undoButton = tester.widget<ElevatedButton>(
        find.byKey(const Key('undo-1')),
      );
      expect(
        undoButton.style?.backgroundColor?.resolve({}),
        dark.actionOnGreen,
      );
      expect(
        undoButton.style?.foregroundColor?.resolve({}),
        dark.onActionOnGreen,
      );
      await tester.tap(find.text('↶ Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Recipe restored to saved recipes.'), findsOneWidget);
      expect(
        textColorOf(tester, 'Recipe restored to saved recipes.'),
        dark.noticeText,
      );
      await flushTimers(tester);
    });

    testWidgets('form fields and validation use dark tokens', (tester) async {
      await pumpThemedApp(tester, mode: ThemeMode.dark);
      const dark = CmColors.dark;
      await openTab(tester, 'Account');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);

      final field = tester.widget<TextField>(find.byType(TextField).first);
      expect(field.style?.color, dark.text);
      expect(field.decoration?.fillColor, dark.surface);
      expect(field.decoration?.hintStyle?.color, dark.muted);
      expect(
        (field.decoration?.enabledBorder as OutlineInputBorder)
            .borderSide
            .color,
        dark.inputBorder,
      );
      expect(
        (field.decoration?.focusedBorder as OutlineInputBorder)
            .borderSide
            .color,
        dark.green,
      );

      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Please correct'), findsOneWidget);
      expect(textColorOf(tester, 'Welcome back'), dark.text);
      final summary = tester.widget<Container>(
        find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).color == dark.errorBg,
        ),
      );
      expect(
        (summary.decoration as BoxDecoration).border?.top.color,
        dark.danger,
      );
      final summaryTitle = tester.widget<Text>(
        find.textContaining('Please correct').first,
      );
      expect(summaryTitle.style?.color, dark.errorText);
      final errored = tester.widget<TextField>(find.byType(TextField).first);
      expect(errored.decoration?.errorStyle?.color, dark.danger);
      expect(errored.decoration?.errorText, isNotNull);
    });

    testWidgets('all screens render cleanly in dark mode at narrow widths', (
      tester,
    ) async {
      const dark = CmColors.dark;
      for (final width in [320.0, 390.0]) {
        final store = AppStore(MemoryStore(), pbkdf2Iterations: 10)
          ..setThemeMode(ThemeMode.dark);
        tester.view.physicalSize = Size(width, 5000);
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(CookMateApp(store: store));
        await tester.pumpAndSettle();
        expect(brightnessOf(tester), Brightness.dark);

        expect(
          textColorOf(tester, 'Discover. Plan.\nCook with Ease.'),
          dark.text,
        );
        expect(
          textColorOf(tester, 'YOUR EVERYDAY COOKING COMPANION'),
          dark.green,
        );
        final explore = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Explore Recipes'),
        );
        expect(explore.style?.backgroundColor?.resolve({}), dark.brand);
        expect(explore.style?.foregroundColor?.resolve({}), dark.onBrand);
        expect(tester.takeException(), isNull);

        await openTab(tester, 'Recipes');
        expect(find.text('12 recipes found'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Share recipe'));
        await tester.pumpAndSettle();
        expect(find.text('Share a recipe'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Saved recipes'));
        await tester.pumpAndSettle();
        expect(find.text('Saved recipes'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('View recipe').first);
        await tester.pumpAndSettle();
        expect(find.text('Add to weekly plan'), findsOneWidget);
        expect(find.text('Ingredients'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Add to plan'));
        await tester.pumpAndSettle();
        expect(store.plan(), {'Monday|Breakfast': 'biryani'});
        expect(
          textColorOf(tester, 'Recipe added to your meal plan.'),
          dark.noticeText,
        );

        await openTab(tester, 'Planner');
        expect(find.text('Weekly meal planner'), findsOneWidget);
        expect(textColorOf(tester, 'Monday'), dark.brand);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('View shopping list'));
        await tester.pumpAndSettle();
        expect(find.text('Shopping list'), findsOneWidget);
        expect(textColorOf(tester, 'Shopping progress'), dark.green);
        final progress = tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        );
        expect(progress.color, dark.green);
        expect(progress.backgroundColor, dark.progressBorder);
        expect(tester.takeException(), isNull);

        store.setChecked({
          for (final entry in store.shoppingState.items.entries)
            entry.key: true,
        });
        await tester.pumpAndSettle();
        expect(find.text('✓ Shopping Complete!'), findsOneWidget);
        expect(textColorOf(tester, '✓ Shopping Complete!'), dark.noticeText);
        expect(tester.takeException(), isNull);

        await openTab(tester, 'Account');
        expect(find.text('Appearance'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.widgetWithText(ElevatedButton, 'Help & About'));
        await tester.pumpAndSettle();
        expect(find.text('About CookMate'), findsOneWidget);
        expect(textColorOf(tester, 'About CookMate'), dark.brand);
        await tester.tap(find.text('How do I save a recipe?'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Open a recipe and select Save. Find it again on the Saved Recipes page.',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
        await tester.pumpAndSettle();
        expect(find.text('Welcome back'), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(find.byType(NavigationBar), findsNothing);

        await flushTimers(tester);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        store.dispose();
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });
}
