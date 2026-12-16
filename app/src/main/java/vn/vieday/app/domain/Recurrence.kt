package vn.vieday.app.domain

import java.time.LocalDate
import java.time.temporal.ChronoUnit

enum class Frequency(val label: String) {
    ONCE("Một lần"), WEEKLY("Hàng tuần"), MONTHLY("Hàng tháng"),
    QUARTERLY("Mỗi 3 tháng"), YEARLY("Hàng năm"), CUSTOM_DAYS("Tùy chỉnh (ngày)")
}

object Recurrence {
    /** Always calculate from the original date, not the clamped previous date. */
    fun date(anchor: LocalDate, frequency: Frequency, index: Long, intervalDays: Int = 1): LocalDate? {
        require(index >= 0 && intervalDays > 0)
        return when (frequency) {
            Frequency.ONCE -> if (index == 0L) anchor else null
            Frequency.WEEKLY -> anchor.plusWeeks(index)
            Frequency.MONTHLY -> anchor.plusMonths(index)
            Frequency.QUARTERLY -> anchor.plusMonths(Math.multiplyExact(index, 3L))
            Frequency.YEARLY -> anchor.plusYears(index)
            Frequency.CUSTOM_DAYS -> anchor.plusDays(Math.multiplyExact(index, intervalDays.toLong()))
        }
    }
    fun daysUntil(today: LocalDate, due: LocalDate) = ChronoUnit.DAYS.between(today, due)
    fun status(today: LocalDate, due: LocalDate, paid: Boolean, offsets: List<Int>): String {
        val days = daysUntil(today, due)
        return when {
            paid -> "Đã thanh toán"
            days < 0 -> "Quá hạn"
            days == 0L -> "Hôm nay"
            days <= (offsets.maxOrNull() ?: 0) -> "Sắp đến hạn"
            else -> "Chưa đến hạn"
        }
    }
}
