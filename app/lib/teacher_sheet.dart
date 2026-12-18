import 'package:flutter/material.dart';

Future<void> showTeacherSheet(
  BuildContext context, {
  required ValueChanged<String> onSend,
}) {
  const List<({String key, String label})> options = <({String key, String label})>[
    (key: 'help', label: '도와주세요'),
    (key: 'meet', label: '선생님 만나고 싶어요'),
    (key: 'talk', label: '이야기할 게 있어요'),
    (key: 'tired', label: '오늘 힘들었어요'),
  ];

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (BuildContext sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                '선생님께 하고 싶은 말',
                style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              const Text(
                '아래에서 하나를 골라 보낼 수 있어. 선생님이 볼 거야.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              for (final ({String key, String label}) option in options) ...<Widget>[
                SizedBox(
                  width: double.infinity,
                  child: Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        onSend(option.key);
                        Navigator.of(sheetContext).pop();
                        if (!context.mounted) {
                          return;
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('선생님께 전했어요')),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                        child: Text(
                          option.label,
                          style: Theme.of(sheetContext).textTheme.titleMedium,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
