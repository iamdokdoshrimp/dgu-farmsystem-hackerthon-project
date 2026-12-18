import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models/categories.dart';

class ResourcesPage extends StatefulWidget {
  const ResourcesPage({super.key, required this.cat});

  final String cat;

  @override
  State<ResourcesPage> createState() => _ResourcesPageState();
}

class _ResourcesPageState extends State<ResourcesPage> {
  bool _isLoading = true;
  bool _hasLoadError = false;
  List<_ResourceItem> _items = <_ResourceItem>[];

  @override
  void initState() {
    super.initState();
    _loadResources();
  }

  Future<void> _loadResources() async {
    try {
      final String raw = await rootBundle.loadString('assets/resources.json');
      final dynamic decoded = jsonDecode(raw);

      if (decoded is! List<dynamic>) {
        throw const FormatException('resources.json is not an array');
      }

      final List<_ResourceItem> parsed = <_ResourceItem>[];

      for (final dynamic entry in decoded) {
        try {
          if (entry is! Map<String, dynamic>) {
            continue;
          }

          final _ResourceItem item = _ResourceItem(
            id: _asString(entry['id']),
            cat: _asString(entry['cat']),
            name: _asString(entry['name']),
            phone: _asString(entry['phone']),
            url: _asString(entry['url']),
            address: _asString(entry['address']),
            source: _asString(entry['source']),
          );

          if (item.cat == widget.cat) {
            parsed.add(item);
          }
        } catch (_) {
          continue;
        }
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _items = parsed;
        _isLoading = false;
        _hasLoadError = false;
      });
    } catch (error, stackTrace) {
      debugPrint('resources load error: $error');
      debugPrint('$stackTrace');

      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
        _hasLoadError = true;
        _items = <_ResourceItem>[];
      });
    }
  }

  static String _asString(dynamic value) {
    return value is String ? value : '';
  }

  String _sanitizePhone(String phone) {
    return phone.replaceAll(RegExp(r'[^0-9-]'), '');
  }

  Future<void> _openPhone(String phone) async {
    final String sanitized = _sanitizePhone(phone);
    if (sanitized.isEmpty) {
      return;
    }

    try {
      final Uri uri = Uri(scheme: 'tel', path: sanitized);
      final bool launched = await launchUrl(uri);
      if (!mounted) {
        return;
      }
      if (!launched) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('열 수 없어요')),
        );
      }
    } catch (error, stackTrace) {
      debugPrint('open phone error: $error');
      debugPrint('$stackTrace');
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('열 수 없어요')),
      );
    }
  }

  Future<void> _openSite(String url) async {
    try {
      final Uri uri = Uri.parse(url);
      final bool launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!mounted) {
        return;
      }
      if (!launched) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('열 수 없어요')),
        );
      }
    } catch (error, stackTrace) {
      debugPrint('open site error: $error');
      debugPrint('$stackTrace');
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('열 수 없어요')),
      );
    }
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_hasLoadError) {
      return const Center(
        child: Text(
          '정보를 불러오지 못했어요',
          textAlign: TextAlign.center,
        ),
      );
    }

    if (_items.isEmpty) {
      return const Center(
        child: Text(
          '곧 업데이트될 예정이에요',
          textAlign: TextAlign.center,
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      itemCount: _items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (BuildContext context, int index) {
        final _ResourceItem item = _items[index];
        final bool hasPhone = item.phone.trim().isNotEmpty;
        final bool hasUrl = item.url.trim().isNotEmpty;

        return Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.name.isEmpty ? '이름 정보 준비 중' : item.name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                if (item.address.trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(item.address),
                ],
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: FilledButton(
                        onPressed: hasPhone ? () => _openPhone(item.phone) : null,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                        ),
                        child: const Text('전화'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: hasUrl ? () => _openSite(item.url) : null,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                        ),
                        child: const Text('사이트'),
                      ),
                    ),
                  ],
                ),
              ],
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
        title: Text(catLabel(widget.cat)),
      ),
      body: _buildBody(),
    );
  }
}

class _ResourceItem {
  const _ResourceItem({
    required this.id,
    required this.cat,
    required this.name,
    required this.phone,
    required this.url,
    required this.address,
    required this.source,
  });

  final String id;
  final String cat;
  final String name;
  final String phone;
  final String url;
  final String address;
  final String source;
}
