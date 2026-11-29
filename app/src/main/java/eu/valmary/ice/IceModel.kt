package eu.valmary.ice

data class IceProfile(
    val fullName: String = "",
    val bloodType: String = "",
    val allergies: String = "",
    val medications: String = "",
    val conditions: String = "",
    val notes: String = ""
) {
    fun isEmpty(): Boolean = fullName.isBlank() && bloodType.isBlank() &&
        allergies.isBlank() && medications.isBlank() && conditions.isBlank() && notes.isBlank()
}

data class IceContact(
    val name: String = "",
    val relation: String = "",
    val phone: String = ""
) {
    fun isEmpty(): Boolean = name.isBlank() && relation.isBlank() && phone.isBlank()
}
