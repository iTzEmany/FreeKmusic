package com.codecore.player

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper

/** Buttons on the notifications: accept / decline an offer, turn receiving off. */
class ShareActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val offerId = intent.getStringExtra(ShareNotifications.EXTRA_OFFER_ID)
        Handler(Looper.getMainLooper()).post {
            when (intent.action) {
                ShareNotifications.ACTION_ACCEPT, ShareNotifications.ACTION_DECLINE -> {
                    if (offerId != null) {
                        val jam = intent.getBooleanExtra(ShareNotifications.EXTRA_JAM, false)
                        val kind = if (intent.action == ShareNotifications.ACTION_ACCEPT)
                            "accept" else "decline"
                        ShareBridge.deliver("offerAction", mapOf("offerId" to offerId, "action" to kind)) {
                            // The Jam notification is Dart's: it may have just posted it again.
                            if (!jam) ShareNotifications.clearOffer(context, offerId)
                        }
                    }
                }
                // Dart stops the service itself, or gives it the next text (Jam, sharing, receive).
                ShareNotifications.ACTION_DISABLE -> ShareBridge.deliver("disableReceive", null)
            }
        }
    }
}
