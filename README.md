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
