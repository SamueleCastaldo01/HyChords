# HyChords per iOS

Versione nativa (SwiftUI, SwiftData, Swift 6) dell'app React Native nella cartella superiore.
Richiede Xcode 27 e iOS 27. Apri `HyChords.xcodeproj`, scegli il tuo team in *Signing & Capabilities* e avvia.

## Prima della pubblicazione

Gli annunci usano gli ID di **test** di Google: quelli nell'app React Native appartengono all'app Android.
Crea l'app iOS su AdMob, poi aggiorna:

- `ADMOB_APP_ID` in `Config/HyChords.xcconfig`
- le tre unità in `HyChords/App/Configurazione.swift`
- `SKAdNetworkItems` in `Config/Info.plist`, con l'elenco aggiornato di Google
- il messaggio di consenso GDPR nella console AdMob (*Privacy e messaggi*)

## Contenuti

| File | Origine |
| --- | --- |
| `Resources/Dati/spartiti.json` | i componenti JSX in `cantici/aggiunta` |
| `Resources/Dati/cantici.json`, `inni.json` | `dbCantici.json`, `dbInni.json` |
| `Resources/Dati/artisti.json` | `screens/home.js` e `canticiAsco` |
| `Resources/Inni/inno_NNN.jpg` | `cantici/innarioJpg`, rinominati con il numero dell'inno |

In `spartiti.json` ogni riga (`r`) contiene testo (`t`, in evidenza se `b`), accordi (`a`, con segnaposto come
`{d}/{fDiesis}`) e linee melodiche (`m`); `s` è lo spazio tra due strofe.

Per aggiungere una base audio: copia il file in `Resources/Audio` e inserisci il titolo in `LettoreBase.basi`.
