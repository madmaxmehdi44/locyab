package com.example.locyab

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.telephony.SmsMessage

/**
 * Receives incoming SMS messages via SMS_RECEIVED broadcast.
 *
 * Handles multipart SMS by tracking segments via reference number and
 * sequence index. Assembles complete messages and deduplicates segments.
 *
 * This receiver is manifest-registered, so it works even when the app
 * is not in the foreground (subject to Android background restrictions).
 */
class SmsReceiver : BroadcastReceiver() {

    /**
     * Callback interface for delivering received SMS messages to the app.
     */
    interface SmsCallback {
        fun onSmsReceived(sender: String, body: String, timestampMillis: Long?)
        fun onSmsDeliveryReport(status: Int, phoneNumber: String)
    }

    private var callback: SmsCallback? = null
    private val segmentTracker = mutableMapOf<Int, MutableMap<Int, SmsSegmentInfo>>()
    private val messageRefs = mutableSetOf<Int>()

    /**
     * Sets the callback for SMS delivery.
     */
    fun setCallback(cb: SmsCallback?) {
        callback = cb
    }

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            SMS_RECEIVED_ACTION -> {
                handleSmsReceived(context, intent)
            }
            SMS_DELIVERED_ACTION -> {
                handleSmsDeliveryReport(context, intent)
            }
        }
    }

    private fun handleSmsReceived(context: Context, intent: Intent) {
        val pdus = intent.extras?.get("pdus") as? Array<Any> ?: return

        val timestamp = intent.extras?.get("timestamp") as? Long?

        for (pduObject in pdus) {
            try {
                val smsMessage = SmsMessage.createFromPdu(pduObject)
                if (smsMessage == null) continue

                val sender = smsMessage.displayOriginatingAddress ?: ""
                val body = smsMessage.messageBody
                val refNum = smsMessage.refNumber
                val seqNum = smsMessage.sequenceNumber
                val totalSegs = smsMessage.totalSegments
                val msgTimestamp = smsMessage.timestampMillis

                // Deduplicate by (refNum, seqNum) within a time window
                val segKey = refNum to seqNum
                if (segmentTracker.containsKey(refNum) &&
                    segmentTracker[refNum]!!.containsKey(seqNum)) {
                    // Check if this is a duplicate (same segment within 5 seconds)
                    val existing = segmentTracker[refNum]!![seqNum]!!
                    val timeDiff = kotlin.math.abs((msgTimestamp ?: 0) - (existing.timestamp ?: 0))
                    if (timeDiff < 5000) {
                        continue // Skip duplicate
                    }
                }

                // Store segment
                segmentTracker.getOrPut(refNum) { mutableMapOf() }[seqNum] =
                    SmsSegmentInfo(
                        sender = sender,
                        body = body,
                        timestamp = msgTimestamp ?: timestamp ?: System.currentTimeMillis(),
                        totalSegments = totalSegs
                    )

                messageRefs.add(refNum)

                // Check if message is complete
                val segments = segmentTracker[refNum] ?: continue
                val minSeq = segments.keys.minOrNull() ?: continue
                val maxSeq = segments.keys.maxOrNull() ?: continue
                val expectedCount = maxSeq - minSeq + 1

                if (segments.size >= expectedCount && totalSegs > 0) {
                    // All segments received, assemble message
                    val assembledSegments = (minSeq..maxSeq).mapNotNull { idx ->
                        segments[idx]
                    }.sortedBy { it.seqNum }

                    if (assembledSegments.isNotEmpty()) {
                        val fullBody = assembledSegments.joinToString("") { it.body }
                        val firstTimestamp = assembledSegments.minByOrNull { it.timestamp }?.timestamp
                        callback?.onSmsReceived(
                            sender = assembledSegments.first().sender,
                            body = fullBody,
                            timestampMillis = firstTimestamp
                        )
                        // Clean up assembled segments
                        segmentTracker.remove(refNum)
                    }
                }

                // Handle single-segment message (no multipart tracking needed)
                if (totalSegs <= 1 && segments.size >= 1) {
                    val seg = segments.values.firstOrNull() ?: continue
                    callback?.onSmsReceived(
                        sender = sender,
                        body = body,
                        timestampMillis = msgTimestamp ?: timestamp
                    )
                    segmentTracker.remove(refNum)
                }
            } catch (e: Exception) {
                // Log silently, skip malformed SMS
            }
        }
    }

    private fun handleSmsDeliveryReport(context: Context, intent: Intent) {
        val status = intent.extras?.getInt("status") ?: -1
        val phoneNumber = intent.extras?.getString("phoneNumber") ?: ""
        callback?.onSmsDeliveryReport(status, phoneNumber)
    }

    companion object {
        private const val SMS_RECEIVED_ACTION = "android.provider.Telephony.SMS_RECEIVED"
        private const val SMS_DELIVERED_ACTION = "android.provider.Telephony.SMS_DELIVERED"

        fun register(context: Context, receiver: SmsReceiver): IntentFilter {
            val filter = IntentFilter(SMS_RECEIVED_ACTION)
            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.TIRAMISU) {
                context.registerReceiver(receiver, filter, Context.RECEIVER_EXPORTED)
            } else {
                context.registerReceiver(receiver, filter)
            }
            return filter
        }

        fun unregister(context: Context, receiver: SmsReceiver) {
            try {
                context.unregisterReceiver(receiver)
            } catch (e: Exception) {
                // Receiver not registered - ok
            }
        }
    }
}

/**
 * Internal data class for tracking SMS segments.
 */
private data class SmsSegmentInfo(
    val sender: String,
    val body: String,
    val timestamp: Long,
    val totalSegments: Int
) {
    val seqNum: Int get() = -1 // Placeholder; actual seqNum is key in map
}