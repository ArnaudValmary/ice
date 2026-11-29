package eu.valmary.ice

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Call
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.Edit
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat

private val Red = Color(0xFFB71C1C)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val store = IceStore(this)
        setContent {
            IceApp(store)
        }
        requestNotificationPermission()
        IceNotification.update(this, store.loadProfile(), store.loadContacts())
    }

    private fun requestNotificationPermission() {
        if (Build.VERSION.SDK_INT >= 33 &&
            ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS)
                != PackageManager.PERMISSION_GRANTED
        ) {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                100
            )
        }
    }
}

@Composable
fun IceApp(store: IceStore) {
    val context = LocalContext.current
    var profile by remember { mutableStateOf(store.loadProfile()) }
    var contacts by remember { mutableStateOf(store.loadContacts()) }
    var editing by remember { mutableStateOf(false) }

    MaterialTheme(colorScheme = lightColorScheme(primary = Red)) {
        if (editing) {
            EditScreen(
                profile = profile,
                contacts = contacts,
                onCancel = { editing = false },
                onSave = { p, c ->
                    store.save(p, c)
                    profile = p
                    contacts = c
                    editing = false
                    IceNotification.update(context, p, c)
                }
            )
        } else {
            HomeScreen(profile, contacts, onEdit = { editing = true })
        }
    }
}

@Composable
fun HomeScreen(profile: IceProfile, contacts: List<IceContact>, onEdit: () -> Unit) {
    val context = LocalContext.current
    Column(
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(16.dp)
    ) {
        Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.fillMaxWidth()) {
            Column {
                Text(text = "ICE", fontSize = 36.sp, fontWeight = FontWeight.Black, color = Red)
                Text(text = "En cas d'urgence", fontSize = 14.sp)
            }
            Spacer(modifier = Modifier.weight(1f))
            IconButton(onClick = onEdit) {
                Icon(Icons.Default.Edit, contentDescription = "Modifier")
            }
        }
        Spacer(modifier = Modifier.height(16.dp))

        Card(modifier = Modifier.fillMaxWidth()) {
            Column(modifier = Modifier.padding(16.dp)) {
                if (profile.isEmpty()) {
                    Text(
                        text = "Aucune information enregistrée. Touchez l'icône crayon pour renseigner vos données médicales.",
                        fontSize = 15.sp
                    )
                } else {
                    InfoRow("Nom", profile.fullName)
                    InfoRow("Groupe sanguin", profile.bloodType)
                    InfoRow("Allergies", profile.allergies)
                    InfoRow("Traitements en cours", profile.medications)
                    InfoRow("Pathologies", profile.conditions)
                    InfoRow("Remarques", profile.notes)
                }
            }
        }

        Spacer(modifier = Modifier.height(24.dp))
        Text(text = "Numéros d'urgence", fontWeight = FontWeight.Bold, fontSize = 18.sp)
        Spacer(modifier = Modifier.height(8.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.fillMaxWidth()) {
            EmergencyButton("112", "Secours UE", Modifier.weight(1f)) { dial(context, "112") }
            EmergencyButton("15", "SAMU", Modifier.weight(1f)) { dial(context, "15") }
            EmergencyButton("18", "Pompiers", Modifier.weight(1f)) { dial(context, "18") }
        }

        Spacer(modifier = Modifier.height(24.dp))
        Text(text = "Contacts à prévenir", fontWeight = FontWeight.Bold, fontSize = 18.sp)
        Spacer(modifier = Modifier.height(8.dp))
        for (contact in contacts) {
            ContactCard(contact) { dial(context, contact.phone) }
            Spacer(modifier = Modifier.height(8.dp))
        }
        if (contacts.all { it.isEmpty() }) {
            Text(
                text = "Aucun contact enregistré. Touchez l'icône crayon pour en ajouter.",
                fontSize = 15.sp
            )
        }
    }
}

@Composable
fun InfoRow(label: String, value: String) {
    if (value.isNotBlank()) {
        Column(modifier = Modifier.padding(vertical = 4.dp)) {
            Text(text = label, fontSize = 12.sp, color = Color(0xFF757575))
            Text(text = value, fontSize = 16.sp, fontWeight = FontWeight.Medium)
        }
    }
}

@Composable
fun EmergencyButton(number: String, label: String, modifier: Modifier = Modifier, onClick: () -> Unit) {
    Button(
        onClick = onClick,
        modifier = modifier,
        colors = ButtonDefaults.buttonColors(containerColor = Red, contentColor = Color.White)
    ) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Text(text = number, fontSize = 20.sp, fontWeight = FontWeight.Bold)
            Text(text = label, fontSize = 11.sp)
        }
    }
}

@Composable
fun ContactCard(contact: IceContact, onCall: () -> Unit) {
    if (!contact.isEmpty()) {
        Card(modifier = Modifier.fillMaxWidth()) {
            Row(modifier = Modifier.padding(12.dp), verticalAlignment = Alignment.CenterVertically) {
                Column(modifier = Modifier.weight(1f)) {
                    Text(text = contact.name, fontWeight = FontWeight.SemiBold, fontSize = 16.sp)
                    if (contact.relation.isNotBlank()) {
                        Text(text = contact.relation, fontSize = 13.sp, color = Color(0xFF757575))
                    }
                    Text(text = contact.phone, fontSize = 14.sp)
                }
                IconButton(onClick = onCall) {
                    Icon(Icons.Default.Call, contentDescription = "Appeler", tint = Red)
                }
            }
        }
    }
}

@Composable
fun EditScreen(
    profile: IceProfile,
    contacts: List<IceContact>,
    onCancel: () -> Unit,
    onSave: (IceProfile, List<IceContact>) -> Unit
) {
    var p by remember { mutableStateOf(profile) }
    var cs by remember { mutableStateOf(contacts.toList()) }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(16.dp)
    ) {
        Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.fillMaxWidth()) {
            Text(text = "Mes informations", fontSize = 24.sp, fontWeight = FontWeight.Bold)
            Spacer(modifier = Modifier.weight(1f))
            TextButton(onClick = onCancel) { Text("Annuler") }
        }
        Spacer(modifier = Modifier.height(8.dp))

        OutlinedTextField(value = p.fullName, onValueChange = { v -> p = p.copy(fullName = v) }, label = { Text("Nom complet") }, modifier = Modifier.fillMaxWidth())
        Spacer(modifier = Modifier.height(8.dp))
        OutlinedTextField(value = p.bloodType, onValueChange = { v -> p = p.copy(bloodType = v) }, label = { Text("Groupe sanguin (ex : A+)") }, modifier = Modifier.fillMaxWidth())
        Spacer(modifier = Modifier.height(8.dp))
        OutlinedTextField(value = p.allergies, onValueChange = { v -> p = p.copy(allergies = v) }, label = { Text("Allergies") }, modifier = Modifier.fillMaxWidth())
        Spacer(modifier = Modifier.height(8.dp))
        OutlinedTextField(value = p.medications, onValueChange = { v -> p = p.copy(medications = v) }, label = { Text("Traitements en cours") }, modifier = Modifier.fillMaxWidth())
        Spacer(modifier = Modifier.height(8.dp))
        OutlinedTextField(value = p.conditions, onValueChange = { v -> p = p.copy(conditions = v) }, label = { Text("Pathologies") }, modifier = Modifier.fillMaxWidth())
        Spacer(modifier = Modifier.height(8.dp))
        OutlinedTextField(value = p.notes, onValueChange = { v -> p = p.copy(notes = v) }, label = { Text("Remarques (donneur d'organe, directives, etc.)") }, modifier = Modifier.fillMaxWidth())

        Spacer(modifier = Modifier.height(24.dp))
        Text(text = "Contacts à prévenir", fontWeight = FontWeight.Bold, fontSize = 18.sp)
        Spacer(modifier = Modifier.height(8.dp))

        cs.forEachIndexed { index, contact ->
            Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.fillMaxWidth()) {
                Column(modifier = Modifier.weight(1f)) {
                    OutlinedTextField(value = contact.name, onValueChange = { v -> cs = replaceContact(cs, index, contact.copy(name = v)) }, label = { Text("Nom") }, modifier = Modifier.fillMaxWidth())
                    OutlinedTextField(value = contact.relation, onValueChange = { v -> cs = replaceContact(cs, index, contact.copy(relation = v)) }, label = { Text("Lien (ex : épouse)") }, modifier = Modifier.fillMaxWidth())
                    OutlinedTextField(value = contact.phone, onValueChange = { v -> cs = replaceContact(cs, index, contact.copy(phone = v)) }, label = { Text("Téléphone") }, modifier = Modifier.fillMaxWidth())
                }
                IconButton(onClick = { cs = cs.filterIndexed { i, _ -> i != index } }) {
                    Icon(Icons.Default.Delete, contentDescription = "Supprimer")
                }
            }
            Spacer(modifier = Modifier.height(8.dp))
        }

        OutlinedButton(onClick = { cs = cs + IceContact() }, modifier = Modifier.fillMaxWidth()) {
            Icon(Icons.Default.Add, contentDescription = null)
            Spacer(modifier = Modifier.width(4.dp))
            Text("Ajouter un contact")
        }
        Spacer(modifier = Modifier.height(16.dp))
        Button(
            onClick = { onSave(p, cs) },
            modifier = Modifier.fillMaxWidth(),
            colors = ButtonDefaults.buttonColors(containerColor = Red)
        ) {
            Text("Enregistrer", fontWeight = FontWeight.Bold)
        }
    }
}

private fun replaceContact(list: List<IceContact>, index: Int, contact: IceContact): List<IceContact> {
    val copy = list.toMutableList()
    copy[index] = contact
    return copy
}

private fun dial(context: Context, phone: String) {
    if (phone.isBlank()) return
    try {
        context.startActivity(Intent(Intent.ACTION_DIAL, Uri.parse("tel:" + phone)))
    } catch (e: Exception) {
        // aucune application de telephone disponible
    }
}
