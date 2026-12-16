package vn.vieday.app.data

import androidx.room.withTransaction
import java.time.LocalDate
import java.time.YearMonth
import java.util.UUID
import vn.vieday.app.domain.Frequency
import vn.vieday.app.domain.Recurrence

class BillRepository(private val db: VieDatabase, private val today: () -> LocalDate = { LocalDate.now() }) {
    private val dao = db.dao()
    val bills = dao.observeBills()
    val cycles = dao.observeCycles()

    private fun horizon() = YearMonth.from(today()).atEndOfMonth().toEpochDay()
    private suspend fun generate(bill: Bill, through: Long = horizon(), minimumExclusive: Long? = null) {
        if (bill.paused || bill.archived) return
        var index = bill.nextIndex
        val anchor = LocalDate.ofEpochDay(bill.anchorDay)
        val freq = Frequency.valueOf(bill.frequency)
        if (minimumExclusive == null && index > 0 &&
            (Recurrence.date(anchor, freq, index - 1, bill.intervalDays)?.toEpochDay() ?: Long.MIN_VALUE) > through) return
        // Generate all obligations through month-end, plus one next future cycle.
        while (true) {
            val date = Recurrence.date(anchor, freq, index, bill.intervalDays) ?: break
            val day = date.toEpochDay()
            if (bill.endDay != null && day > bill.endDay) break
            if (minimumExclusive == null || day > minimumExclusive) {
                dao.insertCycle(BillCycle("${bill.id}:$day", bill.id, bill.name, bill.category, day, bill.amount))
            }
            index++
            if (day > through && (minimumExclusive == null || day > minimumExclusive)) break
        }
        if (index != bill.nextIndex) dao.saveBill(bill.copy(nextIndex = index))
    }

    suspend fun refresh() = db.withTransaction { dao.activeBills().forEach { generate(it) } }

    suspend fun save(draft: Bill) = db.withTransaction {
        require(draft.name.isNotBlank() && draft.amount >= 0 && draft.intervalDays > 0)
        require(draft.endDay == null || draft.endDay >= draft.anchorDay)
        val old = dao.bill(draft.id)
        if (old == null) {
            dao.saveBill(draft.copy(nextIndex = 0))
            generate(draft.copy(nextIndex = 0))
        } else {
            // Preserve due/overdue and paid rows; revise only future unpaid obligations.
            dao.removeFutureUnpaid(draft.id, today().toEpochDay())
            val last = dao.lastDue(draft.id)
            val revised = draft.copy(nextIndex = 0, paused = old.paused, archived = old.archived)
            dao.saveBill(revised)
            generate(revised, minimumExclusive = last)
        }
    }

    suspend fun pay(cycleId: String, amount: Long) = db.withTransaction {
        require(amount >= 0)
        val cycle = dao.cycle(cycleId) ?: return@withTransaction
        dao.insertPayment(Payment(UUID.randomUUID().toString(), cycleId, amount, System.currentTimeMillis()))
        dao.bill(cycle.billId)?.let { generate(it, maxOf(horizon(), cycle.dueDay)) }
        Unit
    }
    suspend fun undo(cycleId: String) = db.withTransaction { dao.undoPayment(cycleId) }
    suspend fun pause(id: String, paused: Boolean) = db.withTransaction {
        val bill = dao.bill(id) ?: return@withTransaction
        if (paused == bill.paused) return@withTransaction
        if (paused) {
            dao.removeFutureUnpaid(id, today().toEpochDay())
            dao.saveBill(bill.copy(paused = true))
        } else {
            // Skip paused periods; keep current/overdue obligations and paid history.
            val resumed = bill.copy(paused = false, nextIndex = 0)
            dao.saveBill(resumed)
            generate(resumed, minimumExclusive = maxOf(today().toEpochDay() - 1, dao.lastDue(id) ?: Long.MIN_VALUE))
        }
    }
    suspend fun archive(id: String) = db.withTransaction {
        val bill = dao.bill(id) ?: return@withTransaction
        dao.removeFutureUnpaid(id, today().toEpochDay())
        dao.saveBill(bill.copy(archived = true, paused = true))
    }
}
