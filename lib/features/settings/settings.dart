import 'package:drift/drift.dart';
import '../../core/database/database.dart';
class SettingsRepository {
  SettingsRepository(this.db);
  final VieDatabase db;
  Stream<Map<String,String>> watch()=>db.select(db.settings).watch().map((rows)=>{for(final r in rows)r.key:r.value});
  Future<Map<String,String>> read()async=>{for(final r in await db.select(db.settings).get())r.key:r.value};
  Future<void> set(String key,String value)async{await db.into(db.settings).insertOnConflictUpdate(SettingsCompanion.insert(key:key,value:value));}
}
