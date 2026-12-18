import 'package:flutter/material.dart';

import 'data/age_repository.dart';
import 'models/age_band.dart';

class AgePickerPage extends StatefulWidget {
  const AgePickerPage({
    super.key,
    required this.repository,
    this.initial,
    this.firstRun = false,
  });

  final AgeRepository repository;
  final AgeBand? initial;
  final bool firstRun;

  @override
  State<AgePickerPage> createState() => _AgePickerPageState();
}

class _AgePickerPageState extends State<AgePickerPage> {
  AgeBand? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initial;
  }

  Future<void> _confirm() async {
    final AgeBand? selected = _selected;
    if (selected == null) {
      return;
    }

    await widget.repository.select(selected);

    if (!mounted) {
      return;
    }
    if (!widget.firstRun) {
      Navigator.of(context).pop();
    }
  }

  Widget _buildCard(AgeBand band) {
    final bool selected = _selected == band;
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      label: ageBandLabel(band),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            setState(() {
              _selected = band;
            });
          },
          child: Ink(
            decoration: BoxDecoration(
              color: selected ? scheme.primaryContainer : scheme.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: scheme.primary.withValues(alpha: selected ? 0.3 : 0.12),
                  blurRadius: selected ? 12 : 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      ageBandLabel(band),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (selected)
                    Icon(
                      Icons.check_circle,
                      color: scheme.primary,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool enabled = _selected != null;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.firstRun,
        title: const Text('몇 살이야?'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
        children: <Widget>[
          const Text('나이에 맞게 화면을 보여 줄게. 언제든 바꿀 수 있어.'),
          const SizedBox(height: 14),
          for (final AgeBand band in AgeBand.values) ...<Widget>[
            _buildCard(band),
            const SizedBox(height: 10),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: enabled ? _confirm : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              shape: const StadiumBorder(),
            ),
            child: const Text('이걸로 할래요'),
          ),
        ),
      ),
    );
  }
}
