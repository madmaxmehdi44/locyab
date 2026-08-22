package com.example.locyab

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.telephony.SmsMessage

/**
 * Manifest-registered BroadcastReceiver for the SMS_RECEIVED broadcast.
 *
 * Responsibility is deliberately narrow: extract sender/body/timestamp from
 * the broadcast PDUs (handling multipart messages via SmsManager's own PDU
 * concatenation — Android already delivers multi-part GSM messages as
 * reassembled SmsMessages in one broadcast) and forward the normalized data
 * to [SmsPlugin.onIncomingSms] for delivery to Dart.
 *
 * No channel ownership, no permission logic, no send logic lives here.
 */
class SmsReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_SMS_RECEIVED) return

        // API 31+ delivers an SdkSmsMessage array via getSMessages(); older
        // versions expose a raw "pdus" byte-array extra. Handle both safely.
        val messages = extractMessages(intent) ?: return

        for (message in messages) {
            try {
                val sender = message.displayOriginatingAddress ?: continue
                val body = message.messageBody ?: continue
                if (body.isEmpty()) continue
                val timestamp = runCatching { message.timestampMillis }.getOrNull()
                SmsPlugin.onIncomingSms(sender, body, timestamp)
            } catch (_: Exception) {
                // Skip malformed PDU; never crash on unrelated/malformed SMS.
            }
        }
    }

    private fun extractMessages(intent: Intent): Array<SmsMessage>? {
        return try {
            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.S) {
                val sdkMessages =
                    intent.extras?.getSerializable(EXTRA_SDK_SMS_MESSAGES)
                        as? HashMap<Int, SmsMessage>
                if (sdkMessages != null && sdkMessages.isNotEmpty()) {
                    return sdkMessages.values.toTypedArray()
                }
            }
            @Suppress("DEPRECATION")
            val pdus = intent.extras?.get(EXTRA_PDUS) as? Array<*> ?: return null
            pdus.mapNotNull { pdu ->
                when (pdu) {
                    is ByteArray -> SmsMessage.createFromPdu(pdu)
                    else -> null
                }
            }.toTypedArray()
        } catch (_: Exception) {
            null
        }
    }

    companion object {
        private const val ACTION_SMS_RECEIVED = "android.provider.Telephony.SMS_RECEIVED"
        private const val EXTRA_PDUS = "pdus"
        private const val EXTRA_SDK_SMS_MESSAGES = "sdkMessages"
    }
}
