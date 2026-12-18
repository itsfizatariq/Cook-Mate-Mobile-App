import 'package:flutter/material.dart';

import 'store.dart';
import 'theme.dart';

class FeedbackLayer extends StatelessWidget {
  const FeedbackLayer({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return Positioned(
      right: isTiny(w) ? 12 : 16,
      bottom: 16 + MediaQuery.viewPaddingOf(context).bottom,
      left: isTiny(w) ? 12 : null,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: w - (isTiny(w) ? 24 : 32) > 520
              ? 520
              : w - (isTiny(w) ? 24 : 32),
        ),
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final offers = store.undoOffers;
            final toast = store.toastMessage;
            if (offers.isEmpty && toast == null) return const SizedBox.shrink();
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final offer in offers)
                  _UndoNotice(store: store, offer: offer),
                if (toast != null)
                  _Toast(
                    message: toast,
                    error: store.toastError,
                    maxWidth: w - 32,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _UndoNotice extends StatefulWidget {
  const _UndoNotice({required this.store, required this.offer});
  final AppStore store;
  final UndoOffer offer;

  @override
  State<_UndoNotice> createState() => _UndoNoticeState();
}

class _UndoNoticeState extends State<_UndoNotice> {
  late final FocusNode _focusNode = FocusNode(debugLabel: 'Undo notice');
  late final FocusNode _undoButtonFocus = FocusNode(debugLabel: 'Undo button');

  @override
  void dispose() {
    _undoButtonFocus.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final store = widget.store;
    final offer = widget.offer;
    final buttonStyle = ButtonStyle(
      backgroundColor: WidgetStateProperty.all(c.actionOnGreen),
      foregroundColor: WidgetStateProperty.all(c.onActionOnGreen),
      overlayColor: WidgetStateProperty.all(
        c.onActionOnGreen.withValues(alpha: 0.08),
      ),
      side: WidgetStateProperty.all(
        BorderSide(color: c.actionOnGreen, width: 2),
      ),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      minimumSize: WidgetStateProperty.all(const Size(44, 44)),
      padding: WidgetStateProperty.all(
        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      elevation: WidgetStateProperty.all(0),
      tapTargetSize: MaterialTapTargetSize.padded,
    );
    return Focus(
      key: Key('undo-focus-${offer.id}'),
      focusNode: _focusNode,
      canRequestFocus: false,
      onFocusChange: (hasFocus) => store.setUndoFocused(offer.id, hasFocus),
      child: MouseRegion(
        onEnter: (_) => store.setUndoHovered(offer.id, true),
        onExit: (_) => store.setUndoHovered(offer.id, false),
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: c.greenSolid,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: c.isDark ? 0.42 : 0.19),
                blurRadius: 18,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  container: true,
                  liveRegion: true,
                  child: Text(
                    offer.message,
                    style: cmText(c, color: c.onGreenSolid, height: 1.5),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                key: Key('undo-${offer.id}'),
                focusNode: _undoButtonFocus,
                style: buttonStyle.copyWith(
                  padding: WidgetStateProperty.all(
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                ),
                onPressed: () => store.applyUndo(offer.id),
                child: Text(
                  '↶ Undo',
                  style: cmText(
                    c,
                    size: 15,
                    weight: FontWeight.w700,
                    color: c.onActionOnGreen,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                button: true,
                label: 'Dismiss undo message',
                child: ExcludeSemantics(
                  child: ElevatedButton(
                    style: buttonStyle.copyWith(
                      minimumSize: WidgetStateProperty.all(const Size(44, 44)),
                      padding: WidgetStateProperty.all(
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      ),
                    ),
                    onPressed: () => store.dismissUndo(offer.id),
                    child: Text(
                      '×',
                      style: cmText(
                        c,
                        size: 20,
                        weight: FontWeight.w700,
                        color: c.onActionOnGreen,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Toast extends StatelessWidget {
  const _Toast({
    required this.message,
    required this.error,
    required this.maxWidth,
  });
  final String message;
  final bool error;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    return Semantics(
      container: true,
      liveRegion: true,
      label: message,
      child: ExcludeSemantics(
        child: Container(
          key: const Key('cm-toast'),
          constraints: BoxConstraints(
            maxWidth: maxWidth > 520 ? 520 : maxWidth,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: error ? c.errorBg : c.noticeBg,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: c.isDark ? 0.3 : 0.13),
                blurRadius: 24,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Text(
            message,
            style: cmText(c, color: error ? c.errorText : c.noticeText),
          ),
        ),
      ),
    );
  }
}
