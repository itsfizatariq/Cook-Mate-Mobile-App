part of 'share_page.dart';

extension _SharePageMethods on _SharePageState {
  void _queueDraft() {
    if (_editing || _disposed || _stopped) return;
    _changed = true;
    _status = 'Saving draft…';
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 450), () {
      _saveDraft();
    });
  }

  bool _saveDraft() {
    if (_editing || _stopped || !_changed) return true;
    _draftTimer?.cancel();
    final scope = _draftScope;
    final store = _store;
    if (scope == null || store == null) return true;
    final data = <String, dynamic>{
      'fields': {
        'title': _title.text,
        'category': _category,
        'time': _time.text,
        'servings': _servings.text,
        'difficulty': _difficulty,
        'ingredients': _ingredients.text,
        'steps': _steps.text,
      },
      'image': _draftImage,
      'updated': DateTime.now().millisecondsSinceEpoch,
      'photoWarning': _photoWarning.isNotEmpty
          ? _photoWarning
          : (_photoPending
                ? 'Photo processing was not finished. Choose the photo again if needed.'
                : ''),
    };
    try {
      store.writeDraft(scope, data);
      _status = _photoPending
          ? '✓ Draft text saved · processing photo…'
          : (_photoWarning.isNotEmpty ? '✓ Draft text saved' : '✓ Draft saved');
      _setStateIfMounted(() {});
      return _photoWarning.isEmpty && !_photoPending;
    } catch (_) {
      try {
        store.writeDraft(scope, {
          ...data,
          'image': '',
          'photoWarning':
              'Your recipe text is saved, but the photo could not be saved. Choose it again.',
        });
        _status = '✓ Draft text saved';
        _photoWarning =
            'Your recipe text is saved, but the photo could not be saved. Choose it again before publishing.';
        _setStateIfMounted(() {});
        return false;
      } catch (_) {
        _status = 'Draft not saved';
        _photoWarning =
            'Browser storage is full or unavailable. Your text is still here. Copy it or free storage before leaving.';
        _setStateIfMounted(() {});
        return false;
      }
    }
  }

  Future<void> _processPhoto(Uint8List bytes, int version) async {
    try {
      final data = await compute(resizePhotoDataUrl, bytes);
      if (version != _photoVersion || _stopped || _disposed) return;
      _draftImage = data;
      _photoPending = false;
      _photoWarning = '';
      _photoError = '';
      if (!_editing) _saveDraft();
    } catch (_) {
      if (version != _photoVersion || _stopped || _disposed) return;
      _photoPending = false;
      _photoError = 'Could not read this photo. Choose it again.';
      _extraErrors = {'photo': _photoError};
      if (!_editing) {
        _photoWarning =
            'Photo could not be processed. Your text is saved; choose the photo again.';
        _saveDraft();
      }
    } finally {
      if (version == _photoVersion) _photoPending = false;
    }
    _setStateIfMounted(() {});
  }

  Future<void> _pickPhoto() async {
    XFile? file;
    try {
      file = await ImagePicker().pickImage(source: ImageSource.gallery);
    } catch (_) {
      _photoWarning =
          'Photo could not be processed. Your text is saved; choose the photo again.';
      _setStateIfMounted(() {});
      return;
    }
    if (file == null || _disposed) return;
    final version = ++_photoVersion;
    final name = file.name.toLowerCase();
    final mime = file.mimeType?.toLowerCase();
    final allowedExt =
        name.endsWith('.jpg') ||
        name.endsWith('.jpeg') ||
        name.endsWith('.png') ||
        name.endsWith('.webp');
    final allowedMime =
        mime != null &&
        const ['image/jpeg', 'image/png', 'image/webp'].contains(mime);
    final size = await file.length().onError((_, _) => 0);
    if (_disposed || version != _photoVersion) return;
    if (!(mime == null ? allowedExt : allowedMime) ||
        size > 1048576 ||
        size == 0) {
      _photoPending = false;
      _pendingPhoto = null;
      _photoError = 'Choose a JPEG, PNG or WebP image no larger than 1 MB.';
      _extraErrors = {'photo': _photoError};
      if (_editing) {
        _setStateIfMounted(() {});
      } else {
        _photoWarning = _photoError;
        _changed = true;
        _saveDraft();
        _setStateIfMounted(() {});
      }
      return;
    }
    _photoError = '';
    _extraErrors = {};
    _photoWarning = '';
    _pickedName = file.name;
    _changed = true;
    _photoPending = true;
    _status = 'Saving photo…';
    if (!_editing) _saveDraft();
    _setStateIfMounted(() {});
    final future = file
        .readAsBytes()
        .onError((_, _) => Uint8List(0))
        .then((bytes) => _processPhoto(bytes, version));
    _pendingPhoto = future;
    await future;
    if (identical(_pendingPhoto, future)) _pendingPhoto = null;
  }

  void _removeDraftPhoto() {
    _photoVersion++;
    _photoPending = false;
    _pendingPhoto = null;
    _draftImage = '';
    _photoWarning = '';
    _photoError = '';
    _extraErrors = {};
    _pickedName = '';
    if (!_editing) {
      _queueDraft();
      _saveDraft();
    }
    _setStateIfMounted(() {});
  }

  void _changeCategory(String value) {
    if (_editing) {
      _setStateIfMounted(() => _category = value);
    } else {
      _queueDraft();
      _setStateIfMounted(() => _category = value);
    }
  }

  void _changeDifficulty(String value) {
    if (_editing) {
      _setStateIfMounted(() => _difficulty = value);
    } else {
      _queueDraft();
      _setStateIfMounted(() => _difficulty = value);
    }
  }

  List<String> _split(String value) => value
      .split('\n')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  int _toInt(String value) => num.parse(value.trim()).toInt();

  void _leaveToProfile() {
    Navigator.of(context).pushNamedAndRemoveUntil('/profile', (route) => false);
  }

  Future<void> _cancelEdit() async {
    final dirty =
        _initialValues != null &&
        !listEquals(_fieldsSnapshot(), _initialValues);
    if (dirty) {
      final ok = await showConfirmDialog(
        context,
        'Discard your unsaved recipe changes?',
      );
      if (!ok || !mounted) return;
    }
    _leaveToProfile();
  }

  Future<void> _saveAndLeave() async {
    final ok = await showConfirmDialog(
      context,
      'Save your draft and return to Home?',
    );
    if (!ok || !mounted) return;
    if (_pendingPhoto != null) await _pendingPhoto;
    if (!mounted) return;
    _changed = true;
    if (_saveDraft()) {
      _stopped = true;
      _draftTimer?.cancel();
      Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
    } else {
      _photoWarning =
          'Could not save the complete draft. Your text remains here; resolve the storage issue before leaving.';
      _setStateIfMounted(() {});
    }
  }

  Future<void> _discardDraft() async {
    final ok = await showConfirmDialog(
      context,
      'Discard your unfinished recipe? This removes the saved draft.',
    );
    if (!ok || !mounted) return;
    final store = _store;
    final scope = _draftScope;
    try {
      if (store != null && scope != null) store.deleteDraft(scope);
    } catch (_) {
      _photoWarning = 'Could not discard the stored draft. Please try again.';
      _stopped = false;
      _setStateIfMounted(() {});
      return;
    }
    _photoVersion++;
    _photoPending = false;
    _pendingPhoto = null;
    _draftImage = '';
    _photoWarning = '';
    _photoError = '';
    _pickedName = '';
    _restoringDraft = true;
    _title.clear();
    _time.clear();
    _servings.clear();
    _ingredients.clear();
    _steps.clear();
    _category = 'Breakfast';
    _difficulty = 'Easy';
    _restoringDraft = false;
    _continueVisible = false;
    _changed = false;
    _stopped = false;
    _attempted = false;
    _extraErrors = {};
    _status = 'Draft discarded.';
    _setStateIfMounted(() {});
    _titleFocus.requestFocus();
  }

  Future<void> _submit() async {
    await _pendingPhoto;
    if (!mounted) return;
    final store = _store!;
    _setStateIfMounted(() => _attempted = true);
    final errors = _computeErrors();
    if (errors.isNotEmpty) return;
    final owner = _ownerId;
    if (owner == null) {
      if (_pendingPhoto != null) await _pendingPhoto;
      if (!mounted) return;
      if (!_saveDraft()) return;
      final ok = await showConfirmDialog(
        context,
        'Log in to publish recipes. Your guest draft will stay saved separately. Continue to login?',
      );
      if (ok && mounted) Navigator.of(context).pushReplacementNamed('/login');
      return;
    }
    if (_editing) {
      if (_pendingPhoto != null) await _pendingPhoto;
      if (!mounted) return;
      final existing = _existing;
      if (existing == null) return;
      final recipe = Recipe(
        id: existing.id,
        owner: owner,
        title: _title.text.trim(),
        category: _category,
        time: _toInt(_time.text),
        level: _difficulty,
        servings: _toInt(_servings.text),
        ingredients: _split(_ingredients.text),
        steps: _split(_steps.text),
        image: _draftImage.isNotEmpty ? _draftImage : existing.image,
      );
      if (store.persistRecipe(recipe, editId: existing.id)) {
        store.setFlash('Recipe updated successfully.');
        if (mounted) _leaveToProfile();
      }
      return;
    }
    if (_pendingPhoto != null) await _pendingPhoto;
    if (!mounted) return;
    final recipe = Recipe(
      id: 'custom-${generateId()}',
      owner: owner,
      title: _title.text.trim(),
      category: _category,
      time: _toInt(_time.text),
      level: _difficulty,
      servings: _toInt(_servings.text),
      ingredients: _split(_ingredients.text),
      steps: _split(_steps.text),
      image: _draftImage,
    );
    final publish = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(
        alpha: context.cm.isDark ? 0.62 : 0.47,
      ),
      builder: (_) => RecipePreviewDialog(recipe: recipe),
    );
    if (publish != true || !mounted) return;
    if (store.persistRecipe(recipe)) {
      try {
        final scope = _draftScope;
        if (scope != null) store.deleteDraft(scope);
      } catch (_) {
        store.toast(
          'Recipe published, but the saved draft could not be cleared.',
          error: true,
        );
      }
      _stopped = true;
      _draftTimer?.cancel();
      store.setFlash('Recipe published successfully on this device.');
      Navigator.of(context).pushReplacementNamed(
        '/recipe?id=${Uri.encodeQueryComponent(recipe.id)}',
      );
    }
  }

  Widget _gate(
    BuildContext context,
    String desc,
    String message,
    String label,
    VoidCallback onPressed,
  ) {
    return SiteScaffold(
      pageKey: 'share',
      showBottomNav: false,
      child: CmMain(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeading(title: 'Edit recipe', desc: desc),
            EmptyPanel(
              message: message,
              buttonLabel: label,
              onPressed: onPressed,
            ),
          ],
        ),
      ),
    );
  }

  Widget _textFieldWrapper({
    required String label,
    required bool required,
    required TextEditingController controller,
    required String? error,
    bool numeric = false,
    bool multiline = false,
    int? maxLength,
    int minLines = 1,
    int maxLines = 1,
    String? hintText,
    String? fieldHint,
    FocusNode? focusNode,
  }) {
    final c = context.cm;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          cmFieldLabel(context, label, required: required),
          TextField(
            controller: controller,
            focusNode: focusNode,
            keyboardType: numeric
                ? TextInputType.number
                : (multiline ? TextInputType.multiline : TextInputType.text),
            textInputAction: multiline
                ? TextInputAction.newline
                : TextInputAction.next,
            minLines: multiline ? minLines : null,
            maxLines: multiline ? maxLines : 1,
            maxLength: maxLength,
            textAlignVertical: multiline
                ? TextAlignVertical.top
                : TextAlignVertical.center,
            style: cmText(c),
            decoration: cmInputDecoration(
              c,
              hintText: hintText,
              errorText: error,
            ).copyWith(counterText: ''),
          ),
          if (fieldHint != null) CmFieldHint(fieldHint),
        ],
      ),
    );
  }

  Widget _draftPhotoPreview() {
    Widget thumb;
    if (_draftImage.isNotEmpty) {
      try {
        final bytes = base64Decode(
          _draftImage.substring(_draftImage.indexOf(',') + 1),
        );
        thumb = Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true);
      } catch (_) {
        thumb = Image.asset(placeholderAsset, fit: BoxFit.cover);
      }
    } else {
      thumb = Image.asset(placeholderAsset, fit: BoxFit.cover);
    }
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Semantics(
            image: true,
            label: 'Saved recipe photo',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(width: 100, height: 80, child: thumb),
            ),
          ),
          CmButton(
            label: 'Remove photo',
            secondary: true,
            onPressed: _removeDraftPhoto,
          ),
        ],
      ),
    );
  }
}
