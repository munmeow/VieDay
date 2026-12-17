import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/database.dart';
import '../features/bills/repository.dart';
import '../features/settings/settings.dart';

final databaseProvider = Provider<VieDatabase>((ref) {
  final database = VieDatabase.open();
  ref.onDispose(database.close);
  return database;
});
final repositoryProvider = Provider<BillRepository>((ref) => BillRepository(ref.watch(databaseProvider)));
final billsProvider = StreamProvider((ref) => ref.watch(repositoryProvider).watchBills());
final cyclesProvider = StreamProvider((ref) => ref.watch(repositoryProvider).watchCycles());

final remindersProvider = StreamProvider((ref) => ref.watch(repositoryProvider).watchReminders());
final categoriesProvider = StreamProvider((ref) => ref.watch(databaseProvider).select(ref.watch(databaseProvider).categories).watch());
final settingsRepositoryProvider=Provider((ref)=>SettingsRepository(ref.watch(databaseProvider)));
final settingsProvider=StreamProvider((ref)=>ref.watch(settingsRepositoryProvider).watch());

// A single bill stays observable even when it is archived and hidden from
// the active bill list.
final billDetailProvider=StreamProvider.autoDispose.family<Bill?,int>((ref,id)=>ref.watch(repositoryProvider).watchBill(id));
