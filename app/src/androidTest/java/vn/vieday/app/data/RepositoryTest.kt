package vn.vieday.app.data

import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import org.junit.*
import org.junit.Assert.*
import org.junit.runner.RunWith
import java.time.LocalDate
import vn.vieday.app.domain.Frequency

@RunWith(AndroidJUnit4::class)
class RepositoryTest {
    private lateinit var db: VieDatabase
    private lateinit var repo: BillRepository
    private var today = LocalDate.parse("2026-12-16")
    @Before fun setup() {
        db = Room.inMemoryDatabaseBuilder(ApplicationProvider.getApplicationContext(),VieDatabase::class.java).build()
        repo = BillRepository(db){today}
    }
    @After fun close(){db.close()}
    private fun bill() = Bill("test","Netflix",260000,"Giải trí",LocalDate.parse("2026-12-18").toEpochDay(),Frequency.MONTHLY.name)
    @Test fun refreshIdempotentAndEarlyPayment() = runBlocking {
        repo.save(bill()); repeat(5){repo.refresh()}
        val first=repo.cycles.first()
        assertEquals(2,first.size)
        repo.pay(first.first().id,250000);repo.pay(first.first().id,250000)
        val after=repo.cycles.first()
        assertEquals(250000L,after.first().paidAmount)
        assertEquals(LocalDate.parse("2027-01-18").toEpochDay(),after[1].dueDay)
        repo.undo(first.first().id);assertFalse(repo.cycles.first().first().paid)
    }
    @Test fun oldOverdueSurvivesNewMonth() = runBlocking {
        repo.save(bill());today=LocalDate.parse("2027-02-01");repo.refresh()
        val rows=repo.cycles.first()
        assertTrue(rows.any{it.dueDay==LocalDate.parse("2026-12-18").toEpochDay()&&!it.paid})
        assertTrue(rows.any{it.dueDay==LocalDate.parse("2027-02-18").toEpochDay()})
    }
    @Test fun editPreservesPaidHistory() = runBlocking {
        repo.save(bill());val first=repo.cycles.first().first();repo.pay(first.id,260000)
        repo.save(bill().copy(amount=300000,name="Netflix mới"))
        val rows=repo.cycles.first()
        assertEquals("Netflix",rows.first().billName)
        assertEquals(260000L,rows.first().paidAmount)
        assertEquals(300000L,rows[1].expectedAmount)
    }
}
