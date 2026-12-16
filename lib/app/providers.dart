import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/database.dart';
import '../features/bills/repository.dart';

final databaseProvider = Provider<VieDatabase>((ref) {
  final database = VieDatabase.open();
  ref.onDispose(database.close);
  return database;
});
final repositoryProvider = Provider<BillRepository>((ref) => BillRepository(ref.watch(databaseProvider)));
final billsProvider = StreamProvider((ref) => ref.watch(repositoryProvider).watchBills());
final cyclesProvider = StreamProvider((ref) => ref.watch(repositoryProvider).watchCycles());
