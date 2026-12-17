package vn.vieday.app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import org.json.JSONObject
import org.json.JSONArray
import java.time.LocalDate
import java.text.NumberFormat
import java.util.Locale

abstract class VieWidget(private val kind: Int): HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        val snapshot = try { JSONObject(widgetData.getString("snapshot", "{}") ?: "{}") } catch(e: Exception) { JSONObject() }
        val items = snapshot.optJSONArray("items") ?: JSONArray()
        val showMoney = snapshot.optBoolean("money", true)
        val all = snapshot.optJSONArray("pending") ?: JSONArray()
        val month = LocalDate.now().withDayOfMonth(1)
        var total = 0L
        var count = 0
        for (j in 0 until all.length()) {
            val pending = all.optJSONObject(j) ?: continue
            val date = LocalDate.ofEpochDay(pending.optLong("date"))
            if (date.withDayOfMonth(1) == month) { total += pending.optLong("amount"); count++ }
        }
        val format = NumberFormat.getIntegerInstance(Locale("vi","VN"))
        val color = try { Color.parseColor("#" + snapshot.optString("color","367c6a")) } catch(e: Exception) { Color.rgb(54,124,106) }
        val alpha = (snapshot.optDouble("opacity",1.0).coerceIn(0.35,1.0)*255).toInt()
        val background = Color.argb(alpha,Color.red(color),Color.green(color),Color.blue(color))
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.vieday_widget)
            views.setInt(R.id.widget_root, "setBackgroundColor", background)
            views.setTextViewText(R.id.widget_title, when(kind){2 -> "Lịch gần nhất";4 -> "Còn phải thanh toán";else -> "Sắp đến hạn"})
            views.setTextViewText(R.id.widget_total, if(kind==4) (if(showMoney) format.format(total)+" đ" else "")+" · "+count+" khoản" else "")
            views.setViewVisibility(R.id.widget_total, if(kind==4) View.VISIBLE else View.GONE)
            val rowIds = intArrayOf(R.id.row_1,R.id.row_2,R.id.row_3,R.id.row_4)
            val labelIds = intArrayOf(R.id.text_1,R.id.text_2,R.id.text_3,R.id.text_4)
            val actionIds = intArrayOf(R.id.pay_1,R.id.pay_2,R.id.pay_3,R.id.pay_4)
            val limit = if(kind==44) 4 else 1
            for (i in 0..3) {
                val item = items.optJSONObject(i)
                views.setViewVisibility(rowIds[i], if(i<limit&&item!=null) View.VISIBLE else View.GONE)
                if(i>=limit||item==null) continue
                val due = LocalDate.ofEpochDay(item.optLong("date"))
                val days = due.toEpochDay()-LocalDate.now().toEpochDay()
                val status = when { days<0 -> if(item.optBoolean("activity")) "Đã qua lịch ${-days} ngày" else "Quá hạn ${-days} ngày";days==0L -> "Hôm nay";else -> "Còn $days ngày" }
                val price = if(showMoney && !item.optBoolean("activity")) " · "+format.format(item.optLong("amount"))+" đ" else ""
                views.setTextViewText(labelIds[i], item.optString("name")+"\n"+status+price)
                val cycleId=item.optLong("id")
                val open = HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("vieday://detail?id=$cycleId"))
                views.setOnClickPendingIntent(labelIds[i], open)
                views.setContentDescription(actionIds[i], if(item.optBoolean("activity")) "Hoàn thành" else "Xác nhận thanh toán")
                val variable = item.optBoolean("variable")
                views.setOnClickPendingIntent(actionIds[i], if(variable) HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("vieday://confirm?id=$cycleId")) else HomeWidgetBackgroundIntent.getBroadcast(context, Uri.parse("vieday://pay?id=$cycleId")))
            }
            views.setViewVisibility(R.id.widget_empty, if(items.length()==0) View.VISIBLE else View.GONE)
            views.setOnClickPendingIntent(R.id.widget_title, HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("vieday://home")))
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
class VieWidgetSmall: VieWidget(2)
class VieWidgetWide: VieWidget(4)
class VieWidgetList: VieWidget(44)
