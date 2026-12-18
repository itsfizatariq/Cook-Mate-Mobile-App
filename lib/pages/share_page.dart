import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../app_scope.dart';
import '../crypto_utils.dart';
import '../form_ui.dart';
import '../models.dart';
import '../navigation.dart';
import '../photo_utils.dart';
import '../recipe_preview_dialog.dart';
import '../seed_data.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';
import '../validation.dart';

part 'share_methods.dart';

class SharePage extends StatefulWidget {
  const SharePage({super.key, this.editId});
  final String? editId;

  @override
  State<SharePage> createState() => _SharePageState();
}

class _SharePageState extends State<SharePage> {
  final TextEditingController _title = TextEditingController();
  final TextEditingController _time = TextEditingController();
  final TextEditingController _servings = TextEditingController();
  final TextEditingController _ingredients = TextEditingController();
  final TextEditingController _steps = TextEditingController();
  final FocusNode _titleFocus = FocusNode();

  String _category = 'Breakfast';
  String _difficulty = 'Easy';
  bool _setupDone = false;
  bool _editing = false;
  String? _ownerId;
  Recipe? _existing;
  String? _draftScope;
  AppStore? _store;
  List<String>? _initialValues;
  bool _restoringDraft = false;
  bool _attempted = false;
  Map<String, String> _extraErrors = {};
  String _draftImage = '';
  String _photoWarning = '';
  String _photoError = '';
  String _pickedName = '';
  bool _photoPending = false;
  Future<void>? _pendingPhoto;
  bool _continueVisible = false;
  bool _changed = false;
  bool _stopped = false;
  bool _disposed = false;
  String _status = '';
  Timer? _draftTimer;
  int _photoVersion = 0;

  @override
  void initState() {
    super.initState();
    for (final controller in [_title, _time, _servings, _ingredients, _steps]) {
      controller.addListener(_onFieldChanged);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_setupDone) return;
    _setupDone = true;
    final store = AppScope.read(context);
    _store = store;
    _editing = widget.editId != null;
    final user = store.user;
    _ownerId = user == null ? null : '${user['id']}';
    _draftScope = store.scopeId;
    _restoringDraft = true;
    if (_editing) {
      _existing = store.owned(widget.editId!);
      final existing = _existing;
      if (existing != null) {
        _title.text = existing.title;
        _category = recipeCategories.contains(existing.category)
            ? existing.category
            : 'Breakfast';
        _time.text = '${existing.time}';
        _servings.text = '${existing.servings}';
        _difficulty = recipeLevels.contains(existing.level)
            ? existing.level
            : 'Easy';
        _ingredients.text = existing.ingredients.join('\n');
        _steps.text = existing.steps.join('\n');
      }
    } else {
      final previous = store.readDraft(_draftScope!);
      if (previous != null) {
        final fields = asJsonMap(previous['fields']);
        _title.text = '${fields['title'] ?? ''}';
        final cat = '${fields['category'] ?? ''}';
        _category = recipeCategories.contains(cat) ? cat : 'Breakfast';
        _time.text = '${fields['time'] ?? ''}';
        _servings.text = '${fields['servings'] ?? ''}';
        final diff = '${fields['difficulty'] ?? ''}';
        _difficulty = recipeLevels.contains(diff) ? diff : 'Easy';
        _ingredients.text = '${fields['ingredients'] ?? ''}';
        _steps.text = '${fields['steps'] ?? ''}';
        _draftImage = '${previous['image'] ?? ''}';
        _photoWarning = '${previous['photoWarning'] ?? ''}';
        _status = _photoWarning.isNotEmpty
            ? '✓ Draft text saved'
            : '✓ Draft saved';
        _continueVisible = true;
      }
    }
    _restoringDraft = false;
    _initialValues = _fieldsSnapshot();
  }

  @override
  void dispose() {
    _disposed = true;
    _draftTimer?.cancel();
    if (!_editing &&
        !_stopped &&
        _changed &&
        _draftScope != null &&
        _store != null) {
      try {
        _saveDraft();
      } catch (_) {}
    }
    for (final controller in [_title, _time, _servings, _ingredients, _steps]) {
      controller.removeListener(_onFieldChanged);
      controller.dispose();
    }
    _titleFocus.dispose();
    super.dispose();
  }

  void _setStateIfMounted(VoidCallback fn) {
    if (mounted && !_disposed) setState(fn);
  }

  List<String> _fieldsSnapshot() => [
    _title.text,
    _category,
    _time.text,
    _servings.text,
    _difficulty,
    _ingredients.text,
    _steps.text,
  ];

  Map<String, String> _values() => {
    'title': _title.text,
    'category': _category,
    'time': _time.text,
    'servings': _servings.text,
    'difficulty': _difficulty,
    'ingredients': _ingredients.text,
    'steps': _steps.text,
    'photo': '',
  };

  Map<String, String> _computeErrors() {
    if (!_attempted && _extraErrors.isEmpty) return {};
    return validateFields(
      values: _values(),
      fields: recipeFormFields,
      extra: _extraErrors,
    );
  }

  void _onFieldChanged() {
    if (_restoringDraft || _disposed) return;
    if (_editing) {
      _setStateIfMounted(() {});
      return;
    }
    if (_draftScope == null) return;
    _queueDraft();
    _setStateIfMounted(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final w = MediaQuery.sizeOf(context).width;
    if (_editing && _ownerId == null) {
      return _gate(
        context,
        'Log in to manage your own recipes.',
        'Log in before editing a recipe.',
        'Login',
        () => Navigator.of(context).pushReplacementNamed('/login'),
      );
    }
    if (_editing && _existing == null) {
      return _gate(
        context,
        'This recipe is not available for editing.',
        'You can edit only recipes you uploaded.',
        'Back to Profile',
        () => cmSelectTab(context, '/profile'),
      );
    }
    final errors = _computeErrors();
    final editing = _editing;
    final guest = _ownerId == null;
    final showResume = !editing && _continueVisible;
    final showDraftStatus = !editing && _status.isNotEmpty;
    final showWarning = !editing && _photoWarning.isNotEmpty;
    final showDraftPhoto =
        !editing && (_draftImage.isNotEmpty || _photoWarning.isNotEmpty);
    final showPickedPhoto =
        editing && (_pickedName.isNotEmpty || _photoError.isNotEmpty);
    return SiteScaffold(
      pageKey: 'share',
      showBottomNav: false,
      child: CmMain(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeading(
              title: editing ? 'Edit recipe' : 'Share a recipe',
              desc: editing
                  ? 'Update the details of your shared recipe.'
                  : 'Add your own favourite recipe to the local CookMate collection.',
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: CmCard(
                  padding: EdgeInsets.all(isPhone(w) ? 17 : 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (guest)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 18),
                          child: Text(
                            'You can save a guest draft here. Log in to publish; guest drafts stay separate from account drafts.',
                            style: cmText(c, color: c.muted),
                          ),
                        ),
                      if (showResume)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: c.tagBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 10,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Unfinished recipe restored.',
                                style: cmText(
                                  c,
                                  weight: FontWeight.w700,
                                  color: c.green,
                                ),
                              ),
                              CmButton(
                                label: 'Continue Editing',
                                secondary: true,
                                onPressed: () {
                                  setState(() => _continueVisible = false);
                                  _titleFocus.requestFocus();
                                },
                              ),
                            ],
                          ),
                        ),
                      if (showDraftStatus)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(
                            _status,
                            style: cmText(
                              c,
                              weight: FontWeight.w600,
                              color: c.green,
                            ),
                          ),
                        ),
                      if (showWarning)
                        Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: c.errorBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _photoWarning,
                            style: cmText(c, color: c.danger),
                          ),
                        ),
                      const CmRequiredNote(),
                      CmValidationSummary(
                        errors: errors,
                        fields: recipeFormFields,
                      ),
                      _textFieldWrapper(
                        label: 'Recipe title',
                        required: true,
                        controller: _title,
                        error: errors['title'],
                        maxLength: 80,
                        focusNode: _titleFocus,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            cmFieldLabel(context, 'Category', required: true),
                            CmDropdown(
                              value: _category,
                              items: recipeCategories,
                              onChanged: (v) =>
                                  _changeCategory(v ?? 'Breakfast'),
                              errorText: errors['category'],
                            ),
                          ],
                        ),
                      ),
                      _textFieldWrapper(
                        label: 'Cooking time (minutes)',
                        required: true,
                        controller: _time,
                        error: errors['time'],
                        numeric: true,
                        fieldHint: 'Cooking time must be 1 to 600 minutes.',
                      ),
                      _textFieldWrapper(
                        label: 'Servings',
                        required: true,
                        controller: _servings,
                        error: errors['servings'],
                        numeric: true,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            cmFieldLabel(context, 'Difficulty', required: true),
                            CmDropdown(
                              value: _difficulty,
                              items: recipeLevels,
                              onChanged: (v) => _changeDifficulty(v ?? 'Easy'),
                              errorText: errors['difficulty'],
                            ),
                          ],
                        ),
                      ),
                      _textFieldWrapper(
                        label: 'Ingredients (one per line)',
                        required: true,
                        controller: _ingredients,
                        error: errors['ingredients'],
                        multiline: true,
                        maxLength: 3000,
                        minLines: 4,
                        maxLines: 8,
                        hintText: '2 tomatoes\n1 tbsp oil',
                        fieldHint:
                            'Write one ingredient per line with its quantity.',
                      ),
                      _textFieldWrapper(
                        label: 'Cooking instructions (one step per line)',
                        required: true,
                        controller: _steps,
                        error: errors['steps'],
                        multiline: true,
                        maxLength: 6000,
                        minLines: 4,
                        maxLines: 8,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            cmFieldLabel(context, 'Recipe photo (optional)'),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: CmButton(
                                label: editing
                                    ? 'Choose new photo'
                                    : 'Choose photo',
                                secondary: true,
                                icon: const Icon(Icons.photo_outlined),
                                onPressed: _pickPhoto,
                              ),
                            ),
                            const CmFieldHint(
                              'JPEG, PNG or WebP, up to 1 MB. Leave blank to keep the existing photo or placeholder.',
                            ),
                            if (editing && _pickedName.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Wrap(
                                  spacing: 12,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      'New photo: $_pickedName',
                                      style: cmText(
                                        c,
                                        size: 14,
                                        color: c.muted,
                                      ),
                                    ),
                                    CmLink(
                                      'Remove new photo',
                                      fontSize: 14,
                                      minHeight: 32,
                                      onTap: _removeDraftPhoto,
                                    ),
                                  ],
                                ),
                              ),
                            if (showPickedPhoto) CmFieldError(_photoError),
                            if (showDraftPhoto) _draftPhotoPreview(),
                          ],
                        ),
                      ),
                      Text(
                        'Recipes are saved on this browser, not published to other devices.',
                        style: cmText(c, color: c.muted),
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        children: [
                          CmButton(
                            label: editing ? 'Save Changes' : 'Preview recipe',
                            onPressed: _submit,
                          ),
                          if (editing)
                            CmButton(
                              label: 'Cancel',
                              secondary: true,
                              onPressed: _cancelEdit,
                            )
                          else ...[
                            CmButton(
                              label: 'Save & Leave',
                              secondary: true,
                              onPressed: _saveAndLeave,
                            ),
                            CmButton(
                              label: 'Discard Draft',
                              secondary: true,
                              onPressed: _discardDraft,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
