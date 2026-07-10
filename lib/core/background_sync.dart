import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../data/sync_service.dart';

const syncTaskName = 'assessment-submission-sync';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    final report = await SyncService().syncPending();
    return report.failed == 0;
  });
}

Future<void> configureBackgroundSync() async {
  if (kIsWeb || !Platform.isAndroid) return;
  await Workmanager().initialize(callbackDispatcher);
  await Workmanager().registerPeriodicTask(
    'periodic-assessment-sync',
    syncTaskName,
    frequency: const Duration(minutes: 15),
    constraints: Constraints(networkType: NetworkType.unmetered),
    backoffPolicy: BackoffPolicy.exponential,
    backoffPolicyDelay: const Duration(seconds: 10),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
  );
}

Future<void> scheduleSubmissionSync() async {
  if (kIsWeb || !Platform.isAndroid) return;
  await Workmanager().registerOneOffTask(
    'immediate-assessment-sync',
    syncTaskName,
    constraints: Constraints(networkType: NetworkType.unmetered),
    backoffPolicy: BackoffPolicy.exponential,
    backoffPolicyDelay: const Duration(seconds: 10),
    existingWorkPolicy: ExistingWorkPolicy.replace,
  );
}
