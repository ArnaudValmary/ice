#!/usr/bin/env bash
# ICE (In Case of Emergency) — Script d'installation du projet Android
# À exécuter à la racine du dépôt « ice » (dans un Codespace GitHub).
# Crée tous les fichiers, fait le commit et le push, ce qui déclenche
# la compilation GitHub Actions puis la publication de l'APK en release.

set -e

#git config user.name "Arnaud Valmary"
#git config user.email "github@valmary.eu"

mkdir -p .github/workflows
mkdir -p app/src/main/java/eu/valmary/ice
mkdir -p app/src/main/res/values
mkdir -p app/src/main/res/mipmap-anydpi-v26
mkdir -p app/src/main/res/drawable

# ---------------------------------------------------------------- .gitignore
cat > .gitignore <<'EOF_GITIGNORE'
*.iml
.gradle/
build/
local.properties
.idea/
.DS_Store
captures/
.externalNativeBuild/
.cxx/
EOF_GITIGNORE

# ---------------------------------------------------------------- README.md
cat > README.md <<'EOF_README'
# ICE — In Case of Emergency

Application Android d'urgence : vos informations médicales et vos contacts à prévenir, accessibles en un seul écran.

## Fonctionnalités

- Fiche médicale : nom, groupe sanguin, allergies, traitements en cours, pathologies, remarques
- Contacts à prévenir, avec bouton d'appel direct
- Numéros d'urgence : 112 (secours UE), 15 (SAMU), 18 (Pompiers)
- Données stockées uniquement sur le téléphone, rien n'est envoyé en ligne

## Installation de l'APK

1. Ouvrir la page **Releases** de ce dépôt
2. Télécharger `ice-debug.apk` depuis la release « latest »
3. Autoriser l'installation d'applications de sources inconnues si demandé, puis installer

## Compilation automatique

À chaque poussée sur `main`, GitHub Actions compile l'APK (voir `.github/workflows/build.yml`) et le publie en release « latest ».

## Compilation locale

Ouvrir le projet dans Android Studio (Java 17, Gradle 8.9), puis Build > Build APK(s).
EOF_README

# ---------------------------------------------------------------- settings.gradle.kts
cat > settings.gradle.kts <<'EOF_SETTINGS'
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "ice"
include(":app")
EOF_SETTINGS

# ---------------------------------------------------------------- build.gradle.kts
cat > build.gradle.kts <<'EOF_ROOTBUILD'
plugins {
    id("com.android.application") version "8.5.2" apply false
    id("org.jetbrains.kotlin.android") version "1.9.24" apply false
}
EOF_ROOTBUILD

# ---------------------------------------------------------------- gradle.properties
cat > gradle.properties <<'EOF_GRADLEPROPS'
org.gradle.jvmargs=-Xmx2g -Dfile.encoding=UTF-8
android.useAndroidX=true
kotlin.code.style=official
android.nonTransitiveRClass=true
EOF_GRADLEPROPS

# ---------------------------------------------------------------- app/build.gradle.kts
cat > app/build.gradle.kts <<'EOF_APPBUILD'
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "eu.valmary.ice"
    compileSdk = 34

    defaultConfig {
        applicationId = "eu.valmary.ice"
        minSdk = 26
        targetSdk = 34
        versionCode = 1
        versionName = "1.0"
    }

    buildTypes {
        release {
            isMinifyEnabled = false
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    buildFeatures {
        compose = true
    }

    composeOptions {
        kotlinCompilerExtensionVersion = "1.5.14"
    }
}

dependencies {
    implementation("androidx.core:core-ktx:1.13.1")
    implementation("androidx.lifecycle:lifecycle-runtime-ktx:2.8.4")
    implementation("androidx.activity:activity-compose:1.9.1")
    implementation(platform("androidx.compose:compose-bom:2024.06.00"))
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.ui:ui-graphics")
    implementation("androidx.compose.ui:ui-tooling-preview")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.compose.material:material-icons-extended")
}
EOF_APPBUILD

# ---------------------------------------------------------------- app/proguard-rules.pro
cat > app/proguard-rules.pro <<'EOF_PROGUARD'
# Règles ProGuard (non utilisees en mode debug)
EOF_PROGUARD

# ---------------------------------------------------------------- AndroidManifest.xml
cat > app/src/main/AndroidManifest.xml <<'EOF_MANIFEST'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <application
        android:allowBackup="true"
        android:icon="@mipmap/ic_launcher"
        android:label="@string/app_name"
        android:supportsRtl="true"
        android:theme="@style/Theme.ICE">

        <activity
            android:name=".MainActivity"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>

</manifest>
EOF_MANIFEST

# ---------------------------------------------------------------- IceModel.kt
cat > app/src/main/java/eu/valmary/ice/IceModel.kt <<'EOF_MODEL'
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
EOF_MODEL

# ---------------------------------------------------------------- IceStore.kt
cat > app/src/main/java/eu/valmary/ice/IceStore.kt <<'EOF_STORE'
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
EOF_STORE

# ---------------------------------------------------------------- MainActivity.kt
cat > app/src/main/java/eu/valmary/ice/MainActivity.kt <<'EOF_MAIN'
package eu.valmary.ice

import android.content.Context
import android.content.Intent
import android.net.Uri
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

private val Red = Color(0xFFB71C1C)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val store = IceStore(this)
        setContent {
            IceApp(store)
        }
    }
}

@Composable
fun IceApp(store: IceStore) {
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
EOF_MAIN

# ---------------------------------------------------------------- res/values
cat > app/src/main/res/values/strings.xml <<'EOF_STRINGS'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">ICE</string>
</resources>
EOF_STRINGS

cat > app/src/main/res/values/themes.xml <<'EOF_THEMES'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="Theme.ICE" parent="android:Theme.Material.Light.NoActionBar" />
</resources>
EOF_THEMES

cat > app/src/main/res/values/colors.xml <<'EOF_COLORS'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#B71C1C</color>
</resources>
EOF_COLORS

# ---------------------------------------------------------------- icône
cat > app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml <<'EOF_ADAPTIVE'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
</adaptive-icon>
EOF_ADAPTIVE

cat > app/src/main/res/drawable/ic_launcher_foreground.xml <<'EOF_FGICON'
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path
        android:fillColor="#FFFFFF"
        android:pathData="M42,28 H66 V42 H80 V66 H66 V80 H42 V66 H28 V42 H42 Z" />
</vector>
EOF_FGICON

# ---------------------------------------------------------------- workflow GitHub Actions
cat > .github/workflows/build.yml <<'EOF_WORKFLOW'
name: Build APK

on:
  push:
    branches: [main]
  workflow_dispatch:

permissions:
  contents: write

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - name: Recuperer le code
        uses: actions/checkout@v4

      - name: Installer Java 17
        uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: '17'

      - name: Installer Gradle 8.9
        uses: gradle/actions/setup-gradle@v4
        with:
          gradle-version: '8.9'

      - name: Compilation de l'APK
        run: gradle assembleDebug --no-daemon

      - name: Preparer l'artefact
        run: |
          mkdir -p output
          cp app/build/outputs/apk/debug/app-debug.apk output/ice-debug.apk

      - name: Archiver l'APK
        uses: actions/upload-artifact@v4
        with:
          name: ice-debug-apk
          path: output/ice-debug.apk

      - name: Publier la release
        uses: ncipollo/release-action@v1
        with:
          tag: latest
          name: ICE - version courante
          artifacts: output/ice-debug.apk
          allowUpdates: true
          replacesArtifacts: true
          makeLatest: true
EOF_WORKFLOW

# ---------------------------------------------------------------- commit + push
git add -A
git commit -m "Application Android ICE (In Case of Emergency) + workflow GitHub Actions de build APK"
git push origin main

echo ""
echo "============================================================"
echo " Projet ICE poussé avec succès."
echo " La compilation GitHub Actions démarre automatiquement."
echo " Suivez-la ici : https://github.com/ArnaudValmary/ice/actions"
echo " L'APK paraîtra ici : https://github.com/ArnaudValmary/ice/releases"
echo "============================================================"