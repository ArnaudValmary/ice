package eu.valmary.ice

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import androidx.core.app.NotificationCompat

object IceNotification {

    private const val CHANNEL_ID = "ice_urgence"
    private const val NOTIFICATION_ID = 1

    fun update(context: Context, profile: IceProfile, contacts: List<IceContact>) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        val channel = NotificationChannel(
            CHANNEL_ID,
            "Fiche d'urgence ICE",
            NotificationManager.IMPORTANCE_HIGH
        )
        channel.description = "Affiche les informations d'urgence sur l'écran verrouillé"
        channel.lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
        nm.createNotificationChannel(channel)

        val big = StringBuilder()
        if (profile.fullName.isNotBlank()) big.append("Nom : ").append(profile.fullName).append('\n')
        if (profile.bloodType.isNotBlank()) big.append("Groupe sanguin : ").append(profile.bloodType).append('\n')
        if (profile.allergies.isNotBlank()) big.append("Allergies : ").append(profile.allergies).append('\n')
        if (profile.medications.isNotBlank()) big.append("Traitements : ").append(profile.medications).append('\n')
        if (profile.conditions.isNotBlank()) big.append("Pathologies : ").append(profile.conditions).append('\n')
        if (profile.notes.isNotBlank()) big.append("Remarques : ").append(profile.notes)
        val filled = contacts.filter { !it.isEmpty() }
        if (filled.isNotEmpty()) {
            if (big.isNotEmpty()) big.append('\n')
            big.append("Contacts à prévenir :")
            for (c in filled) {
                big.append('\n').append(c.name)
                if (c.relation.isNotBlank()) big.append(" (").append(c.relation).append(')')
                if (c.phone.isNotBlank()) big.append(" — ").append(c.phone)
            }
        }

        val summary = when {
            profile.bloodType.isNotBlank() -> "Groupe : " + profile.bloodType
            profile.fullName.isNotBlank() -> profile.fullName
            else -> "Fiche d'urgence médicale"
        }

        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_launcher_foreground)
            .setContentTitle("ICE — En cas d'urgence")
            .setContentText(summary)
            .setStyle(NotificationCompat.BigTextStyle().bigText(big.toString().trim()))
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
        nm.notify(NOTIFICATION_ID, builder.build())
    }
}
