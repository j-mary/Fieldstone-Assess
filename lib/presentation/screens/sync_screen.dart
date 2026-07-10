import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../domain/models.dart';
import '../app_controller.dart';
import '../widgets/common.dart';

class SyncScreen extends StatelessWidget {
  const SyncScreen({required this.controller, super.key});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final pending = controller.queue
        .where((item) => item.status != 'synced')
        .length;
    final synced = controller.queue.length - pending;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(38, 32, 38, 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            title: 'Sync center',
            subtitle:
                'Submission delivery is durable, automatic, and safe to retry.',
            trailing: FilledButton.icon(
              onPressed: controller.isSyncing
                  ? null
                  : () async {
                      final report = await controller.syncNow();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${report.synced} synced • ${report.failed} need another retry',
                          ),
                        ),
                      );
                    },
              icon: controller.isSyncing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync_rounded),
              label: Text(controller.isSyncing ? 'Syncing…' : 'Sync now'),
            ),
          ),
          const SizedBox(height: 30),
          Row(
            children: [
              Expanded(
                child: _SyncStat(
                  label: 'Waiting',
                  value: '$pending',
                  color: const Color(0xFFF0A44A),
                  icon: Icons.schedule_rounded,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _SyncStat(
                  label: 'Delivered',
                  value: '$synced',
                  color: AppTheme.mint,
                  icon: Icons.cloud_done_outlined,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: _SyncStat(
                  label: 'Network rule',
                  value: 'Wi-Fi',
                  color: AppTheme.blue,
                  icon: Icons.wifi_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppTheme.blue.withValues(alpha: .09),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(
                      Icons.security_rounded,
                      color: AppTheme.blue,
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nothing is lost if the connection drops',
                          style: TextStyle(
                            color: AppTheme.ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Every submission has a unique delivery key. Failed jobs wait progressively longer, then safely retry without creating duplicates.',
                        ),
                      ],
                    ),
                  ),
                  const StatusPill(
                    label: 'WorkManager active',
                    color: AppTheme.blue,
                    icon: Icons.settings_suggest_outlined,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),
          Text('Delivery queue', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Card(
            child: controller.queue.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(34),
                    child: Center(
                      child: Text(
                        'The queue is empty. New exam submissions will appear here.',
                      ),
                    ),
                  )
                : Column(
                    children: controller.queue
                        .map((item) => _QueueRow(item: item))
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SyncStat extends StatelessWidget {
  const _SyncStat({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(22),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .11),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: AppTheme.ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                label,
                style: const TextStyle(color: Color(0xFF778197), fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _QueueRow extends StatelessWidget {
  const _QueueRow({required this.item});
  final SyncQueueItem item;

  @override
  Widget build(BuildContext context) {
    final delivered = item.status == 'synced';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 17),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFEDF0F4))),
      ),
      child: Row(
        children: [
          Icon(
            delivered ? Icons.check_circle_rounded : Icons.outbox_rounded,
            color: delivered ? AppTheme.mint : const Color(0xFFF0A44A),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Attempt ${_shortId(item.attemptId)}',
                  style: const TextStyle(
                    color: AppTheme.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  item.lastError ??
                      (delivered
                          ? 'Accepted by mock backend'
                          : 'Stored locally • waiting for eligible network'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF7D8799),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (item.retryCount > 0)
            Text(
              '${item.retryCount} retries',
              style: const TextStyle(fontSize: 12),
            ),
          const SizedBox(width: 18),
          StatusPill(
            label: delivered
                ? 'Synced'
                : item.status == 'retry'
                ? 'Retry scheduled'
                : 'Pending',
            color: delivered ? AppTheme.mint : const Color(0xFFF0A44A),
          ),
        ],
      ),
    );
  }

  String _shortId(String value) =>
      value.length > 16 ? value.substring(value.length - 16) : value;
}
