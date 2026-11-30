import 'package:flutter/material.dart';
import '../../services/credit_balances_service.dart';

/// Each card owns its request, error and retry independently of the AI wallet.
class CreditBalanceSummaryCard extends StatefulWidget {
  const CreditBalanceSummaryCard({
    super.key,
    required this.title,
    required this.icon,
    required this.load,
    this.refreshVersion = 0,
    this.actionLabel,
    this.onOpen,
    this.unavailableMessage = 'Balance unavailable. Please try again later.',
  });

  final String title;
  final IconData icon;
  final Future<CreditBalanceSummary> Function() load;
  final int refreshVersion;
  final String unavailableMessage;
  final String? actionLabel;
  final VoidCallback? onOpen;

  @override
  State<CreditBalanceSummaryCard> createState() =>
      _CreditBalanceSummaryCardState();
}

class _CreditBalanceSummaryCardState extends State<CreditBalanceSummaryCard> {
  late Future<CreditBalanceSummary> _request;

  @override
  void initState() {
    super.initState();
    _request = Future.sync(widget.load);
  }

  @override
  void didUpdateWidget(covariant CreditBalanceSummaryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshVersion != widget.refreshVersion) {
      _request = Future.sync(widget.load);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(widget.icon, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FutureBuilder<CreditBalanceSummary>(
              future: _request,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator();
                }
                if (snapshot.hasError || !snapshot.hasData) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.unavailableMessage),
                      TextButton.icon(
                        onPressed: () {
                          final request = Future.sync(widget.load);
                          setState(() {
                            _request = request;
                          });
                        },
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Try again'),
                      ),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      snapshot.data!.value,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(snapshot.data!.caption),
                  ],
                );
              },
            ),
            if (widget.onOpen != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: widget.onOpen,
                  icon: const Icon(Icons.arrow_outward, size: 16),
                  label: Text(widget.actionLabel ?? 'Open'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
