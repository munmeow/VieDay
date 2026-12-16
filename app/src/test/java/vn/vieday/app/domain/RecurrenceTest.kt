package vn.vieday.app.domain

import org.junit.Assert.*
import org.junit.Test
import java.time.LocalDate

class RecurrenceTest {
    private fun d(s:String)=LocalDate.parse(s)
    @Test fun monthlyClampsWithoutDrift() {
        val a=d("2026-01-31")
        assertEquals(d("2026-02-28"),Recurrence.date(a,Frequency.MONTHLY,1))
        assertEquals(d("2026-03-31"),Recurrence.date(a,Frequency.MONTHLY,2))
    }
    @Test fun leapYearReturnsToOriginalDay() {
        val a=d("2024-02-29")
        assertEquals(d("2025-02-28"),Recurrence.date(a,Frequency.YEARLY,1))
        assertEquals(d("2028-02-29"),Recurrence.date(a,Frequency.YEARLY,4))
    }
    @Test fun quarterCrossesYear() = assertEquals(d("2027-01-31"),Recurrence.date(d("2026-10-31"),Frequency.QUARTERLY,1))
    @Test fun weekly() = assertEquals(d("2026-12-23"),Recurrence.date(d("2026-12-16"),Frequency.WEEKLY,1))
    @Test fun custom() = assertEquals(d("2027-01-05"),Recurrence.date(d("2026-12-16"),Frequency.CUSTOM_DAYS,2,10))
    @Test fun once() { assertEquals(d("2026-12-16"),Recurrence.date(d("2026-12-16"),Frequency.ONCE,0));assertNull(Recurrence.date(d("2026-12-16"),Frequency.ONCE,1)) }
    @Test fun paymentDoesNotShiftAnchor() = assertEquals(d("2027-01-18"),Recurrence.date(d("2026-12-18"),Frequency.MONTHLY,1))
    @Test fun statuses() {
        val now=d("2026-12-16")
        assertEquals("Quá hạn",Recurrence.status(now,d("2026-12-15"),false,listOf(3,1,0)))
        assertEquals("Hôm nay",Recurrence.status(now,now,false,listOf(3,1,0)))
        assertEquals("Sắp đến hạn",Recurrence.status(now,d("2026-12-18"),false,listOf(3,1,0)))
        assertEquals("Chưa đến hạn",Recurrence.status(now,d("2026-12-25"),false,listOf(3,1,0)))
        assertEquals("Đã thanh toán",Recurrence.status(now,now,true,listOf(3,1,0)))
    }
}
