package vn.vieday.app.data

import android.content.Context
import androidx.room.*
import kotlinx.coroutines.flow.Flow

@Dao
interface VieDao {
    @Query("SELECT * FROM bills WHERE archived = 0 ORDER BY name") fun observeBills(): Flow<List<Bill>>
    @Query("SELECT * FROM bills WHERE archived = 0 AND paused = 0") suspend fun activeBills(): List<Bill>
    @Query("SELECT * FROM bills WHERE id = :id") suspend fun bill(id: String): Bill?
    @Upsert suspend fun saveBill(bill: Bill)
    @Insert(onConflict = OnConflictStrategy.IGNORE) suspend fun insertCycle(cycle: BillCycle): Long
    @Query("SELECT * FROM bill_cycles WHERE id = :id") suspend fun cycle(id: String): BillCycle?
    @Query("SELECT * FROM payments WHERE cycleId = :id") suspend fun payment(id: String): Payment?
    @Insert(onConflict = OnConflictStrategy.IGNORE) suspend fun insertPayment(payment: Payment): Long
    @Query("DELETE FROM payments WHERE cycleId = :id") suspend fun undoPayment(id: String)
    @Query("DELETE FROM bill_cycles WHERE billId = :billId AND dueDay > :today AND id NOT IN (SELECT cycleId FROM payments)") suspend fun removeFutureUnpaid(billId: String, today: Long)
    @Query("SELECT MAX(dueDay) FROM bill_cycles WHERE billId = :billId") suspend fun lastDue(billId: String): Long?
    @Query("""
        SELECT c.id,c.billId,c.billName,c.category,c.dueDay,c.expectedAmount,
        p.amount AS paidAmount,p.paidAt,b.paused,b.archived,b.variableAmount,b.offsets
        FROM bill_cycles c JOIN bills b ON b.id=c.billId
        LEFT JOIN payments p ON p.cycleId=c.id
        ORDER BY c.dueDay,c.billName
    """) fun observeCycles(): Flow<List<CycleRow>>
}

@Database(entities = [Bill::class, BillCycle::class, Payment::class], version = 1, exportSchema = true)
abstract class VieDatabase : RoomDatabase() {
    abstract fun dao(): VieDao
    companion object {
        @Volatile private var instance: VieDatabase? = null
        fun get(context: Context): VieDatabase = instance ?: synchronized(this) {
            instance ?: Room.databaseBuilder(context.applicationContext, VieDatabase::class.java, "vieday.db").build().also { instance = it }
        }
    }
}
