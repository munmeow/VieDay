package vn.vieday.app.data

import androidx.room.Entity
import androidx.room.ForeignKey
import androidx.room.Index
import androidx.room.PrimaryKey
import vn.vieday.app.domain.Frequency

@Entity(tableName = "bills")
data class Bill(
    @PrimaryKey val id: String,
    val name: String,
    val amount: Long,
    val category: String,
    val anchorDay: Long,
    val frequency: String = Frequency.MONTHLY.name,
    val intervalDays: Int = 1,
    val endDay: Long? = null,
    val note: String = "",
    val method: String = "",
    val automaticDebit: Boolean = false,
    val variableAmount: Boolean = false,
    val offsets: String = "3,1,0",
    val reminderTime: String = "09:00",
    val paused: Boolean = false,
    val archived: Boolean = false,
    val nextIndex: Long = 0
) {
    fun reminderDays() = offsets.split(",").mapNotNull { it.toIntOrNull() }.filter { it >= 0 }
}

@Entity(tableName = "bill_cycles",
    foreignKeys = [ForeignKey(entity = Bill::class, parentColumns = ["id"], childColumns = ["billId"], onDelete = ForeignKey.RESTRICT)],
    indices = [Index(value = ["billId"]), Index(value = ["billId", "dueDay"], unique = true)])
data class BillCycle(
    @PrimaryKey val id: String,
    val billId: String,
    val billName: String,
    val category: String,
    val dueDay: Long,
    val expectedAmount: Long
)

@Entity(tableName = "payments",
    foreignKeys = [ForeignKey(entity = BillCycle::class, parentColumns = ["id"], childColumns = ["cycleId"], onDelete = ForeignKey.RESTRICT)],
    indices = [Index(value = ["cycleId"], unique = true)])
data class Payment(
    @PrimaryKey val id: String,
    val cycleId: String,
    val amount: Long,
    val paidAt: Long
)

data class CycleRow(
    val id: String,
    val billId: String,
    val billName: String,
    val category: String,
    val dueDay: Long,
    val expectedAmount: Long,
    val paidAmount: Long?,
    val paidAt: Long?,
    val paused: Boolean,
    val archived: Boolean,
    val variableAmount: Boolean,
    val offsets: String
) {
    val paid get() = paidAmount != null
    val amount get() = paidAmount ?: expectedAmount
}
