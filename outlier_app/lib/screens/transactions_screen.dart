import 'dart:math';
import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});
  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _q = '';
  bool _onlyFlagged = false;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: AppState.instance,
        builder: (context, _) {
          final list = AppState.instance.results
              .where((r) =>
                  (!_onlyFlagged || r.isAnomaly) &&
                  (_q.isEmpty || r.tx.accountId.toLowerCase().contains(_q) || r.tx.id.toLowerCase().contains(_q)))
              .toList()
            ..sort((a, b) => b.tx.timestamp.compareTo(a.tx.timestamp));
          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => _q = v.toLowerCase()),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'Search account or transaction ID',
                  filled: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                ChoiceChip(label: const Text('All'), selected: !_onlyFlagged, onSelected: (_) => setState(() => _onlyFlagged = false)),
                const SizedBox(width: 8),
                ChoiceChip(label: const Text('Flagged'), selected: _onlyFlagged, onSelected: (_) => setState(() => _onlyFlagged = true)),
                const Spacer(),
                Text('${list.length} results', style: const TextStyle(fontSize: 12)),
              ]),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: list.isEmpty
                  ? const EmptyState(icon: Icons.receipt_long, title: 'Nothing to show',
                      subtitle: 'Load data on the Dashboard or change your filters.')
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: min(list.length, 300),
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) => FadeSlideIn(delayMs: min(i, 8) * 50, child: TxTile(list[i])),
                    ),
            ),
          ]);
        },
      );
}
