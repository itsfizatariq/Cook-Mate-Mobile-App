import 'package:flutter/material.dart';

import '../navigation.dart';
import '../seed_data.dart';
import '../theme.dart';
import '../ui.dart';

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    return SiteScaffold(
      pageKey: 'help',
      showBottomNav: false,
      child: CmMain(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeading(
              title: 'Help & About',
              desc: 'Everything you need to get cooking with CookMate.',
            ),
            CmCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'About CookMate',
                    style: cmText(
                      c,
                      size: 28,
                      weight: FontWeight.w700,
                      color: c.brand,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(aboutCopy, style: cmText(c)),
                  const SizedBox(height: 18),
                  Text(
                    'Frequently asked questions',
                    style: cmText(
                      c,
                      size: 28,
                      weight: FontWeight.w700,
                      color: c.brand,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final faq in helpFaqs)
                    _FaqItem(question: faq[0], answer: faq[1]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FaqItem extends StatefulWidget {
  const _FaqItem({required this.question, required this.answer});
  final String question;
  final String answer;

  @override
  State<_FaqItem> createState() => _FaqItemState();
}

class _FaqItemState extends State<_FaqItem> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final w = MediaQuery.sizeOf(context).width;
    final color = _open ? c.brand : c.green;
    return Container(
      decoration: BoxDecoration(
        color: _open ? c.background : Colors.transparent,
        border: Border(
          left: BorderSide(
            color: _open ? c.brand : Colors.transparent,
            width: 2,
          ),
          bottom: BorderSide(color: c.line),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: _open,
            child: InkWell(
              onTap: () => setState(() => _open = !_open),
              hoverColor: c.background,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: w <= 760 ? 56 : 48),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: w <= 760 ? 16 : 12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _open ? Icons.arrow_drop_down : Icons.arrow_right,
                        color: color,
                        size: 18,
                      ),
                      Expanded(
                        child: Text(
                          widget.question,
                          style: cmText(
                            c,
                            weight: FontWeight.w700,
                            color: color,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
              child: Text(widget.answer, style: cmText(c)),
            ),
        ],
      ),
    );
  }
}
