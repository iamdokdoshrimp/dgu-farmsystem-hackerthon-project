import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'chatbot/chatbot_screen.dart';
import 'data/feed_repository.dart';
import 'models/categories.dart';
import 'models/feed_card.dart';
import 'resources_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final FeedRepository _feedRepository = createFeedRepository();
  final List<String> _cats = <String>[];

  StreamSubscription<List<FeedCard>>? _feedSubscription;
  List<FeedCard> _cards = <FeedCard>[];
  String? _feedErrorMessage;

  @override
  void initState() {
    super.initState();
    _feedSubscription = _feedRepository.watch().listen(
      (List<FeedCard> cards) {
        if (!mounted) {
          return;
        }
        setState(() {
          _cards = cards;
          _feedErrorMessage = null;
          _cats
            ..clear()
            ..addAll(_extractCats(cards));
        });
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Feed subscribe error: $error');
        debugPrint('$stackTrace');
        if (!mounted) {
          return;
        }
        setState(() {
          _feedErrorMessage = '소식을 불러오지 못했어요. 잠시 뒤 다시 확인해 주세요';
        });
      },
    );
  }

  @override
  void dispose() {
    _feedSubscription?.cancel();
    super.dispose();
  }

  List<String> _extractCats(List<FeedCard> cards) {
    final Set<String> catSet = <String>{};
    for (final FeedCard card in cards) {
      catSet.add(card.cat);
    }
    return catSet.toList();
  }

  Future<void> _launchCall(String number) async {
    try {
      final Uri uri = Uri(scheme: 'tel', path: number);
      final bool launched = await launchUrl(uri);
      if (!mounted) {
        return;
      }
      if (!launched) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('전화를 열 수 없어요')),
        );
      }
    } catch (error, stackTrace) {
      debugPrint('launch call error: $error');
      debugPrint('$stackTrace');
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('전화를 열 수 없어요')),
      );
    }
  }

  void _openQuickHelpSheet() {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (BuildContext sheetContext) {
        final TextTheme textTheme = Theme.of(sheetContext).textTheme;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                '지금 바로 이야기할 수 있는 곳이 있어요',
                style: textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    Navigator.of(sheetContext).pop();
                    await _launchCall('109');
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(60),
                  ),
                  child: const Text('마음 상담 전화 109'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonal(
                  onPressed: () async {
                    Navigator.of(sheetContext).pop();
                    await _launchCall('112');
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(60),
                  ),
                  child: const Text('긴급 전화 112'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final String month = '${dateTime.month}';
    final String day = '${dateTime.day}';
    final String hour = dateTime.hour.toString().padLeft(2, '0');
    final String minute = dateTime.minute.toString().padLeft(2, '0');
    return '$month월 $day일 $hour:$minute';
  }

  Color _levelStripColor(int level) {
    switch (level) {
      case 3:
        return const Color(0xFFE28A8A);
      case 2:
        return const Color(0xFFE8B07D);
      default:
        return const Color(0xFFE7CF85);
    }
  }

  Widget _buildFeedArea(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    if (_feedErrorMessage != null) {
      return Center(
        child: Text(
          _feedErrorMessage!,
          textAlign: TextAlign.center,
        ),
      );
    }

    if (_cards.isEmpty) {
      return const Center(
        child: Text(
          '아직 새로운 소식이 없어요',
          textAlign: TextAlign.center,
        ),
      );
    }

    return ListView.separated(
      itemCount: _cards.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (BuildContext context, int index) {
        final FeedCard card = _cards[index];
        return Material(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ResourcesPage(cat: card.cat),
                ),
              );
            },
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Container(
                    width: 8,
                    decoration: BoxDecoration(
                      color: _levelStripColor(card.level),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(14),
                        bottomLeft: Radius.circular(14),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            catLabel(card.cat),
                            style: textTheme.titleMedium,
                          ),
                          if (card.createdAt != null) ...<Widget>[
                            const SizedBox(height: 6),
                            Text(
                              _formatDateTime(card.createdAt!),
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('하루'),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          children: <Widget>[
            Expanded(child: _buildFeedArea(context)),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ChatbotScreen(
                        cats: _cats,
                        onCrisis: () {},
                      ),
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                child: const Text('이야기하기'),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _openQuickHelpSheet,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(60),
              backgroundColor: const Color(0xFFFF8A65),
              foregroundColor: const Color(0xFF3E2723),
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
            child: const Text('지금 힘들어요'),
          ),
        ),
      ),
    );
  }
}
