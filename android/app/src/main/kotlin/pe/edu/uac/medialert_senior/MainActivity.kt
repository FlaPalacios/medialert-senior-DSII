package pe.edu.uac.medialert_senior

import android.Manifest
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FlutterFragmentActivity: lo exige local_auth (huella).
class MainActivity : FlutterFragmentActivity() {
    private var pendingSmsPermission: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "medialert/caregiver")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestSmsPermission" -> {
                        if (checkSelfPermission(Manifest.permission.SEND_SMS) == PackageManager.PERMISSION_GRANTED) {
                            result.success(true)
                        } else {
                            pendingSmsPermission = result
                            requestPermissions(arrayOf(Manifest.permission.SEND_SMS), SMS_REQUEST)
                        }
                    }
                    "sendSms" -> result.success(
                        MissedDoseReceiver.sendSms(this, call.argument<String>("phone")!!, call.argument<String>("message")!!)
                    )
                    "scheduleMissedCheck" -> {
                        MissedDoseReceiver.schedule(
                            this,
                            call.argument<Int>("id")!!,
                            call.argument<Number>("at")!!.toLong(),
                            call.argument<String>("doseKey")!!,
                            call.argument<String>("phone")!!,
                            call.argument<String>("message")!!,
                        )
                        result.success(null)
                    }
                    "cancelMissedChecks" -> {
                        MissedDoseReceiver.cancelAll(this)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == SMS_REQUEST) {
            pendingSmsPermission?.success(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
            pendingSmsPermission = null
        }
    }

    companion object {
        private const val SMS_REQUEST = 4021
    }
}
