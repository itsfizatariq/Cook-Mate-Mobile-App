import 'package:cookmate/main.dart';
import 'package:cookmate/storage.dart';
import 'package:cookmate/store.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

Future<AppStore> pumpApp(
  WidgetTester tester, {
  AppStore? store,
  Size size = const Size(390, 5000),
}) async {
  final s = store ?? AppStore(MemoryStore(), pbkdf2Iterations: 10);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    s.dispose();
  });
  await tester.pumpWidget(CookMateApp(store: s));
  await tester.pumpAndSettle();
  return s;
}

Future<void> flushTimers(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 16));
  await tester.pumpAndSettle();
}

Finder navLabel(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(navLabel(label));
  await tester.pumpAndSettle();
}

Future<void> openShareFromRecipes(WidgetTester tester) async {
  await openTab(tester, 'Recipes');
  await tester.tap(find.text('Share recipe'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('home renders and browse search and clear work', (tester) async {
    await pumpApp(tester);
    expect(find.text('Discover. Plan.\nCook with Ease.'), findsOneWidget);
    expect(find.text('Popular recipes'), findsOneWidget);
    expect(find.text('Chicken Biryani'), findsOneWidget);
    expect(find.text('Creamy Tomato Pasta'), findsOneWidget);
    expect(find.text('Fluffy Pancakes'), findsOneWidget);

    await tester.tap(find.text('Explore Recipes'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Back'), findsNothing);
    expect(find.text('12 recipes found'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'pasta');
    await tester.pumpAndSettle();
    expect(find.text('1 recipe found'), findsOneWidget);
    expect(find.text('Creamy Tomato Pasta'), findsOneWidget);
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('12 recipes found'), findsOneWidget);
    await flushTimers(tester);
  });

  testWidgets('saving, removing and undoing a saved recipe', (tester) async {
    final store = await pumpApp(tester);
    await tester.tap(find.text('Save').first);
    await tester.pumpAndSettle();
    expect(store.saved(), ['biryani']);
    expect(find.text('Recipe saved successfully.'), findsOneWidget);

    await tester.tap(find.text('Saved').first);
    await tester.pumpAndSettle();
    expect(
      find.text('Remove this recipe from your saved list?'),
      findsOneWidget,
    );
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(store.saved(), isEmpty);
    expect(
      find.text('Chicken Biryani removed from saved recipes.'),
      findsOneWidget,
    );

    await tester.tap(find.text('↶ Undo'));
    await tester.pumpAndSettle();
    expect(store.saved(), ['biryani']);
    expect(find.text('Recipe restored to saved recipes.'), findsOneWidget);
    await flushTimers(tester);
  });

  testWidgets('recipe details feed the planner and shopping list', (
    tester,
  ) async {
    final store = await pumpApp(tester);
    await tester.tap(find.text('View recipe').first);
    await tester.pumpAndSettle();
    expect(find.text('Add to weekly plan'), findsOneWidget);
    expect(find.text('Ingredients'), findsOneWidget);

    await tester.tap(find.text('Add to plan'));
    await tester.pumpAndSettle();
    expect(store.plan(), {'Monday|Breakfast': 'biryani'});
    expect(find.text('Recipe added to your meal plan.'), findsOneWidget);

    await tester.tap(find.text('View plan'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly meal planner'), findsOneWidget);
    expect(find.text('Chicken Biryani'), findsOneWidget);

    await tester.tap(find.text('View shopping list'));
    await tester.pumpAndSettle();
    expect(find.text('Shopping list'), findsOneWidget);
    expect(find.text('2 cups basmati rice'), findsOneWidget);
    expect(find.text('500 g chicken'), findsOneWidget);

    await tester.tap(find.text('2 cups basmati rice'));
    await tester.pumpAndSettle();
    expect(store.checkedMap().keys, contains('qty:cup:basmati rice'));

    await tester.tap(find.text('Reset Checklist'));
    await tester.pumpAndSettle();
    expect(find.text('Uncheck all purchased ingredients?'), findsOneWidget);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(store.checkedMap(), isEmpty);
    expect(find.text('1 checked shopping items cleared.'), findsOneWidget);

    await tester.tap(find.text('↶ Undo'));
    await tester.pumpAndSettle();
    expect(store.checkedMap().keys, contains('qty:cup:basmati rice'));
    await flushTimers(tester);
  });

  testWidgets(
    'guest recipe draft restores after leaving and can be discarded',
    (tester) async {
      final store = await pumpApp(tester);
      await openShareFromRecipes(tester);
      expect(find.text('Share a recipe'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Grandma Cake');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(store.readDraft('guest')!['fields']['title'], 'Grandma Cake');
      expect(find.text('✓ Draft saved'), findsOneWidget);

      await tester.tap(find.text('Save & Leave'));
      await tester.pumpAndSettle();
      expect(find.text('Save your draft and return to Home?'), findsOneWidget);
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(find.text('Popular recipes'), findsOneWidget);
      expect(find.byTooltip('Back'), findsNothing);

      await openShareFromRecipes(tester);
      expect(find.text('Unfinished recipe restored.'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        'Grandma Cake',
      );

      await tester.tap(find.text('Discard Draft'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Discard your unfinished recipe? This removes the saved draft.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(store.readDraft('guest'), isNull);
      expect(find.text('Draft discarded.'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        isEmpty,
      );
      await flushTimers(tester);
    },
  );

  testWidgets('sign up, log out and log back in through the forms', (
    tester,
  ) async {
    final store = await pumpApp(tester);
    await openTab(tester, 'Account');
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Please correct 4 fields:'), findsOneWidget);
    expect(find.textContaining('Enter your name.'), findsWidgets);

    await tester.enterText(find.byType(TextField).at(0), 'Atif');
    await tester.enterText(find.byType(TextField).at(1), 'chef@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'secret1');
    await tester.enterText(find.byType(TextField).at(3), 'secret2');
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
        'Passwords do not match. Re-enter the same password.',
      ),
      findsWidgets,
    );
    await tester.enterText(find.byType(TextField).at(3), 'secret1');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(store.userId, isNotNull);
    expect(find.text('Your profile'), findsOneWidget);
    expect(find.text('Account created successfully.'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);

    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(store.userId, isNull);
    expect(find.text('Popular recipes'), findsOneWidget);

    await openTab(tester, 'Account');
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'chef@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'wrongpass');
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Email or password is incorrect.'),
      findsWidgets,
    );
    await tester.enterText(find.byType(TextField).at(1), 'secret1');
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(store.userId, isNotNull);
    expect(find.text('Your profile'), findsOneWidget);
    expect(find.text('Logged in successfully.'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);
    await flushTimers(tester);
  });

  testWidgets(
    'share recipe validates, previews, publishes and deletes with undo',
    (tester) async {
      final store = AppStore(MemoryStore(), pbkdf2Iterations: 10);
      await store.signUp(
        name: 'Atif',
        email: 'owner@example.com',
        password: 'secret1',
      );
      await pumpApp(tester, store: store);
      await openShareFromRecipes(tester);

      await tester.tap(find.text('Preview recipe'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Please correct 5 fields:'), findsOneWidget);
      expect(find.textContaining('Enter your recipe title.'), findsWidgets);

      await tester.enterText(find.byType(TextField).at(0), 'Mango Lassi');
      await tester.enterText(find.byType(TextField).at(1), '5');
      await tester.enterText(find.byType(TextField).at(2), '2');
      await tester.enterText(
        find.byType(TextField).at(3),
        '1 cup yogurt\n1 mango',
      );
      await tester.enterText(find.byType(TextField).at(4), 'Blend and chill.');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Preview recipe'));
      await tester.pumpAndSettle();
      final previewDialog = find.byType(Dialog);
      expect(
        find.descendant(of: previewDialog, matching: find.text('Mango Lassi')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: previewDialog,
          matching: find.text('Blend and chill.'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Publish recipe'));
      await tester.pumpAndSettle();
      expect(store.recipes.length, 13);
      expect(
        find.text('Recipe published successfully on this device.'),
        findsOneWidget,
      );
      expect(store.readDraft(store.scopeId), isNull);
      expect(find.byTooltip('Back'), findsOneWidget);

      await openTab(tester, 'Account');
      expect(find.text('My Recipes'), findsOneWidget);
      expect(find.byTooltip('Back'), findsNothing);
      expect(find.text('Mango Lassi'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          'Delete “Mango Lassi”? It will also be removed from saved recipes and the meal plan.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(store.recipes.length, 12);
      expect(find.text('Mango Lassi'), findsNothing);
      expect(find.text('Mango Lassi deleted.'), findsOneWidget);
      await tester.tap(find.text('↶ Undo'));
      await tester.pumpAndSettle();
      expect(store.recipes.length, 13);
      expect(find.text('Mango Lassi'), findsOneWidget);
      await flushTimers(tester);
    },
  );

  testWidgets('bottom navigation switches all four tabs without a menu', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(390, 3000));
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Menu'), findsNothing);
    expect(find.byIcon(Icons.menu), findsNothing);
    expect(find.byIcon(Icons.more_vert), findsNothing);
    for (final label in ['Home', 'Recipes', 'Planner', 'Account']) {
      expect(navLabel(label), findsOneWidget);
    }
    NavigationBar bar() =>
        tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar().selectedIndex, 0);
    expect(find.text('Popular recipes'), findsOneWidget);

    await openTab(tester, 'Recipes');
    expect(bar().selectedIndex, 1);
    expect(find.text('Browse recipes'), findsOneWidget);
    expect(find.text('12 recipes found'), findsOneWidget);

    await openTab(tester, 'Planner');
    expect(bar().selectedIndex, 2);
    expect(find.text('Weekly meal planner'), findsOneWidget);
    expect(find.text('Monday'), findsOneWidget);

    await openTab(tester, 'Account');
    expect(bar().selectedIndex, 3);
    expect(find.text('Your profile'), findsOneWidget);
    expect(find.text('You are browsing as a guest.'), findsOneWidget);

    await openTab(tester, 'Home');
    expect(bar().selectedIndex, 0);
    expect(find.text('Popular recipes'), findsOneWidget);
    await flushTimers(tester);
  });

  testWidgets('tab roots show only the logo and nested screens keep back', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(390, 3000));
    NavigatorState navigator() =>
        tester.state<NavigatorState>(find.byType(Navigator).first);
    Finder appBarLogo() => find.descendant(
      of: find.byType(AppBar),
      matching: find.byType(SvgPicture),
    );

    expect(find.byTooltip('Back'), findsNothing);
    expect(appBarLogo(), findsOneWidget);
    for (final tab in [
      ('Recipes', 'Browse recipes'),
      ('Planner', 'Weekly meal planner'),
      ('Account', 'Your profile'),
      ('Home', 'Popular recipes'),
    ]) {
      await openTab(tester, tab.$1);
      expect(find.text(tab.$2), findsOneWidget);
      expect(find.byTooltip('Back'), findsNothing);
      expect(appBarLogo(), findsOneWidget);
      expect(navigator().canPop(), isFalse);
    }

    await openTab(tester, 'Recipes');
    await tester.tap(find.text('Saved recipes'));
    await tester.pumpAndSettle();
    expect(find.text('Keep your favourite meals close.'), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(appBarLogo(), findsOneWidget);
    expect(navigator().canPop(), isTrue);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Browse recipes'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);
    expect(navigator().canPop(), isFalse);

    await tester.tap(find.text('Share recipe'));
    await tester.pumpAndSettle();
    expect(find.text('Share a recipe'), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(appBarLogo(), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Browse recipes'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);

    await openTab(tester, 'Planner');
    await tester.tap(find.text('View shopping list'));
    await tester.pumpAndSettle();
    expect(find.text('Shopping list'), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(appBarLogo(), findsOneWidget);
    await openTab(tester, 'Planner');
    expect(find.text('Weekly meal planner'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);
    expect(navigator().canPop(), isFalse);

    await openTab(tester, 'Account');
    await tester.tap(find.text('Help & About').last);
    await tester.pumpAndSettle();
    expect(
      find.text('Everything you need to get cooking with CookMate.'),
      findsOneWidget,
    );
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(appBarLogo(), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Your profile'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);
    await flushTimers(tester);
  });

  testWidgets('saved, share, shopping and help open inside their tabs', (
    tester,
  ) async {
    await pumpApp(tester);
    await openTab(tester, 'Recipes');

    await tester.tap(find.text('Saved recipes'));
    await tester.pumpAndSettle();
    expect(find.text('Keep your favourite meals close.'), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      1,
    );
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Browse recipes'), findsOneWidget);

    await tester.tap(find.text('Share recipe'));
    await tester.pumpAndSettle();
    expect(find.text('Share a recipe'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byTooltip('Back'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Browse recipes'), findsOneWidget);

    await openTab(tester, 'Planner');
    await tester.tap(find.text('View shopping list'));
    await tester.pumpAndSettle();
    expect(find.text('Shopping list'), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );
    expect(find.byTooltip('Back'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly meal planner'), findsOneWidget);

    await openTab(tester, 'Account');
    await tester.tap(find.text('Help & About').last);
    await tester.pumpAndSettle();
    expect(
      find.text('Everything you need to get cooking with CookMate.'),
      findsOneWidget,
    );
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Your profile'), findsOneWidget);
    await flushTimers(tester);
  });

  testWidgets('bottom navigation fits narrow phone widths without overflow', (
    tester,
  ) async {
    for (final width in [320.0, 360.0, 390.0]) {
      await pumpApp(tester, size: Size(width, 5000));
      expect(find.byType(NavigationBar), findsOneWidget);
      for (final label in ['Home', 'Recipes', 'Planner', 'Account']) {
        final rect = tester.getRect(navLabel(label));
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(width));
      }
      for (final tab in ['Recipes', 'Planner', 'Account', 'Home']) {
        await openTab(tester, tab);
        expect(tester.takeException(), isNull);
      }
    }
    await flushTimers(tester);
  });

  testWidgets('undo notice pauses while hovered and resumes after exit', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Save').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    final notice = find.text('Chicken Biryani removed from saved recipes.');
    expect(notice, findsOneWidget);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(notice));
    await tester.pump();
    await tester.pump(const Duration(seconds: 30));
    expect(notice, findsOneWidget);

    await mouse.moveTo(const Offset(10, 10));
    await tester.pump();
    await tester.pump(const Duration(seconds: 16));
    await tester.pumpAndSettle();
    expect(notice, findsNothing);
    await flushTimers(tester);
  });

  testWidgets('undo notice pauses while focused and resumes after blur', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Save').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    final notice = find.text('Chicken Biryani removed from saved recipes.');
    expect(notice, findsOneWidget);

    final focusWidget = tester.widget<Focus>(
      find.byKey(const Key('undo-focus-1')),
    );
    expect(focusWidget.canRequestFocus, isFalse);
    final undoButton = tester.widget<ElevatedButton>(
      find.byKey(const Key('undo-1')),
    );
    undoButton.focusNode!.requestFocus();
    await tester.pump();
    expect(undoButton.focusNode!.hasFocus, isTrue);
    await tester.pump(const Duration(seconds: 30));
    expect(notice, findsOneWidget);

    undoButton.focusNode!.unfocus();
    await tester.pump();
    await tester.pump(const Duration(seconds: 16));
    await tester.pumpAndSettle();
    expect(notice, findsNothing);
    await flushTimers(tester);
  });
}
