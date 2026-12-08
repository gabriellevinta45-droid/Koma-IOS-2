# Koma per iOS — cartella di build

Questa cartella contiene tutto il necessario per compilare **Koma** su iOS.
Nessuna credenziale, nessun account, nessun dato personale: solo codice sorgente e script.

Koma è un player musicale per YouTube Music, fork open source di OpenTune.
Licenza **GPL-3.0** (vedi `LICENSE`). Se distribuisci una build modificata, devi
pubblicare il sorgente.

---

## Cosa c'è dentro

```
Koma-iOS-Build/
├─ Koma/                      app SwiftUI (viste, player, CarPlay, asset, Info.plist)
├─ KomaCore/                  logica senza UI (client InnerTube, parser, libreria su disco) come Swift Package
├─ project.yml                descrizione del progetto per XcodeGen
├─ build.sh                   build da terminale su macOS
├─ codemagic.yaml             build in cloud su Codemagic (senza Mac)
├─ .github/workflows/build-ios.yml   build in cloud su GitHub Actions (senza Mac)
├─ LICENSE                    GPL-3.0
└─ README.md
```

Il file `Koma.xcodeproj` **non** è versionato: viene generato da `project.yml`
con XcodeGen. È voluto — così il progetto non si rompe quando cambiano i file.

---

## Requisiti

| Cosa | Dettaglio |
|---|---|
| Mac | macOS 13+ con **Xcode 15 o 16** (avere un Mac semplifica molto la firma) |
| XcodeGen | `brew install xcodegen` |
| iPhone | iOS 16 o superiore, per installare la build firmata |
| Apple ID | uno qualsiasi, anche gratuito (firma valida 7 giorni) |

Senza Mac si può usare uno dei due servizi cloud inclusi (Codemagic o GitHub
Actions): compilano loro, tu scarichi solo il file `.ipa`.

---

## Modo 1 — Mac con Xcode (consigliato)

```bash
cd Koma-iOS-Build
./build.sh
```

Lo script:

1. installa XcodeGen se manca;
2. genera `Koma.xcodeproj`;
3. compila in Release **senza firma**;
4. impacchetta `build/ipa/Koma.ipa`.

Poi firmi l'IPA in uno dei due modi:

**A. Con Xcode (se hai un Mac e vuoi installare sul tuo iPhone)**

```bash
open Koma.xcodeproj
```

Seleziona il target `Koma` → tab **Signing & Capabilities** → spunta
*Automatically manage signing* → scegli il tuo **Team** (il tuo Apple ID basta).
Collega l'iPhone, scegli il device nella barra in alto, premi **Run** (⌘R).
Al primo avvio: iPhone → **Impostazioni › Generali › VPN e gestione dispositivi**
→ fidati del tuo Apple ID.

**B. Con SideStore / AltStore (nessun Mac richiesto dopo la build)**

L'IPA prodotto da `build.sh` è **non firmato**: va firmato sul dispositivo.

1. Installa **SideStore** sull'iPhone: <https://sidestore.io>
2. Apri SideStore → **Settings › Signing** → accedi con il tuo Apple ID
3. Tocca **+** e scegli `build/ipa/Koma.ipa`
4. Installa, poi **Impostazioni › Generali › VPN e gestione dispositivi** → *Trust*

La firma gratuita scade dopo **7 giorni**: SideStore la rinnova in automatico
mentre è in esecuzione (o con un refresh manuale dall'app).

---

## Modo 2 — Codemagic (cloud, senza Mac)

1. Crea un account su <https://codemagic.io> e collegalo al tuo repository Git.
2. Codemagic legge `codemagic.yaml` da solo e mostra il workflow
   **"Koma iOS Build (unsigned IPA)"**.
3. Premi **Start build**, aspetta ~10-15 minuti.
4. Scarica `Koma.ipa` dagli **Artifacts**.
5. Installalo con SideStore come nel Modo 1B.

Il piano gratuito include circa 500 minuti al mese su runner macOS.

---

## Modo 3 — GitHub Actions (cloud, senza Mac)

1. Crea un repository su GitHub e carica questa cartella:

   ```bash
   git init
   git add .
   git commit -m "Koma iOS"
   git branch -M main
   git remote add origin https://github.com/TUO-UTENTE/Koma-iOS.git
   git push -u origin main
   ```

2. Vai su **Actions** → workflow **Build iOS** → **Run workflow**.
3. A build finita scarica l'artifact **Koma-unsigned-ipa** e scompattalo:
   ottieni `Koma.ipa`.
4. Installalo con SideStore come nel Modo 1B.

Su repo pubblici i minuti macOS sono gratuiti.

---

## Come è fatto il progetto

`project.yml` è la descrizione del progetto per XcodeGen. I punti che contano:

- **`sources: Koma`** — tutto il codice Swift dell'app, assets compresi.
- **`Info.plist` escluso dai sources**: viene usato tramite `INFOPLIST_FILE`,
  altrimenti finirebbe copiato nel bundle come risorsa.
- **`KomaCore` come Swift Package locale** — la logica è un pacchetto separato,
  quindi si compila una volta sola ed è testabile da solo.
- **Nessun entitlement nel target**: con un Apple ID gratuito aggiungere
  entitlement non concessi fa fallire firma e installazione.
- **Firma disattivata in build** (`CODE_SIGNING_ALLOWED=NO`): l'IPA esce non
  firmato e viene firmato sul dispositivo. Evita di dover configurare
  certificati e profili nel cloud.

### CarPlay (opzionale)

`Koma/CarPlay/CarPlaySceneDelegate.swift` è già pronto e compila, ma la schermata
CarPlay appare solo con l'entitlement `com.apple.developer.carplay-audio`, che
Apple concede **solo** con Apple Developer Program a pagamento (99 $/anno) e
dopo approvazione della richiesta.

Per attivarlo, quando avrai l'approvazione, aggiungi sotto `targets › Koma` in
`project.yml`:

```yaml
    entitlements:
      path: Koma/Koma-CarPlay.entitlements
```

Con un Apple ID gratuito **lascia tutto com'è**.

### Car Mode (senza CarPlay)

La modalità auto "normale" (attivata dal Bluetooth dell'auto, con UI grande)
non richiede entitlement: è dentro l'app.

---

## Se la build fallisce

L'errore vero è quasi sempre l'ultima riga rossa nel log, non la prima:

| Messaggio | Cosa significa |
|---|---|
| `error: cannot find 'X' in scope` | manca un file nel target, o un `import` |
| `No such module 'KomaCore'` | il pacchetto locale non è stato risolto: `File › Packages › Reset Package Caches` in Xcode |
| `Signing for "Koma" requires a development team` | stai compilando da Xcode senza team: scegli il tuo Apple ID in *Signing & Capabilities* |
| `xcodegen: command not found` | `brew install xcodegen` |
| `Decoding failed at "path": Nothing found` | un blocco YAML di `project.yml` non ha la chiave `path` (per esempio `entitlements`) |

Se il `.xcodeproj` sembra rotto, cancella `Koma.xcodeproj` e rilancia
`xcodegen generate`: si rigenera dalla descrizione.

---

## Note

- L'app non richiede account: legge il catalogo pubblico di YouTube Music.
- Alcune funzioni (download offline, sincronizzazione testi) usano rete e
  archiviazione locale dell'iPhone.
- Il nome, l'icona e l'identificativo bundle (`com.tuo.koma.ios`) sono già
  impostati: se serve un altro bundle ID, cambialo in `project.yml` e in
  `Koma/Info.plist`.
