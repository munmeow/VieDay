package vn.vieday.app.ui

import android.app.DatePickerDialog
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ArrowBack
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import java.time.LocalDate
import java.time.LocalTime
import java.time.format.DateTimeFormatter
import vn.vieday.app.data.Bill
import vn.vieday.app.domain.Frequency

private val choices = listOf("Nhà ở","Giải trí","Internet","Điện nước","Học tập","Trả góp","Khác")

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun BillEditor(bill: Bill, busy:Boolean, close:()->Unit, save:(Bill)->Unit) {
    var name by remember(bill.id) { mutableStateOf(bill.name) }
    var amount by remember(bill.id) { mutableStateOf(if(bill.name.isBlank()) "" else bill.amount.toString()) }
    var frequency by remember(bill.id) { mutableStateOf(Frequency.valueOf(bill.frequency)) }
    var days by remember(bill.id) { mutableStateOf(bill.intervalDays.toString()) }
    var category by remember(bill.id) { mutableStateOf(bill.category) }
    var anchor by remember(bill.id) { mutableStateOf(LocalDate.ofEpochDay(bill.anchorDay)) }
    var end by remember(bill.id) { mutableStateOf(bill.endDay?.let { LocalDate.ofEpochDay(it) }) }
    var note by remember(bill.id) { mutableStateOf(bill.note) }
    var method by remember(bill.id) { mutableStateOf(bill.method) }
    var auto by remember(bill.id) { mutableStateOf(bill.automaticDebit) }
    var variable by remember(bill.id) { mutableStateOf(bill.variableAmount) }
    var offsets by remember(bill.id) { mutableStateOf(bill.reminderDays().toSet()) }
    var customOffset by remember { mutableStateOf("") }
    var reminderTime by remember(bill.id) { mutableStateOf(bill.reminderTime) }
    val context = LocalContext.current
    val fmt = DateTimeFormatter.ofPattern("dd/MM/yyyy")
    val valid = name.isNotBlank() && amount.toLongOrNull()!=null &&
        (frequency!=Frequency.CUSTOM_DAYS || (days.toIntOrNull() ?: 0) in 1..3650) &&
        (end == null || !end!!.isBefore(anchor)) &&
        anchor.year in 1900..2200 && (end == null || end!!.year in 1900..2200)
    Dialog(onDismissRequest={if(!busy)close()},properties=DialogProperties(usePlatformDefaultWidth=false,dismissOnClickOutside=false)) {
        Scaffold(topBar={TopAppBar(title={Text(if(bill.name.isBlank()) "Thêm khoản thanh toán" else "Chỉnh sửa khoản")},navigationIcon={IconButton(onClick=close,enabled=!busy){Icon(Icons.Filled.ArrowBack,"Quay lại")}})},
            bottomBar={
                Surface(tonalElevation=3.dp) {
                    Button(onClick={
                        save(bill.copy(name=name.trim(),amount=amount.toLong(),category=category,anchorDay=anchor.toEpochDay(),frequency=frequency.name,
                            intervalDays=if(frequency==Frequency.CUSTOM_DAYS)days.toInt() else 1,endDay=end?.toEpochDay(),
                            note=note.trim(),method=method.trim(),automaticDebit=auto,variableAmount=variable,
                            offsets=offsets.sortedDescending().joinToString(","),reminderTime=reminderTime))
                    }, enabled=valid&&!busy, modifier=Modifier.fillMaxWidth().navigationBarsPadding().padding(20.dp)) { Text(if(busy)"Đang lưu…" else "Lưu khoản thanh toán") }
                }
            }) { pad ->
            Column(Modifier.fillMaxSize().padding(pad).verticalScroll(rememberScrollState()).imePadding().padding(20.dp),verticalArrangement=Arrangement.spacedBy(16.dp)) {
                OutlinedTextField(name,{name=it.take(100)},Modifier.fillMaxWidth(),label={Text("Tên khoản thanh toán")},placeholder={Text("Netflix, tiền nhà…")},singleLine=true)
                OutlinedTextField(amount,{amount=it.filter(Char::isDigit).take(12)},Modifier.fillMaxWidth(),label={Text("Số tiền dự kiến")},suffix={Text("đ")},keyboardOptions=KeyboardOptions(keyboardType=KeyboardType.Number),singleLine=true)
                Row(verticalAlignment=Alignment.CenterVertically) { Checkbox(variable,{variable=it});Text("Số tiền thay đổi theo từng kỳ") }
                SelectField("Danh mục",category,choices){category=it}
                Text("Ngày bắt đầu chu kỳ",style=MaterialTheme.typography.titleMedium)
                OutlinedButton(onClick={DatePickerDialog(context,{_,y,m,d->anchor=LocalDate.of(y,m+1,d)},anchor.year,anchor.monthValue-1,anchor.dayOfMonth).show()},modifier=Modifier.fillMaxWidth()){Text(anchor.format(fmt))}
                SelectField("Chu kỳ",frequency.label,Frequency.entries.map{it.label}) { label -> frequency=Frequency.entries.first{it.label==label} }
                if(frequency==Frequency.CUSTOM_DAYS) OutlinedTextField(days,{days=it.filter(Char::isDigit).take(4)},Modifier.fillMaxWidth(),label={Text("Lặp lại sau (ngày)")},keyboardOptions=KeyboardOptions(keyboardType=KeyboardType.Number))
                Row(verticalAlignment=Alignment.CenterVertically) {
                    OutlinedButton(onClick={
                        val base=end?:anchor
                        DatePickerDialog(context,{_,y,m,d->end=LocalDate.of(y,m+1,d)},base.year,base.monthValue-1,base.dayOfMonth).show()
                    },modifier=Modifier.weight(1f)){Text(end?.format(fmt)?:"Ngày kết thúc (tùy chọn)")}
                    if(end!=null) TextButton(onClick={end=null}){Text("Bỏ")}
                }
                if(end!=null&&end!!.isBefore(anchor)) Text("Ngày kết thúc phải sau hoặc bằng ngày bắt đầu.",color=MaterialTheme.colorScheme.error)
                HorizontalDivider()
                Text("Lịch nhắc nhở",style=MaterialTheme.typography.titleLarge)
                Text("Thiết lập trước cho phiên bản thông báo tiếp theo. Phase 1 chưa gửi thông báo.",style=MaterialTheme.typography.bodySmall)
                (listOf(14,7,3,1,0)+offsets).distinct().sortedDescending().forEach { day ->
                    Row(verticalAlignment=Alignment.CenterVertically) {
                        Checkbox(day in offsets,{ checked -> offsets=if(checked)offsets+day else offsets-day })
                        Text(if(day==0)"Đúng ngày thanh toán" else "Trước $day ngày")
                    }
                }
                Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(8.dp)) {
                    OutlinedTextField(customOffset,{customOffset=it.filter(Char::isDigit).take(3)},modifier=Modifier.weight(1f),label={Text("Số ngày khác")},keyboardOptions=KeyboardOptions(keyboardType=KeyboardType.Number),singleLine=true)
                    TextButton(onClick={customOffset.toIntOrNull()?.let{offsets=offsets+it};customOffset=""},enabled=(customOffset.toIntOrNull() ?: 0) in 1..365){Text("Thêm")}
                }
                OutlinedButton(onClick={
                    val t=LocalTime.parse(reminderTime)
                    android.app.TimePickerDialog(context,{_,h,m -> reminderTime=LocalTime.of(h,m).toString()},t.hour,t.minute,true).show()
                },modifier=Modifier.fillMaxWidth()){Text("Giờ nhắc: $reminderTime")}
                HorizontalDivider()
                Text("Thông tin bổ sung",style=MaterialTheme.typography.titleLarge)
                OutlinedTextField(method,{method=it.take(100)},Modifier.fillMaxWidth(),label={Text("Phương thức thanh toán")},singleLine=true)
                Row(verticalAlignment=Alignment.CenterVertically) { Checkbox(auto,{auto=it});Text("Trích tiền tự động (vẫn cần xác nhận)") }
                OutlinedTextField(note,{note=it.take(1000)},Modifier.fillMaxWidth(),label={Text("Ghi chú")},minLines=3)
                if(bill.name.isNotBlank()) Text("Chỉnh sửa chỉ áp dụng cho kỳ chưa đến hạn, chưa thanh toán. Kỳ đã đến hạn và lịch sử được giữ nguyên.",style=MaterialTheme.typography.bodySmall)
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun SelectField(label:String,value:String,options:List<String>,onSelect:(String)->Unit) {
    var open by remember { mutableStateOf(false) }
    ExposedDropdownMenuBox(expanded=open,onExpandedChange={open=!open}) {
        OutlinedTextField(value,{},Modifier.menuAnchor().fillMaxWidth(),readOnly=true,label={Text(label)},trailingIcon={ExposedDropdownMenuDefaults.TrailingIcon(open)},singleLine=true)
        ExposedDropdownMenu(expanded=open,onDismissRequest={open=false}) {
            options.forEach { option -> DropdownMenuItem(text={Text(option)},onClick={onSelect(option);open=false}) }
        }
    }
}
