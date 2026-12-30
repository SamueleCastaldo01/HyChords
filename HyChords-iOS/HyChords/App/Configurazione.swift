import Foundation

/// Identificativi dei servizi esterni.
nonisolated enum Configurazione {
    /// Stesso progetto Firebase dell'app React Native (raccolta Firestore "cantici").
    static let firebaseProjectID = "hychord-a8f1f"
    static let firebaseAPIKey = "AIzaSyBDlK0vH8pkvreemQeIaKmdXRqXF4KEOpc"

    /// Unità pubblicitarie AdMob per iOS.
    ///
    /// Sono gli ID di TEST di Google. L'app React Native contiene solo unità create per l'app
    /// Android, che non si possono usare su iOS: prima della pubblicazione crea le unità
    /// per l'app iOS su AdMob, inseriscile qui e aggiorna ADMOB_APP_ID in Config/HyChords.xcconfig.
    enum Annunci {
        static let interstitial = "ca-app-pub-3940256099942544/4411468910"
        static let interstitialConPremio = "ca-app-pub-3940256099942544/6978759866"
        static let banner = "ca-app-pub-3940256099942544/2435281174"
    }

    /// Annunci da guardare prima di poter caricare online una raccolta.
    static let annunciPerCaricare = 3
}
