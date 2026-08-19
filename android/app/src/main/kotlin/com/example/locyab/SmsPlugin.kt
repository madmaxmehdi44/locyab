package com.example.locyab

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Build
import android.telephony.SmsManager
import android.telephony.SmsMessage
import android.telephony.TelephonyManager
import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import kotlinx.coroutines.*

/// Flutter plugin that provides SMS sending and receiving capabilities.
///
/// Communicates with Flutter via MethodChannel for commands and EventChannel
/// for incoming SMS stream.
class SmsPlugin private constructor(private val flutterActivity: FlutterActivity) :

    MethodChannel.MethodCallHandler {

    companion object {
        private const val CHANNEL_NAME = "com.example.locyab/sms"
        private const val SMS_RECEIVED_ACTION = "android.provider.Telephony.SMS_RECEIVED"

        @Volatile
        private var instance: SmsPlugin? = null
        private var eventSink: EventChannel.EventSink? = null
        private var broadcastReceiver: SmsBroadcastReceiver? = null
        private var isReceiverRegistered = false
        private val scope = CoroutineScope(Dispatchers.Main + SupervisorJob())

        fun registerWith(flutterActivity: FlutterActivity) {
            val engine = flutterActivity.flutterEngine
            if (engine != null && instance == null) {
                val channel = MethodChannel(engine.dartExecutor, CHANNEL_NAME)
                channel.setMethodCallHandler { call, result ->
                    instance?.handleMethodCall(call, result)
                }
                instance = SmsPlugin(flutterActivity)
                setupEventChannel(engine, flutterActivity)
            }
        }

        fun unregister() {
            instance?.cleanup()
            instance = null
        }
    }

    private fun setupEventChannel(engine: FlutterEngine, activity: FlutterActivity) {
        val eventChannel = EventChannel(engine.dartExecutor, "${CHANNEL_NAME}/events")
        eventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(o: Any?, eventSink: EventChannel.EventSink?) {
                this@SmsPlugin.eventSink = eventSink
                registerSmsReceiver(activity)
            }

            override fun onCancel(o: Any?) {
                this@SmsPlugin.eventSink = null
                unregisterSmsReceiver(activity)
            }
        })
    }

    override fun handleMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "getSendPermissionState" -> {
                val state = getSendPermissionState(flutterActivity)
                result.success(state.toDartString())
            }
            "requestSendPermission" -> {
                ActivityCompat.requestPermissions(
                    flutterActivity,
                    arrayOf(android.Manifest.permission.SEND_SMS),
                    SEND_SMS_REQUEST_CODE
                )
                // Return current state immediately; actual result comes via callback
                result.success(getSendPermissionState(flutterActivity).toDartString())
            }
            "sendSms" -> {
                val phoneNumber = call.argument<String>("phoneNumber") ?: ""
                val message = call.argument<String>("message") ?: ""
                sendSms(flutterActivity, phoneNumber, message) { sendResult ->
                    result.success(sendResult.toDartString())
                }
            }
            "isSimAvailable" -> {
                val available = isSimAvailable(flutterActivity)
                result.success(available)
            }
            "getDefaultPhoneNumber" -> {
                val phoneNumber = getDefaultPhoneNumber(flutterActivity)
                result.success(phoneNumber)
            }
            "startReceiving" -> {
                registerSmsReceiver(flutterActivity)
                result.success(true)
            }
            "stopReceiving" -> {
                unregisterSmsReceiver(flutterActivity)
                result.success(true)
            }
            else -> {
                result.notImplemented()
            }
        }
    }

    fun cleanup() {
        eventSink = null
        unregisterSmsReceiver(flutterActivity)
    }

    private fun getSendPermissionState(activity: FlutterActivity): SmsPermissionState {
        val perm = android.Manifest.permission.SEND_SMS
        return when {
            ActivityCompat.checkSelfPermission(activity, perm) ==
                    PackageManager.PERMISSION_GRANTED -> SmsPermissionState.GRANTED
            shouldShowRequestPermissionRationale(activity, perm) -> SmsPermissionState.DENIED
            else -> SmsPermissionState.PERMANENTLY_DENIED
        }
    }

    private fun sendSms(
        activity: FlutterActivity,
        phoneNumber: String,
        message: String,
        callback: (SmsSendResult) -> Unit
    ) {
        val perm = android.Manifest.permission.SEND_SMS
        if (ActivityCompat.checkSelfPermission(activity, perm) !=
                PackageManager.PERMISSION_GRANTED) {
            callback(SmsSendResult.PERMISSION_DENIED)
            return
        }

        val telephonyManager = activity.getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager
        if (!telephonyManager.hasDataConnection() && !telephonyManager.isSmsCapable) {
            callback(SmsSendResult.NO_SIM)
            return
        }

        val smsManager = SmsManager.getDefault()
        val pendingIntent = PendingIntent.getBroadcast(
            activity,
            0,
            Intent("SMS_SENT_ACTION"),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )

        try {
            smsManager.sendTextMessage(phoneNumber, null, message, pendingIntent, null)
            // Check for SIM data connection before sending
            if (telephonyManager.simState != TelephonyManager.SIM_STATE_READY) {
                callback(SmsSendResult.NO_SIM)
                return
            }
            // Verify we can send
            if (!smsManager.isProviderEnabled(activity)) {
                callback(SmsSendResult.NETWORK_ERROR)
                return
            }
            callback(SmsSendResult.SUCCESS)
        } catch (e: SecurityException) {
            callback(SmsSendResult.PERMISSION_DENIED)
        } catch (e: IllegalArgumentException) {
            callback(SmsSendResult.INVALID_NUMBER)
        } catch (e: Exception) {
            callback(SmsSendResult.UNKNOWN)
        }
    }

    private fun isSimAvailable(activity: FlutterActivity): Boolean {
        val tm = activity.getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager
        return tm.simState == TelephonyManager.SIM_STATE_READY
    }

    private fun getDefaultPhoneNumber(activity: FlutterActivity): String? {
        val tm = activity.getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager
        return tm.line1Number
    }

    private fun registerSmsReceiver(activity: FlutterActivity) {
        if (isReceiverRegistered) return
        val filter = IntentFilter(SMS_RECEIVED_ACTION)
        broadcastReceiver = SmsBroadcastReceiver { sender, message, timestamp ->
            eventSink?.success(mapOf(
                "sender" to sender,
                "message" to message,
                "timestamp" to (timestamp ?: System.currentTimeMillis())
            ))
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            activity.registerReceiver(broadcastReceiver, filter,
                Context.RECEIVER_NOT_EXPORTED)
        } else {
            activity.registerReceiver(broadcastReceiver, filter)
        }
        isReceiverRegistered = true
    }

    private fun unregisterSmsReceiver(activity: FlutterActivity) {
        if (!isReceiverRegistered) return
        try {
            activity.unregisterReceiver(broadcastReceiver)
        } catch (e: Exception) {
            // Receiver may not be registered
        }
        broadcastReceiver = null
        isReceiverRegistered = false
    }

    companion object {
        private const val SEND_SMS_REQUEST_CODE = 1001

        enum class SmsPermissionState {
            NOT_DETERMINED, GRANTED, DENIED, PERMANENTLY_DENIED
        }

        enum class SmsSendResult {
            SUCCESS, PERMISSION_DENIED, NO_SIM, NETWORK_ERROR, INVALID_NUMBER, UNKNOWN
        }

        private fun SmsPermissionState.toDartString(): String = when (this) {
            SmsPermissionState.NOT_DETERMINED -> "notDetermined"
            SmsPermissionState.GRANTED -> "granted"
            SmsPermissionState.DENIED -> "denied"
            SmsPermissionState.PERMANENTLY_DENIED -> "permanentlyDenied"
        }

        private fun SmsSendResult.toDartString(): String = when (this) {
            SmsSendResult.SUCCESS -> "sent"
            SmsSendResult.PERMISSION_DENIED -> "permissionDenied"
            SmsSendResult.NO_SIM -> "noSim"
            SmsSendResult.NETWORK_ERROR -> "networkError"
            SmsSendResult.INVALID_NUMBER -> "invalidNumber"
            SmsSendResult.UNKNOWN -> "unknown"
        }
    }
}

private class SmsBroadcastReceiver(
    private val onSmsReceived: (sender: String, message: String, timestamp: Long?) -> Unit
) : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == SMS_RECEIVED_ACTION) {
            val msgs = intent.extras?.get("pdus") as? Array<Any> ?: return

            for (pdu in msgs) {
                try {
                    val smsMessage = SmsMessage.createFromPdu(pdu)
                    val sender = smsMessage.displayOriginatingAddress ?: ""
                    val message = smsMessage.messageBody
                    val timestamp = smsMessage.timestampMillis
                    onSmsReceived(sender, message, timestamp)
                } catch (e: Exception) {
                    // Skip malformed SMS
                }
            }
        }
    }
}

private fun android.content.Context.isProviderEnabled(context: Context): Boolean {
    val smsManager = SmsManager.getDefault()
    return try {
        smsManager.isProviderEnabled(context)
    } catch (e: Exception) {
        false
    }
}