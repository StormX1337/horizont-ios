# Horizont iOS

Geänderte Version der [Fluxer-App](https://github.com/fluxerapp/flutter_client), AGPL-3.0 mit App-Store-Ausnahme.
Horizont gehört nicht zu Fluxer und wird nicht von Fluxer betreut.

## Ohne bezahlten Apple-Account (nur eigenes iPhone)

Actions → Horizont iOS → `iphone` starten, `Horizont-iPhone` herunterladen, entpacken und `Horizont.ipa` mit [Sideloadly](https://sideloadly.io) installieren.
Läuft 7 Tage, danach neu installieren. Ohne Push, Teilen-Menü und Bildschirmübertragung.

## TestFlight einrichten

1. App Store Connect → Benutzer und Zugriff → Integrationen → App Store Connect API: Team-Schlüssel mit Rolle **Admin** erstellen, `.p8` laden.
2. Privaten Signaturschlüssel erzeugen und sicher aufheben: `openssl genrsa -traditional 2048`
3. GitHub → Settings → Secrets and variables → Actions:
   `APPLE_TEAM_ID`, `APPSTORE_ISSUER_ID`, `APPSTORE_KEY_ID`, `APPSTORE_PRIVATE_KEY` (ganzer Inhalt der `.p8`), `SIGNING_KEY` (Ausgabe aus Schritt 2)
4. Actions → Horizont iOS → `setup` starten. Legt die vier App-IDs an.
5. developer.apple.com → Identifiers → App Groups: `group.eu.horizontmc.chat` anlegen und bei allen vier App-IDs unter „App Groups“ auswählen.
6. App Store Connect → Apps → neue App mit der Bundle-ID `eu.horizontmc.chat`.
7. Actions → Horizont iOS → `testflight` starten.

## Benachrichtigungen

Einen APNs-Schlüssel erstellen und auf dem Chat-Server setzen:

```
FLUXER_PUSH_APNS_ENABLED=true
FLUXER_PUSH_APNS_KEY_ID=...
FLUXER_PUSH_APNS_TEAM_ID=...
FLUXER_PUSH_APNS_PRIVATE_KEY=...
FLUXER_PUSH_APNS_APPS=[{"app_id":"stable","topic":"eu.horizontmc.chat","environment":"production"}]
FLUXER_PUSH_SERVICE_OWN_RELAY_HOSTS=chat.horizontmc.eu
```

## Neue Fluxer-Version übernehmen

Upstream mergen, dann `pip install pillow potracer` und `python3 tool/horizont/rebrand.py`, danach `flutter gen-l10n`.
