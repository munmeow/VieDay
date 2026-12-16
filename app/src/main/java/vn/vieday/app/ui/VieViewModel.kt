package vn.vieday.app.ui

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.flow.*
import kotlinx.coroutines.launch
import java.time.LocalDate
import vn.vieday.app.data.*

class VieViewModel(app: Application) : AndroidViewModel(app) {
    private val repo = BillRepository(VieDatabase.get(app))
    val bills = repo.bills.stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptyList())
    val cycles = repo.cycles.stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptyList())
    private val _today = MutableStateFlow(LocalDate.now())
    val today = _today.asStateFlow()
    private val _error = MutableStateFlow<String?>(null)
    val error = _error.asStateFlow()
    private val _busy = MutableStateFlow(false)
    val busy = _busy.asStateFlow()

    init { refresh() }
    fun clearError() { _error.value = null }
    private fun work(action: suspend () -> Unit) {
        if (_busy.value) return
        _busy.value = true
        viewModelScope.launch {
            try { action() }
            catch (e: kotlinx.coroutines.CancellationException) { throw e }
            catch (e: Exception) { _error.value = "Không thể lưu thay đổi. Vui lòng thử lại." }
            finally { _busy.value = false }
        }
    }
    fun refresh() { _today.value = LocalDate.now(); work { repo.refresh() } }
    fun save(bill: Bill, success: () -> Unit) = work { repo.save(bill); success() }
    fun pay(id: String, amount: Long, success: () -> Unit) = work { repo.pay(id, amount); success() }
    fun undo(id: String) = work { repo.undo(id) }
    fun pause(bill: Bill) = work { repo.pause(bill.id, !bill.paused) }
    fun archive(id: String, success: () -> Unit) = work { repo.archive(id); success() }
}
