import 'package:flutter/material.dart';
import '../models/price_update.dart';
import '../services/firebase_service.dart';
import '../services/food_service.dart';
import '../services/price_update_service.dart';
import '../theme/app_theme.dart';
import '../theme/community_theme.dart';

class PriceUpdatesScreen extends StatefulWidget {
  const PriceUpdatesScreen({
    super.key,
    this.adminQueue = false,
    this.repository,
    this.isDemo = false,
  });

  final bool adminQueue;
  final PriceReviewRepository? repository;
  final bool isDemo;

  @override
  State<PriceUpdatesScreen> createState() => _PriceUpdatesScreenState();
}

class _PriceUpdatesScreenState extends State<PriceUpdatesScreen> {
  late final _repository = widget.repository ?? PriceUpdateService.instance;
  late final _allowed = widget.adminQueue
      ? _repository.isAdmin()
      : Future.value(true);
  late final _updates = widget.adminQueue
      ? _repository.watchPending()
      : _repository.watchMine();

  @override
  Widget build(BuildContext context) => Theme(
    data: CommunityTheme.apply(Theme.of(context)),
    child: Scaffold(
      appBar: AppBar(
        title: Text(
          widget.adminQueue ? 'Price verification' : 'My price updates',
        ),
      ),
      body: FutureBuilder<bool>(
        future: _allowed,
        builder: (context, permission) {
          if (permission.hasError) {
            return const Center(
              child: Text('Could not check administrator access.'),
            );
          }
          if (!permission.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (permission.data != true) {
            return const Center(child: Text('Administrator access required.'));
          }
          return StreamBuilder<List<PriceUpdate>>(
            stream: _updates,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    SubmissionException.messageFor(
                      snapshot.error!,
                      fallback: 'Could not load price updates.',
                    ),
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final updates = snapshot.data!;
              if (updates.isEmpty) {
                return Center(
                  child: Text(
                    widget.adminQueue
                        ? 'No pending submissions.'
                        : 'You haven’t submitted a price update yet.',
                  ),
                );
              }
              return ListenableBuilder(
                listenable: FoodService.instance,
                builder: (context, _) => ListView.separated(
                  padding: const EdgeInsets.all(AppTheme.screenPadding),
                  itemCount: updates.length + (widget.isDemo ? 1 : 0),
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    if (widget.isDemo && index == 0) {
                      return const Text('Demo preview · Simulated submissions');
                    }
                    final update = updates[index - (widget.isDemo ? 1 : 0)];
                    return _PriceSubmissionCard(
                      update: update,
                      adminQueue: widget.adminQueue,
                      currentPrice: _repository.acceptedPrice(update.foodId),
                      onDecision: (approve) => showModalBottomSheet<void>(
                        context: context,
                        useSafeArea: true,
                        isScrollControlled: true,
                        showDragHandle: true,
                        builder: (_) => _DecisionSheet(
                          update: update,
                          approve: approve,
                          repository: _repository,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    ),
  );
}

class _PriceSubmissionCard extends StatelessWidget {
  const _PriceSubmissionCard({
    required this.update,
    required this.adminQueue,
    required this.currentPrice,
    required this.onDecision,
  });
  final PriceUpdate update;
  final bool adminQueue;
  final int? currentPrice;
  final ValueChanged<bool> onDecision;

  @override
  Widget build(BuildContext context) {
    final food = FoodService.instance.findFoodById(update.foodId);
    final eatery = update.carinderiaId == null
        ? null
        : FoodService.instance.findCarinderiaById(update.carinderiaId!);
    final date = update.createdAt?.toLocal();
    final material = MaterialLocalizations.of(context);
    final stale =
        adminQueue && currentPrice != null && currentPrice != update.basePrice;
    final status = switch (update.status) {
      'approved' => 'Approved',
      'rejected' => 'Rejected',
      _ => 'Pending',
    };
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    update.foodName ?? food?.name ?? 'Meal ${update.foodId}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  status,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: update.status == 'approved'
                        ? AppTheme.greenText
                        : CommunityTheme.action,
                  ),
                ),
              ],
            ),
            Text(
              update.carinderiaName ??
                  eatery?.name ??
                  food?.carinderiaName ??
                  'Eatery unavailable',
            ),
            if (date != null)
              Text(
                '${material.formatShortDate(date)} · ${material.formatTimeOfDay(TimeOfDay.fromDateTime(date))}',
              ),
            const SizedBox(height: 8),
            Text(
              'Original ₱${update.basePrice} · Proposed ₱${update.proposedPrice}',
            ),
            if (adminQueue) ...[
              Text(
                currentPrice == null
                    ? 'Current accepted price unavailable'
                    : 'Current accepted price ₱$currentPrice',
              ),
              if (stale)
                const Text(
                  'The accepted price has changed. Reassess or reject this submission.',
                  style: TextStyle(color: CommunityTheme.action),
                ),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    onPressed: stale || currentPrice == null
                        ? null
                        : () => onDecision(true),
                    child: const Text('Approve'),
                  ),
                  OutlinedButton(
                    onPressed: () => onDecision(false),
                    child: const Text('Reject'),
                  ),
                ],
              ),
            ],
            if (update.verificationMethod case final method?)
              Text('Verification method: $method'),
            if (update.rejectionReason case final reason?)
              Text('Rejection reason: $reason'),
            if (update.reviewNotes case final notes?)
              Text('Review notes: $notes'),
          ],
        ),
      ),
    );
  }
}

class _DecisionSheet extends StatefulWidget {
  const _DecisionSheet({
    required this.update,
    required this.approve,
    required this.repository,
  });
  final PriceUpdate update;
  final bool approve;
  final PriceReviewRepository repository;

  @override
  State<_DecisionSheet> createState() => _DecisionSheetState();
}

class _DecisionSheetState extends State<_DecisionSheet> {
  final _explanation = TextEditingController();
  final _notes = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _explanation.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repository.decide(
        widget.update.id,
        approve: widget.approve,
        explanation: _explanation.text,
        notes: _notes.text,
      );
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = SubmissionException.messageFor(
          error,
          fallback: 'Could not save the decision.',
        );
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.approve ? 'Approve price update' : 'Reject price update',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _explanation,
            enabled: !_saving,
            maxLength: 500,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: widget.approve
                  ? 'How was the price verified?'
                  : 'Rejection reason',
            ),
          ),
          TextField(
            controller: _notes,
            enabled: !_saving,
            maxLength: 500,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Review notes (optional)',
            ),
          ),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: Text(
              _saving
                  ? 'Saving…'
                  : widget.approve
                  ? 'Approve and publish'
                  : 'Reject submission',
            ),
          ),
        ],
      ),
    ),
  );
}
