package vn.vieday.app.ui

import android.app.DatePickerDialog
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material.icons.outlined.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import java.text.NumberFormat
import java.time.LocalDate
import java.time.YearMonth
import java.time.format.DateTimeFormatter
import java.util.Locale
import java.util.UUID
import vn.vieday.app.data.*
import vn.vieday.app.domain.*

private val categories = listOf("Nhà ở","Giải trí","Internet","Điện nước","Học tập","Trả góp","Khác")
private val vi = Locale.forLanguageTag("vi-VN")
private val formatter = DateTimeFormatter.ofPattern("dd/MM/yyyy")
private fun money(value: Long) = NumberFormat.getIntegerInstance(vi).format(value) + " đ"
private fun date(day: Long) = LocalDate.ofEpochDay(day).format(formatter)
private fun categoryIcon(category: String): ImageVector = when(category) {
    "Nhà ở" -> Icons.Outlined.Home
    "Giải trí" -> Icons.Outlined.Tv
    "Internet" -> Icons.Outlined.Wifi
    "Điện nước" -> Icons.Outlined.Bolt
    "Học tập" -> Icons.Outlined.School
    "Trả góp" -> Icons.Outlined.CreditCard
    else -> Icons.Outlined.ReceiptLong
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun VieDayApp(vm: VieViewModel) = VieTheme {
    val bills by vm.bills.collectAsStateWithLifecycle()
    val cycles by vm.cycles.collectAsStateWithLifecycle()
    val today by vm.today.collectAsStateWithLifecycle()
    val busy by vm.busy.collectAsStateWithLifecycle()
    val error by vm.error.collectAsStateWithLifecycle()
    var tab by remember { mutableIntStateOf(0) }
    var edit by remember { mutableStateOf<Bill?>(null) }
    var detail by remember { mutableStateOf<CycleRow?>(null) }
    var showBill by remember { mutableStateOf<Bill?>(null) }
    var confirmArchive by remember { mutableStateOf<Bill?>(null) }
    var query by remember { mutableStateOf("") }
    var filter by remember { mutableStateOf("Tất cả") }
    val lifecycle = LocalLifecycleOwner.current.lifecycle
    DisposableEffect(lifecycle) {
        val observer = LifecycleEventObserver { _, event -> if (event == Lifecycle.Event.ON_RESUME) vm.refresh() }
        lifecycle.addObserver(observer)
        onDispose { lifecycle.removeObserver(observer) }
    }
    LaunchedEffect(Unit) {
        while (true) { kotlinx.coroutines.delay(60_000); vm.refresh() }
    }
    val month = YearMonth.from(today)
    val monthRows = cycles.filter { YearMonth.from(LocalDate.ofEpochDay(it.dueDay)) == month }
    val pending = cycles.filter { !it.paid && (!it.archived && !it.paused || it.dueDay <= today.toEpochDay()) }
    val tabs = listOf("Trang chủ", "Khoản trả", "Lịch sử")
    val icons = listOf(Icons.Outlined.Home, Icons.Outlined.ReceiptLong, Icons.Outlined.History)
    Scaffold(
        topBar = { TopAppBar(
            title = { Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(Icons.Outlined.EventAvailable, null, tint = MaterialTheme.colorScheme.primary)
                Spacer(Modifier.width(10.dp)); Text("VieDay", fontWeight = FontWeight.Bold)
            } },
            actions = { IconButton(onClick = vm::refresh, enabled = !busy) { Icon(Icons.Filled.Refresh, "Làm mới") } }
        ) },
        bottomBar = { NavigationBar { tabs.forEachIndexed { i, title ->
            NavigationBarItem(selected = tab == i, onClick = { tab = i }, icon = { Icon(icons[i], null) }, label = { Text(title) })
        } } },
        floatingActionButton = { ExtendedFloatingActionButton(
            onClick = { edit = Bill(UUID.randomUUID().toString(), "", 0, categories.last(), today.toEpochDay()) },
            icon = { Icon(Icons.Filled.Add, null) }, text = { Text("Thêm khoản") }
        ) }
    ) { pad ->
        LazyColumn(Modifier.fillMaxSize().padding(pad), contentPadding = PaddingValues(start=20.dp, end=20.dp, top=12.dp, bottom=104.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
            if (tab == 0) {
                item { Text("Tháng ${today.monthValue}, ${today.year}", style=MaterialTheme.typography.titleMedium) }
                item { MonthlySummary(monthRows) }
                item { Text("Sắp đến hạn", style=MaterialTheme.typography.titleLarge, fontWeight=FontWeight.SemiBold) }
                item {
                    Row(horizontalArrangement=Arrangement.spacedBy(8.dp)) {
                        listOf("Tất cả","7 ngày","Quá hạn").forEach { choice -> FilterChip(selected=filter==choice,onClick={filter=choice}, label={Text(choice)}) }
                    }
                }
                val visible = pending.filter { row ->
                    val d=Recurrence.daysUntil(today,LocalDate.ofEpochDay(row.dueDay))
                    when(filter) { "7 ngày" -> d in 0L..7L; "Quá hạn" -> d < 0; else -> true }
                }
                if (visible.isEmpty()) item { EmptyState("Không có khoản thanh toán", "Thêm khoản mới hoặc thay đổi bộ lọc.") }
                items(visible, key={it.id}) { row -> CycleCard(row,today) { detail=row } }
            } else if(tab == 1) {
                item { Text("Khoản thanh toán", style=MaterialTheme.typography.headlineSmall,fontWeight=FontWeight.Bold) }
                item { OutlinedTextField(query,{query=it},Modifier.fillMaxWidth(),label={Text("Tìm khoản thanh toán")},singleLine=true,leadingIcon={Icon(Icons.Outlined.Search,null)}) }
                val visible = bills.filter { it.name.contains(query,true) }
                if(visible.isEmpty()) item { EmptyState("Chưa có khoản nào","Tạo khoản thanh toán định kỳ đầu tiên.") }
                items(visible,key={it.id}) { bill ->
                    Card(onClick={showBill=bill},colors=CardDefaults.cardColors(containerColor=MaterialTheme.colorScheme.surfaceVariant)) {
                        Row(Modifier.padding(16.dp),verticalAlignment=Alignment.CenterVertically) {
                            CategoryBadge(bill.category)
                            Column(Modifier.weight(1f).padding(horizontal=12.dp)) {
                                Text(bill.name,fontWeight=FontWeight.SemiBold)
                                Text(if(bill.paused) "Tạm dừng" else Frequency.valueOf(bill.frequency).label,style=MaterialTheme.typography.bodySmall)
                            }
                            Text(money(bill.amount),fontWeight=FontWeight.Medium)
                        }
                    }
                }
            } else {
                item { Text("Lịch sử thanh toán",style=MaterialTheme.typography.headlineSmall,fontWeight=FontWeight.Bold) }
                val paid = cycles.filter { it.paid }.sortedByDescending { it.paidAt }
                if(paid.isEmpty()) item { EmptyState("Chưa có lịch sử","Các khoản đã xác nhận sẽ hiển thị tại đây.") }
                items(paid,key={it.id}) { row -> CycleCard(row,today) { detail=row } }
            }
        }
    }
    edit?.let { bill -> BillEditor(bill,busy,{edit=null}) { vm.save(it){edit=null;tab=0} } }
    detail?.let { old ->
        val row = cycles.firstOrNull { it.id==old.id } ?: old
        PaymentDialog(row,busy,onClose={detail=null},onPay={ amount -> vm.pay(row.id,amount){detail=null} },
            onUndo={vm.undo(row.id);detail=null},onEdit={
                bills.firstOrNull { it.id==row.billId }?.let { edit=it }; detail=null
            })
    }
    showBill?.let { initial ->
        val bill = bills.firstOrNull { it.id==initial.id } ?: initial
        AlertDialog(onDismissRequest={showBill=null},title={Text(bill.name)},text={
            Column(verticalArrangement=Arrangement.spacedBy(10.dp)) {
                Text(money(bill.amount),style=MaterialTheme.typography.headlineSmall)
                Text(if(bill.paused) "Đang tạm dừng" else Frequency.valueOf(bill.frequency).label)
                if(bill.note.isNotBlank()) Text(bill.note)
                OutlinedButton(onClick={vm.pause(bill);showBill=null},enabled=!busy,modifier=Modifier.fillMaxWidth()) { Text(if(bill.paused) "Tiếp tục" else "Tạm dừng") }
                TextButton(onClick={confirmArchive=bill;showBill=null},enabled=!busy,modifier=Modifier.fillMaxWidth()) { Text("Xóa khoản",color=MaterialTheme.colorScheme.error) }
            }
        },confirmButton={Button(onClick={edit=bill;showBill=null}){Text("Chỉnh sửa")}},dismissButton={TextButton(onClick={showBill=null}){Text("Đóng")}})
    }
    confirmArchive?.let { bill ->
        AlertDialog(onDismissRequest={confirmArchive=null},title={Text("Xóa ${bill.name}?")},text={Text("Dừng các kỳ tương lai. Kỳ đã đến hạn và lịch sử vẫn được giữ lại.")},
            confirmButton={Button(onClick={vm.archive(bill.id){confirmArchive=null}},enabled=!busy){Text("Xóa")}},
            dismissButton={TextButton(onClick={confirmArchive=null}){Text("Hủy")}})
    }
    error?.let { AlertDialog(onDismissRequest=vm::clearError,title={Text("VieDay")},text={Text(it)},confirmButton={TextButton(onClick=vm::clearError){Text("OK")}}) }
}

@Composable
private fun MonthlySummary(rows: List<CycleRow>) {
    val paid = rows.filter { it.paid }.sumOf { it.amount }
    val due = rows.filter { !it.paid }.sumOf { it.expectedAmount }
    val total=paid+due
    Card(colors=CardDefaults.cardColors(containerColor=MaterialTheme.colorScheme.primaryContainer),shape=RoundedCornerShape(24.dp)) {
        Column(Modifier.fillMaxWidth().padding(22.dp),verticalArrangement=Arrangement.spacedBy(12.dp)) {
            Text("Tổng thanh toán tháng này",style=MaterialTheme.typography.labelLarge)
            Text(money(total),style=MaterialTheme.typography.headlineLarge,fontWeight=FontWeight.Bold)
            LinearProgressIndicator(progress={if(total==0L) 0f else (paid.toDouble()/total).toFloat()},modifier=Modifier.fillMaxWidth().height(6.dp))
            Row(Modifier.fillMaxWidth()) {
                Column(Modifier.weight(1f)) { Text("Đã thanh toán",style=MaterialTheme.typography.labelMedium);Text(money(paid),fontWeight=FontWeight.SemiBold) }
                Column(Modifier.weight(1f)) { Text("Còn phải trả",style=MaterialTheme.typography.labelMedium);Text(money(due),fontWeight=FontWeight.SemiBold) }
            }
        }
    }
}
@Composable
private fun CategoryBadge(category: String) {
    Box(Modifier.size(48.dp).background(MaterialTheme.colorScheme.primaryContainer,RoundedCornerShape(14.dp)),contentAlignment=Alignment.Center) {
        Icon(categoryIcon(category),null,tint=MaterialTheme.colorScheme.primary)
    }
}
@Composable
private fun CycleCard(row: CycleRow,today: LocalDate,onClick: ()->Unit) {
    val due=LocalDate.ofEpochDay(row.dueDay)
    val days=Recurrence.daysUntil(today,due)
    val status=when { row.paid -> "Đã thanh toán";days<0 -> "Quá hạn ${-days} ngày";days==0L -> "Hôm nay";else -> "Còn $days ngày" }
    val tint=when {row.paid -> MaterialTheme.colorScheme.tertiary;days<=0 -> MaterialTheme.colorScheme.error;days<=(row.offsets.split(",").mapNotNull { it.toIntOrNull() }.maxOrNull() ?: 0) -> MaterialTheme.colorScheme.primary;else -> MaterialTheme.colorScheme.onSurfaceVariant}
    Card(onClick=onClick,colors=CardDefaults.cardColors(containerColor=MaterialTheme.colorScheme.surfaceVariant),shape=RoundedCornerShape(20.dp)) {
        Row(Modifier.fillMaxWidth().padding(14.dp),verticalAlignment=Alignment.CenterVertically) {
            CategoryBadge(row.category)
            Column(Modifier.weight(1f).padding(horizontal=12.dp)) {
                Text(row.billName,fontWeight=FontWeight.SemiBold)
                Text(date(row.dueDay),style=MaterialTheme.typography.bodySmall,color=MaterialTheme.colorScheme.onSurfaceVariant)
            }
            Column(horizontalAlignment=Alignment.End) {
                Text(money(row.amount),fontWeight=FontWeight.SemiBold)
                Text(status,color=tint,style=MaterialTheme.typography.labelMedium)
            }
        }
    }
}
@Composable
private fun EmptyState(title:String,subtitle:String) {
    Column(Modifier.fillMaxWidth().padding(vertical=40.dp),horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(10.dp)) {
        Icon(Icons.Outlined.EventAvailable,null,Modifier.size(44.dp),tint=MaterialTheme.colorScheme.primary)
        Text(title,fontWeight=FontWeight.SemiBold)
        Text(subtitle,style=MaterialTheme.typography.bodySmall,color=MaterialTheme.colorScheme.onSurfaceVariant)
    }
}
@Composable
private fun PaymentDialog(row:CycleRow,busy:Boolean,onClose:()->Unit,onPay:(Long)->Unit,onUndo:()->Unit,onEdit:()->Unit) {
    var amount by remember(row.id) { mutableStateOf(row.amount.toString()) }
    AlertDialog(onDismissRequest=onClose,title={Text(row.billName)},text={
        Column(verticalArrangement=Arrangement.spacedBy(12.dp)) {
            Text("Hạn: ${date(row.dueDay)}")
            Text(if(row.paid) "Đã thanh toán: ${money(row.amount)}" else "Dự kiến: ${money(row.expectedAmount)}")
            if(!row.paid) OutlinedTextField(amount,{amount=it.filter(Char::isDigit).take(12)},label={Text("Số tiền thực trả (đ)")},keyboardOptions=KeyboardOptions(keyboardType=KeyboardType.Number),singleLine=true)
            if(!row.archived) TextButton(onClick=onEdit){Text("Chỉnh sửa khoản")}
        }
    },confirmButton={
        Button(enabled=!busy&&(row.paid||amount.toLongOrNull()!=null),onClick={if(row.paid)onUndo() else amount.toLongOrNull()?.let(onPay)}) {Text(if(row.paid)"Hoàn tác thanh toán" else "Đã thanh toán")}
    },dismissButton={TextButton(onClick=onClose){Text("Đóng")}})
}
