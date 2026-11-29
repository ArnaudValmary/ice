package eu.valmary.ice

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

class IceStore(context: Context) {

    private val prefs = context.getSharedPreferences("ice_store", Context.MODE_PRIVATE)

    fun loadProfile(): IceProfile {
        val raw = prefs.getString("profile", null) ?: return IceProfile()
        return try {
            val obj = JSONObject(raw)
            IceProfile(
                fullName = obj.optString("fullName"),
                bloodType = obj.optString("bloodType"),
                allergies = obj.optString("allergies"),
                medications = obj.optString("medications"),
                conditions = obj.optString("conditions"),
                notes = obj.optString("notes")
            )
        } catch (e: Exception) {
            IceProfile()
        }
    }

    fun loadContacts(): List<IceContact> {
        val raw = prefs.getString("contacts", null) ?: return mutableListOf(IceContact())
        return try {
            val arr = JSONArray(raw)
            val list = ArrayList<IceContact>()
            for (i in 0 until arr.length()) {
                val obj = arr.getJSONObject(i)
                list.add(IceContact(obj.optString("name"), obj.optString("relation"), obj.optString("phone")))
            }
            if (list.isEmpty()) list.add(IceContact())
            list
        } catch (e: Exception) {
            mutableListOf(IceContact())
        }
    }

    fun save(profile: IceProfile, contacts: List<IceContact>) {
        val profileJson = JSONObject()
            .put("fullName", profile.fullName)
            .put("bloodType", profile.bloodType)
            .put("allergies", profile.allergies)
            .put("medications", profile.medications)
            .put("conditions", profile.conditions)
            .put("notes", profile.notes)
        val contactsJson = JSONArray()
        for (contact in contacts) {
            contactsJson.put(
                JSONObject()
                    .put("name", contact.name)
                    .put("relation", contact.relation)
                    .put("phone", contact.phone)
            )
        }
        prefs.edit()
            .putString("profile", profileJson.toString())
            .putString("contacts", contactsJson.toString())
            .apply()
    }
}
