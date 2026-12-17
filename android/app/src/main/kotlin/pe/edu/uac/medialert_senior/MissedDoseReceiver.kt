package pe.edu.uac.medialert_senior

import android.Manifest
import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.telephony.SmsManager
import android.util.Log

/**
 * RF25: a los 30 minutos de cada toma revisa si fue confirmada y, si no, envía un SMS
 * al cuidador. Funciona con la app cerrada y sin internet.
 * La app (Dart) marca la toma como confirmada en SharedPreferences con la clave "flutter.taken_<doseKey>".
 */
class MissedDoseReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val doseKey = intent.getStringExtra("doseKey") ?: return
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        if (prefs.getBoolean("flutter.taken_$doseKey", false)) return
        sendSms(context, intent.getStringExtra("phone") ?: return, intent.getStringExtra("message") ?: return)
    }

    companion object {
        private const val TAG = "MissedDoseReceiver"
        private const val IDS_FILE = "medialert_missed_checks"

        fun sendSms(context: Context, phone: String, message: String): Boolean {
            if (context.checkSelfPermission(Manifest.permission.SEND_SMS) != PackageManager.PERMISSION_GRANTED) {
                Log.w(TAG, "Sin permiso SEND_SMS")
                return false
            }
            return try {
                val sms = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    context.getSystemService(SmsManager::class.java)
                } else {
                    @Suppress("DEPRECATION") SmsManager.getDefault()
                }
                sms.sendMultipartTextMessage(phone, null, sms.divideMessage(message), null, null)
                Log.i(TAG, "SMS enviado al cuidador")
                true
            } catch (e: Exception) {
                Log.e(TAG, "No se pudo enviar el SMS", e)
                false
            }
        }

        private fun pendingIntent(context: Context, id: Int, extras: Intent? = null): PendingIntent {
            val intent = Intent(context, MissedDoseReceiver::class.java)
            if (extras != null) intent.putExtras(extras)
            return PendingIntent.getBroadcast(
                context, id, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        fun schedule(context: Context, id: Int, atMillis: Long, doseKey: String, phone: String, message: String) {
            val extras = Intent().apply {
                putExtra("doseKey", doseKey)
                putExtra("phone", phone)
                putExtra("message", message)
            }
            val alarms = context.getSystemService(AlarmManager::class.java)
            val pi = pendingIntent(context, id, extras)
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarms.canScheduleExactAlarms()) {
                alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atMillis, pi)
            } else {
                alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atMillis, pi)
            }
            val ids = context.getSharedPreferences(IDS_FILE, Context.MODE_PRIVATE)
            ids.edit().putStringSet("ids", (ids.getStringSet("ids", emptySet())!! + id.toString())).apply()
        }

        fun cancelAll(context: Context) {
            val ids = context.getSharedPreferences(IDS_FILE, Context.MODE_PRIVATE)
            val alarms = context.getSystemService(AlarmManager::class.java)
            ids.getStringSet("ids", emptySet())!!.forEach { alarms.cancel(pendingIntent(context, it.toInt())) }
            ids.edit().remove("ids").apply()
        }
    }
}
