import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'data/contacts.dart';

Future<void> _launchFromSheet(BuildContext context, Uri uri) async {
  try {
    final bool launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!context.mounted) {
      return;
    }
    if (!launched) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('지금은 연결할 수 없어요. 직접 번호를 눌러 줘.')),
      );
    }
  } catch (_) {
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('지금은 연결할 수 없어요. 직접 번호를 눌러 줘.')),
    );
  }
}

Future<void> showContactSheet(BuildContext context, Contact c) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (BuildContext sheetContext) {
      bool showKakaoGuide = false;

      return StatefulBuilder(
        builder: (BuildContext context, StateSetter setModalState) {
          final TextTheme textTheme = Theme.of(context).textTheme;
          final bool is112 = c.number == '112';

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '${c.number} ${c.title}',
                    style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${c.hours} · ${c.when}',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  if (is112) ...<Widget>[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => _launchFromSheet(
                          sheetContext,
                          Uri(scheme: 'tel', path: c.number),
                        ),
                        icon: const Icon(Icons.call),
                        label: const Text('전화하기'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                          backgroundColor: const Color(0xFFFF8A65),
                          foregroundColor: const Color(0xFF3E2723),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ] else ...<Widget>[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      minVerticalPadding: 10,
                      leading: const Icon(Icons.call),
                      title: const Text('전화하기'),
                      onTap: () => _launchFromSheet(
                        sheetContext,
                        Uri(scheme: 'tel', path: c.number),
                      ),
                    ),
                  ],
                  if (c.smsNumber != null)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      minVerticalPadding: 10,
                      leading: const Icon(Icons.sms),
                      title: const Text('문자 보내기'),
                      onTap: () => _launchFromSheet(
                        sheetContext,
                        Uri(scheme: 'sms', path: c.smsNumber),
                      ),
                    ),
                  if (c.kakaoGuide != null) ...<Widget>[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      minVerticalPadding: 10,
                      leading: const Icon(Icons.chat_bubble_outline),
                      title: const Text('카카오톡으로 상담'),
                      trailing: Icon(
                        showKakaoGuide ? Icons.expand_less : Icons.expand_more,
                      ),
                      onTap: () {
                        setModalState(() {
                          showKakaoGuide = !showKakaoGuide;
                        });
                      },
                    ),
                    AnimatedCrossFade(
                      firstChild: const SizedBox.shrink(),
                      secondChild: Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(left: 8, right: 8, bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          c.kakaoGuide!,
                          style: textTheme.bodyMedium,
                        ),
                      ),
                      crossFadeState: showKakaoGuide
                          ? CrossFadeState.showSecond
                          : CrossFadeState.showFirst,
                      duration: const Duration(milliseconds: 180),
                    ),
                  ],
                  if (c.note != null) ...<Widget>[
                    const SizedBox(height: 6),
                    Text(
                      c.note!,
                      style: textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
