package com.example.locyab

import android.Manifest
import android.app.Activity
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.telephony.SmsManager
import android.telephony.TelephonyManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.Result

/**
 * Native SMS bridge between Flutter and the Android platform.
 *
 * Responsibilities (kept deliberately narrow):
 *  - MethodChannel registration and method dispatch
 *  - EventChannel registration for incoming SMS events
 *  - SEND_SMS permission handling
 *  - Outgoing SMS sending via [SmsManager] and result reporting
 *
 * Incoming SMS reception lives in the manifest-registered [SmsReceiver],
 * which forwards normalized messages back here via [onIncomingSms].
 *
 * Channel contract (mirrored by KotlinSmsPlatformAdapter in lib/services):
 *  MethodChannel: "com.example.locyab/sms"
 *    - sendSms {phoneNumber, message} -> String result
 *    - getSendPermissionState -> String
 *    - requestSendPermission -> String
 *    - isSimAvailable -> Boolean
 *    - getDefaultPhoneNumber -> String?
 *  EventChannel: "com.example.locyab/sms/events"
 *    - map {sender: String, message: String, timestamp: Long}
 */
class SmsPlugin private constructor(
    private val activity: Activity,
    private val methodChannel: MethodChannel,
) : MethodChannel.MethodCallHandler {

    companion object {
        const val METHOD_CHANNEL_NAME = "com.example.locyab/sms"
        const val EVENT_CHANNEL_NAME = "com.example.locyab/sms/events"

        private const val SMS_SENT_ACTION = "com.example.locyab.SMS_SENT"
        private const val SEND_SMS_REQUEST_CODE = 1001

        @Volatile
        private var instance: SmsPlugin? = null

        private val mainHandler = Handler(Looper.getMainLooper())

        /** Sink for the incoming-SMS event stream, set while Dart listens. */
        @Volatile
        private var eventSink: EventChannel.EventSink? = null

        /** Pending MethodChannel result awaiting a permission grant/denial. */
        private var pendingPermissionResult: Result? = null

        /**
         * Called from MainActivity.configureFlutterEngine once per engine
         * creation. Uses the engine's BinaryMessenger directly — never the
         * protected flutterEngine property of FlutterActivity.
         */
        fun registerWith(activity: Activity, messenger: BinaryMessenger) {
            if (instance != null) return
            val methodChannel = MethodChannel(messenger, METHOD_CHANNEL_NAME)
            val plugin = SmsPlugin(activity, methodChannel)
            methodChannel.setMethodCallHandler(plugin)

            EventChannel(messenger, EVENT_CHANNEL_NAME)
                .setStreamHandler(object : EventChannel.StreamHandler {
                    override fun onListen(arguments: Any?, sink: EventChannel.EventSink?) {
                        eventSink = sink
                    }

                    override fun onCancel(arguments: Any?) {
                        eventSink = null
                    }
                })

            instance = plugin
        }

        /** Called from MainActivity.onDestroy / cleanUpFlutterEngine. */
        fun unregister() {
            instance?.methodChannel?.setMethodCallHandler(null)
            eventSink = null
            pendingPermissionResult = null
            instance = null
        }

        /**
         * Entry point used by [SmsReceiver] (manifest-registered) to deliver
         * a normalized incoming SMS to Dart. Safe to call from any thread;
         * the event is posted to the main thread.
         */
        fun onIncomingSms(sender: String, body: String, timestampMillis: Long?) {
            val sink = eventSink ?: return
            val payload = mapOf(
                "sender" to sender,
                "message" to body,
                "timestamp" to (timestampMillis ?: System.currentTimeMillis()),
            )
            mainHandler.post {
                // Re-check: the stream may have been cancelled meanwhile.
                eventSink?.success(payload)
            }
        }

        /** Called from MainActivity.onRequestPermissionsResult. */
        fun onPermissionsResult(
            requestCode: Int,
            permissions: Array<out String>,
            grantResults: IntArray,
        ) {
            if (requestCode != SEND_SMS_REQUEST_CODE) return
            val pending = pendingPermissionResult ?: return
            pendingPermissionResult = null
            val plugin = instance ?: return
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pending.success(
                if (granted) {
                    plugin.permissionStateToString(SmsPermissionState.GRANTED)
                } else {
                    plugin.permissionStateToString(plugin.currentSendPermissionState())
                }
            )
        }
    }

    // ---------------------------------------------------------------------
    // MethodChannel dispatch
    // ---------------------------------------------------------------------

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "getSendPermissionState" ->
                result.success(permissionStateToString(currentSendPermissionState()))

            "requestSendPermission" -> {
                if (currentSendPermissionState() == SmsPermissionState.GRANTED) {
                    result.success(permissionStateToString(SmsPermissionState.GRANTED))
                    return
                }
                pendingPermissionResult = result
                ActivityCompat.requestPermissions(
                    activity,
                    arrayOf(Manifest.permission.SEND_SMS),
                    SEND_SMS_REQUEST_CODE,
                )
            }

            "sendSms" -> {
                val phoneNumber = call.argument<String>("phoneNumber")
                val message = call.argument<String>("message")
                if (phoneNumber.isNullOrEmpty() || message.isNullOrEmpty()) {
                    result.error("INVALID_NUMBER", "phoneNumber/message required", null)
                    return
                }
                result.success(sendResultToString(sendSms(phoneNumber, message)))
            }

            "isSimAvailable" -> result.success(isSimAvailable())

            "getDefaultPhoneNumber" -> result.success(defaultPhoneNumber())

            else -> result.notImplemented()
        }
    }

    // ---------------------------------------------------------------------
    // Permission handling
    // ---------------------------------------------------------------------

    private enum class SmsPermissionState {
        NOT_DETERMINED, GRANTED, DENIED, PERMANENTLY_DENIED
    }

    private fun currentSendPermissionState(): SmsPermissionState {
        val perm = Manifest.permission.SEND_SMS
        return when {
            ContextCompat.checkSelfPermission(activity, perm) ==
                PackageManager.PERMISSION_GRANTED -> SmsPermissionState.GRANTED

            ActivityCompat.shouldShowRequestPermissionRationale(activity, perm) ->
                SmsPermissionState.DENIED

            else -> SmsPermissionState.NOT_DETERMINED
        }
    }

    private fun permissionStateToString(state: SmsPermissionState): String = when (state) {
        SmsPermissionState.NOT_DETERMINED -> "notDetermined"
        SmsPermissionState.GRANTED -> "granted"
        SmsPermissionState.DENIED -> "denied"
        SmsPermissionState.PERMANENTLY_DENIED -> "permanentlyDenied"
    }

    // ---------------------------------------------------------------------
    // Sending
    // ---------------------------------------------------------------------

    private enum class SmsSendResult {
        SENT, SENT_UNCONFIRMED, PERMISSION_DENIED, NO_SIM, NETWORK_ERROR, INVALID_NUMBER, UNKNOWN
    }

    private fun smsManager(): SmsManager =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            activity.getSystemService(SmsManager::class.java)
        } else {
            @Suppress("DEPRECATION")
            SmsManager.getDefault()
        }

    private fun sendSms(phoneNumber: String, message: String): SmsSendResult {
        if (currentSendPermissionState() != SmsPermissionState.GRANTED) {
            return SmsSendResult.PERMISSION_DENIED
        }
        if (!isSimAvailable()) {
            return SmsSendResult.NO_SIM
        }

        // Sent-result PendingIntent so delivery status is at least observable
        // in logcat during development; the synchronous result reports that
        // the message was handed to the radio stack.
        val sentIntent = PendingIntent.getBroadcast(
            activity,
            0,
            Intent(SMS_SENT_ACTION).setPackage(activity.packageName),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

        return try {
            smsManager().sendTextMessage(phoneNumber, null, message, sentIntent, null)
            SmsSendResult.SENT
        } catch (e: SecurityException) {
            SmsSendResult.PERMISSION_DENIED
        } catch (e: IllegalArgumentException) {
            SmsSendResult.INVALID_NUMBER
        } catch (e: Exception) {
            SmsSendResult.UNKNOWN
        }
    }

    private fun sendResultToString(result: SmsSendResult): String = when (result) {
        SmsSendResult.SENT -> "sent"
        SmsSendResult.SENT_UNCONFIRMED -> "sentUnconfirmed"
        SmsSendResult.PERMISSION_DENIED -> "permissionDenied"
        SmsSendResult.NO_SIM -> "noSim"
        SmsSendResult.NETWORK_ERROR -> "networkError"
        SmsSendResult.INVALID_NUMBER -> "invalidNumber"
        SmsSendResult.UNKNOWN -> "unknown"
    }

    // ---------------------------------------------------------------------
    // SIM / telephony state
    // ---------------------------------------------------------------------

    private fun telephonyManager(): TelephonyManager =
        activity.getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager

    private fun isSimAvailable(): Boolean {
        val tm = telephonyManager()
        val simReady = tm.simState == TelephonyManager.SIM_STATE_READY
        return simReady || tm.isSmsCapable
    }

    private fun defaultPhoneNumber(): String? {
        return try {
            telephonyManager().line1Number?.takeIf { it.isNotBlank() }
        } catch (e: SecurityException) {
            null
        } catch (e: Exception) {
            null
        }
    }
}
