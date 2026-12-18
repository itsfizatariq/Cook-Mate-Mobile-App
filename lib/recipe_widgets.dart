import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'app_scope.dart';
import 'models.dart';
import 'seed_data.dart';
import 'store.dart';
import 'theme.dart';
import 'ui.dart';

final RegExp _dataImagePattern = RegExp(
  r'^data:image/(jpeg|png|webp);base64,[A-Za-z0-9+/=]+$',
);
final Map<String, Uint8List> _photoCache = <String, Uint8List>{};

Uint8List? _photoBytes(String source) {
  final cached = _photoCache[source];
  if (cached != null) return cached;
  try {
    final bytes = base64Decode(source.substring(source.indexOf(',') + 1));
    _photoCache[source] = bytes;
    return bytes;
  } catch (_) {
    return null;
  }
}

Widget _placeholderPhoto() => Image.asset(
  placeholderAsset,
  fit: BoxFit.cover,
  alignment: Alignment.center,
);

class RecipePhoto extends StatelessWidget {
  const RecipePhoto({
    super.key,
    required this.recipe,
    this.height,
    this.aspectRatio,
    this.borderRadius = const BorderRadius.all(Radius.circular(18)),
  });

  final Recipe recipe;
  final double? height;
  final double? aspectRatio;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    Recipe? seed;
    for (final item in seedRecipes) {
      if (item.id == recipe.id) {
        seed = item;
        break;
      }
    }
    final photo =
        seed?.image ??
        (_dataImagePattern.hasMatch(recipe.image) ? recipe.image : '');
    final alt =
        seed?.imageAlt ??
        (photo.isNotEmpty
            ? 'Photo of ${recipe.title}'
            : 'No photo available for ${recipe.title}');
    Widget image;
    if (photo.startsWith('images/')) {
      image = Image.asset(
        'assets/$photo',
        fit: BoxFit.cover,
        alignment: Alignment.center,
        errorBuilder: (_, _, _) => _placeholderPhoto(),
      );
    } else if (photo.isNotEmpty) {
      final bytes = _photoBytes(photo);
      image = bytes == null
          ? _placeholderPhoto()
          : Image.memory(
              bytes,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => _placeholderPhoto(),
            );
    } else {
      image = _placeholderPhoto();
    }
    Widget sized;
    if (height != null) {
      sized = SizedBox(
        height: height,
        width: double.infinity,
        child: ColoredBox(color: c.foodBg, child: image),
      );
    } else {
      sized = AspectRatio(
        aspectRatio: aspectRatio ?? 4 / 3,
        child: ColoredBox(color: c.foodBg, child: image),
      );
    }
    return Semantics(
      image: true,
      label: alt,
      child: ExcludeSemantics(
        child: ClipRRect(borderRadius: borderRadius, child: sized),
      ),
    );
  }
}

Future<void> requestToggleSaved(
  BuildContext context,
  AppStore store,
  String recipeId,
) async {
  if (store.saved().contains(recipeId)) {
    final ok = await showConfirmDialog(
      context,
      'Remove this recipe from your saved list?',
    );
    if (ok) store.removeSavedRecipe(recipeId);
  } else {
    store.addSavedRecipe(recipeId);
  }
}

class CmRecipeCard extends StatelessWidget {
  const CmRecipeCard({super.key, required this.recipe});
  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final store = AppScope.of(context);
    final w = MediaQuery.sizeOf(context).width;
    final saved = store.saved().contains(recipe.id);
    void open() =>
        cmGo(context, '/recipe?id=${Uri.encodeQueryComponent(recipe.id)}');
    return CmCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RecipePhoto(
            recipe: recipe,
            height: isPhone(w) ? 220 : 210,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CmTag(recipe.category),
                const SizedBox(height: 10),
                InkWell(
                  onTap: open,
                  borderRadius: BorderRadius.circular(4),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Align(
                      widthFactor: 1,
                      heightFactor: 1,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        recipe.title,
                        style: cmText(
                          c,
                          size: 20,
                          weight: FontWeight.w700,
                          height: 1.3,
                          color: c.brand,
                          underline: true,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '${recipe.time} min · ${recipe.level} · ${recipe.servings} servings',
                  style: cmText(c, color: c.muted),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 16,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    CmButton(
                      label: 'View recipe',
                      small: true,
                      onPressed: open,
                    ),
                    CmButton(
                      label: saved ? 'Saved' : 'Save',
                      small: true,
                      secondary: true,
                      icon: Icon(
                        saved ? Icons.favorite : Icons.favorite_border,
                      ),
                      semanticLabel: saved
                          ? 'Saved: ${recipe.title}'
                          : 'Save recipe: ${recipe.title}',
                      onPressed: () =>
                          requestToggleSaved(context, store, recipe.id),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CmGrid extends StatelessWidget {
  const CmGrid({super.key, required this.children, this.gap = 22});
  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final vw = MediaQuery.sizeOf(context).width;
    final cols = isPhone(vw) ? 1 : (vw <= 1000 ? 2 : 3);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = cols == 1
            ? constraints.maxWidth
            : (constraints.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}
