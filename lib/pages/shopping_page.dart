import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models.dart';
import '../navigation.dart';
import '../shopping.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';

class ShoppingPage extends StatelessWidget {
  const ShoppingPage({super.key});

  void _toggle(AppStore store, String key, bool value) {
    final next = store.checkedMap();
    if (value) {
      next[key] = true;
    } else {
      next.remove(key);
    }
    store.setChecked(next);
  }

  Future<void> _reset(BuildContext context, AppStore store) async {
    final ok = await showConfirmDialog(
      context,
      'Uncheck all purchased ingredients?',
    );
    if (ok) store.resetShopping();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final store = AppScope.of(context);
    final state = store.shoppingState;
    final entries = state.items.entries.toList();
    final total = entries.length;
    final purchased = entries.where((e) => state.checked[e.key] == true).length;
    final remaining = total - purchased;
    final percent = total == 0 ? 0 : (purchased / total * 100).round();
    final countText =
        '$purchased of $total items purchased; $remaining remaining. $percent% complete.${total > 0 && remaining == 0 ? ' Shopping complete!' : ''}';
    return SiteScaffold(
      pageKey: 'shopping',
      child: CmMain(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeading(
              title: 'Shopping list',
              desc:
                  'Ingredients from your weekly meal plan, grouped by comparable ingredient quantities.',
            ),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                CmButton(
                  label: 'Edit meal plan',
                  secondary: true,
                  onPressed: () => cmGo(context, '/planner'),
                ),
                CmButton(
                  label: 'Reset Checklist',
                  secondary: true,
                  onPressed: purchased == 0
                      ? null
                      : () => _reset(context, store),
                ),
              ],
            ),
            const SizedBox(height: 22),
            if (entries.isEmpty)
              EmptyPanel(
                message: 'Plan a meal to create your shopping list',
                buttonLabel: 'Open Meal Planner',
                onPressed: () => cmGo(context, '/planner'),
              )
            else
              CmCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ProgressCard(
                      total: total,
                      purchased: purchased,
                      remaining: remaining,
                      percent: percent,
                      countText: countText,
                    ),
                    if (total > 0 && remaining == 0)
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 12),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: c.noticeBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          children: [
                            Text(
                              '✓ Shopping Complete!',
                              style: cmText(
                                c,
                                size: 22,
                                weight: FontWeight.w700,
                                color: c.noticeText,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "You've purchased all the ingredients. You're ready to cook!",
                              textAlign: TextAlign.center,
                              style: cmText(c, color: c.noticeText),
                            ),
                          ],
                        ),
                      ),
                    if (state.review)
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 12),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: c.reviewBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border(
                            left: BorderSide(color: c.brand, width: 3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ⓘ Shopping list updated',
                              style: cmText(
                                c,
                                weight: FontWeight.w700,
                                color: c.brand,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Your meal plan has changed. Please review the ingredient quantities.',
                              style: cmText(c),
                            ),
                          ],
                        ),
                      ),
                    for (var i = 0; i < entries.length; i++)
                      _ShoppingRow(
                        item: entries[i].value,
                        checked: state.checked[entries[i].key] == true,
                        mark: state.marks[entries[i].key],
                        last: i == entries.length - 1,
                        onToggle: () => _toggle(
                          store,
                          entries[i].key,
                          !(state.checked[entries[i].key] == true),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.total,
    required this.purchased,
    required this.remaining,
    required this.percent,
    required this.countText,
  });

  final int total;
  final int purchased;
  final int remaining;
  final int percent;
  final String countText;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final w = MediaQuery.sizeOf(context).width;
    final compact = w <= 480;
    final labelSize = w <= 480 ? 13.0 : 14.0;
    return Container(
      padding: EdgeInsets.all(compact ? 12 : 18),
      decoration: BoxDecoration(
        color: c.progressBg,
        border: Border.all(color: c.progressBorder),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Shopping progress',
                  style: cmText(
                    c,
                    size: compact ? 18 : 20,
                    weight: FontWeight.w700,
                    color: c.green,
                    height: 1.2,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '$percent%',
                style: cmText(
                  c,
                  size: 24,
                  weight: FontWeight.w700,
                  color: c.green,
                  height: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Semantics(
            label: 'Shopping progress',
            value: '$percent%',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: percent / 100,
                minHeight: 14,
                backgroundColor: c.progressBorder,
                color: c.green,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Stat(
                  value: total,
                  label: 'Total',
                  labelSize: labelSize,
                ),
              ),
              Expanded(
                child: _Stat(
                  value: purchased,
                  label: 'Purchased',
                  labelSize: labelSize,
                ),
              ),
              Expanded(
                child: _Stat(
                  value: remaining,
                  label: 'Remaining',
                  labelSize: labelSize,
                ),
              ),
            ],
          ),
          Semantics(
            container: true,
            liveRegion: true,
            label: countText,
            child: const SizedBox(width: 1, height: 1),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.value,
    required this.label,
    required this.labelSize,
  });
  final int value;
  final String label;
  final double labelSize;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    return Column(
      children: [
        Text(
          '$value',
          style: cmText(
            c,
            size: 24,
            weight: FontWeight.w700,
            color: c.green,
            height: 1.3,
          ),
        ),
        Text(
          label,
          style: cmText(c, size: labelSize, color: c.green),
        ),
      ],
    );
  }
}

class _ShoppingRow extends StatelessWidget {
  const _ShoppingRow({
    required this.item,
    required this.checked,
    required this.mark,
    required this.last,
    required this.onToggle,
  });

  final ShoppingItem item;
  final bool checked;
  final Mark? mark;
  final bool last;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final w = MediaQuery.sizeOf(context).width;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(8),
        hoverColor: c.background,
        child: Container(
          constraints: BoxConstraints(minHeight: w <= 760 ? 56 : 52),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            border: last ? null : Border(bottom: BorderSide(color: c.line)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Semantics(
                checked: checked,
                child: ExcludeSemantics(
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: checked ? c.checkbox : c.surface,
                      border: Border.all(
                        color: checked ? c.checkbox : c.inputBorder,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: checked
                        ? Icon(Icons.check, size: 18, color: c.onCheckbox)
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          item.text,
                          style: cmText(
                            c,
                            weight: FontWeight.w600,
                            color: checked ? c.muted : c.text,
                            underline: checked,
                          ),
                        ),
                        if (mark != null)
                          Padding(
                            padding: const EdgeInsets.only(left: 10),
                            child: Text(
                              '${mark!.type == 'New' ? '+' : '↻'} ${mark!.type}',
                              style: cmText(
                                c,
                                size: 15,
                                weight: FontWeight.w600,
                                color: c.brand,
                                height: 1.5,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (mark?.previous != null)
                      Text(
                        'Previously: ${mark!.previous}',
                        style: cmText(c, size: 15, color: c.muted, height: 1.5),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
