part of 'store.dart';

extension FeedbackOps on AppStore {
  // ---------------------------------------------------------------------
  // Toast, flash and undo feedback.
  // ---------------------------------------------------------------------

  void toast(String message, {bool error = false}) {
    _toast = message;
    _toastError = error;
    _toastTimer?.cancel();
    _toastTimer = Timer(const Duration(milliseconds: 4200), () {
      _toast = null;
      notifyChange();
    });
    notifyChange();
  }

  void setFlash(String message) => _pendingFlash = message;

  String? consumeFlash() {
    final flash = _pendingFlash;
    _pendingFlash = null;
    return flash;
  }

  void offerUndo(String message, String? Function() restore) {
    final offer = UndoOffer(
      id: ++_undoSeq,
      message: message,
      ownerId: userId,
      restore: restore,
    );
    _undoOffers.add(offer);
    _resumeUndoTimer(offer);
    notifyChange();
  }

  UndoOffer? _findUndo(int id) {
    for (final offer in _undoOffers) {
      if (offer.id == id) return offer;
    }
    return null;
  }

  void _resumeUndoTimer(UndoOffer offer) {
    if (offer.done || offer.hovered || offer.focused || offer.timer != null) {
      return;
    }
    if (offer.remaining <= Duration.zero) {
      dismissUndo(offer.id);
      return;
    }
    offer.startedAt = DateTime.now();
    offer.timer = Timer(offer.remaining, () => dismissUndo(offer.id));
  }

  void _pauseUndoTimer(UndoOffer offer) {
    final timer = offer.timer;
    final startedAt = offer.startedAt;
    if (offer.done || timer == null || startedAt == null) return;
    timer.cancel();
    offer.timer = null;
    final elapsed = DateTime.now().difference(startedAt);
    final left = offer.remaining - elapsed;
    offer.remaining = left.isNegative ? Duration.zero : left;
  }

  void setUndoHovered(int id, bool hovering) {
    final offer = _findUndo(id);
    if (offer == null || offer.done) return;
    offer.hovered = hovering;
    if (hovering) {
      _pauseUndoTimer(offer);
    } else {
      _resumeUndoTimer(offer);
    }
  }

  void setUndoFocused(int id, bool focused) {
    final offer = _findUndo(id);
    if (offer == null || offer.done) return;
    offer.focused = focused;
    if (focused) {
      _pauseUndoTimer(offer);
    } else {
      _resumeUndoTimer(offer);
    }
  }

  void dismissUndo(int id) {
    final index = _undoOffers.indexWhere((o) => o.id == id);
    if (index < 0) return;
    final offer = _undoOffers.removeAt(index);
    offer.done = true;
    offer.timer?.cancel();
    offer.timer = null;
    notifyChange();
  }

  void applyUndo(int id) {
    final index = _undoOffers.indexWhere((o) => o.id == id);
    if (index < 0) return;
    final offer = _undoOffers[index];
    if (offer.done) return;
    dismissUndo(id);
    String message;
    if (userId != offer.ownerId) {
      message = 'Cannot restore after changing accounts.';
    } else {
      try {
        message = offer.restore() ?? 'Could not restore this item.';
      } catch (_) {
        message = 'Could not restore this item.';
      }
    }
    toast(message);
  }

  void clearUndo() {
    for (final offer in _undoOffers) {
      offer.done = true;
      offer.timer?.cancel();
      offer.timer = null;
    }
    _undoOffers.clear();
  }
}
