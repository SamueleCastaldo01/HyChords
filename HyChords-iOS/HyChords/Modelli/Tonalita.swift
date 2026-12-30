import Foundation

/// Trasposizione degli accordi, in notazione latina.
///
/// Le grafie (diesis o bemolle) sono quelle scelte nell'app React Native.
/// Rispetto all'originale sono corretti due accordi a +1½ toni (SIb e SI) e due etichette del menu.
nonisolated enum Tonalita {
    /// Da −3 a +3 toni, a passi di un semitono.
    static let intervallo = -6...6

    static let segnaposto = "c cDiesis dBemolle d dDiesis eBemolle e f fDiesis gBemolle g gDiesis aBemolle a aDiesis bBemolle b".split(separator: " ").map(String.init)

    /// Note nell'ordine di `segnaposto`, una riga per ogni trasposizione da −6 a +6 semitoni.
    static let note: [[String]] = [
        "FA# SOL SOL LAb LA LA SIb SI DO DO DO# RE RE MIb MI MI FA",
        "SOL SOL# LAb LA LA# SIb SI DO DO# REb RE RE# MIb MI FA FA FA#",
        "LAb LA LA SIb SI SI DO DO# RE RE MIb MI MI FA FA# SOLb SOL",
        "LA SIb SIb SI DO DO DO# RE RE# MIb MI FA FA FA# SOL SOL LAb",
        "SIb SI SI DO DO# REb RE MIb MI MI FA FA# SOLb SOL SOL# LAb LA",
        "SI DO DO DO# RE RE MIb MI FA FA FA# SOL SOL LAb LA LA SIb",
        "DO DO# REb RE RE# MIb MI FA FA# SOLb SOL SOL# LAb LA LA# SIb SI",
        "DO# RE RE MIb MI MI FA FA# SOL SOL LAb LA LA SIb SI SI DO",
        "RE RE# MIb MI FA FA FA# SOL SOL# LAb LA LA# SIb SI DO DO DO#",
        "MIb MI MI FA FA# FA# SOL LAb LA LA SIb SI SI DO DO# DO# RE",
        "MI FA FA FA# SOL SOL LAb LA LA# SIb SI DO DO DO# RE RE MIb",
        "FA FA# SOLb SOL SOL# LAb LA SIb SI SI DO DO# REb RE RE# MIb MI",
        "FA# SOL SOL LAb LA LA SIb SI DO DO DO# RE RE MIb MI MI FA",
    ].map { (riga: String) in riga.split(separator: " ").map(String.init) }

    /// Nome della tonalità risultante, per ogni tonalità originale, da −6 a +6 semitoni.
    static let etichette: [String: [String]] = [
        "REb": "SOL LAb LA SIb SI DO REb RE MIb MI FA SOLb SOL",
        "RE": "SOL# LA LA# SI DO DO# RE RE# MI FA FA# SOL SOL#",
        "RE#": "LA LA# SI DO DO# RE RE# MI FA FA# SOL SOL# LA",
        "MIb": "LA LA# SI DO DO# RE MIb MI FA FA# SOL SOL# LA",
        "MI": "SIb SI DO REb RE MIb MI FA SOLb SOL LAb LA SIb",
        "FA": "SI DO DO# RE MIb MI FA FA# SOL SOL# LA LA# SI",
        "FA#": "DO DO# RE MIb MI FA FA# SOL LAb LA SIb SI DO",
        "SOLb": "DO REb RE MIb MI FA SOLb SOL LAb LA SIb SI DO",
        "SOL": "DO# RE MIb MI FA FA# SOL LAb LA SIb SI DO DO#",
        "SOL#": "RE RE# MI FA FA# SOL SOL# LA LA# SI DO DO# RE",
        "LAb": "RE MIb MI FA FA# SOL LAb LA SIb SI DO DO# RE",
        "LA": "MIb MI FA SOLb SOL LAb LA SIb SI DO DO# RE MIb",
        "LA#": "MI FA FA# SOL SOL# LA LA# SI DO DO# RE RE# MI",
        "SIb": "MI FA SOLb SOL LAb LA SIb SI DO REb RE MIb MI",
        "SI": "FA FA# SOL LAb LA SIb SI DO DO# RE MIb MI FA",
        "DO": "FA# SOL LAb LA SIb SI DO DO# RE MIb MI FA FA#",
        "DO#": "SOL LAb LA SIb SI DO DO# RE MIb MI FA FA# SOL",
        "REb-": "SOL- LAb- LA- SIb- SI- DO- REb- RE- MIb- MI- FA- SOLb- SOL-",
        "RE-": "SOL#- LA- LA#- SI- DO- DO#- RE- RE#- MI- FA- FA#- SOL- SOL#-",
        "RE#-": "LA- LA#- SI- DO- DO#- RE- RE#- MI- FA- FA#- SOL- SOL#- LA-",
        "MIb-": "LA- LA#- SI- DO- DO#- RE- MIb- MI- FA- FA#- SOL- SOL#- LA-",
        "MI-": "SIb- SI- DO- REb- RE- MIb- MI- FA- SOLb- SOL- LAb- LA- SIb-",
        "FA-": "SI- DO- DO#- RE- MIb- MI- FA- FA#- SOL- SOL#- LA- LA#- SI-",
        "FA#-": "DO- DO#- RE- MIb- MI- FA- FA#- SOL- LAb- LA- SIb- SI- DO-",
        "SOLb-": "DO- REb- RE- MIb- MI- FA- SOLb- SOL- LAb- LA- SIb- SI- DO-",
        "SOL-": "DO#- RE- MIb- MI- FA- FA#- SOL- LAb- LA- SIb- SI- DO- DO#-",
        "SOL#-": "RE- RE#- MI- FA- FA#- SOL- SOL#- LA- LA#- SI- DO- DO#- RE-",
        "LAb-": "RE- MIb- MI- FA- FA#- SOL- LAb- LA- SIb- SI- DO- DO#- RE-",
        "LA-": "MIb- MI- FA- SOLb- SOL- LAb- LA- SIb- SI- DO- DO#- RE- MIb-",
        "LA#-": "MI- FA- FA#- SOL- SOL#- LA- LA#- SI- DO- DO#- RE- RE#- MI-",
        "SIb-": "MI- FA- SOLb- SOL- LAb- LA- SIb- SI- DO- REb- RE- MIb- MI-",
        "SI-": "FA- FA#- SOL- LAb- LA- SIb- SI- DO- DO#- RE- MIb- MI- FA-",
        "DO-": "FA#- SOL- LAb- LA- SIb- SI- DO- DO#- RE- MIb- MI- FA- FA#-",
        "DO#-": "SOL- LAb- LA- SIb- SI- DO- DO#- RE- MIb- MI- FA- FA#- SOL-",
    ].mapValues { (riga: String) in riga.split(separator: " ").map(String.init) }

    private static let sostituzioni: [[String: String]] = note.map {
        Dictionary(uniqueKeysWithValues: zip(segnaposto, $0))
    }

    /// Sostituisce i segnaposto (`{d}-/{fDiesis}`) con le note trasposte.
    static func trasponi(_ accordo: String, di semitoni: Int) -> String {
        guard accordo.contains("{"), intervallo.contains(semitoni) else { return accordo }
        let mappa = sostituzioni[semitoni - intervallo.lowerBound]
        var risultato = ""
        var resto = accordo[...]
        while let inizio = resto.firstIndex(of: "{"), let fine = resto[inizio...].firstIndex(of: "}") {
            risultato += resto[..<inizio]
            risultato += mappa[String(resto[resto.index(after: inizio)..<fine])] ?? ""
            resto = resto[resto.index(after: fine)...]
        }
        return risultato + resto
    }

    /// Alcuni cantici non hanno ancora una tonalità nei dati: in quel caso si mostra lo spostamento in toni.
    static func etichetta(originale: String, semitoni: Int) -> String {
        if let nomi = etichette[originale], intervallo.contains(semitoni) {
            return nomi[semitoni - intervallo.lowerBound]
        }
        return semitoni == 0 ? "Originale" : spostamento(semitoni)
    }

    static func spostamento(_ semitoni: Int) -> String {
        guard semitoni != 0 else { return "Originale" }
        let interi = abs(semitoni) / 2
        let numero = (interi == 0 ? "" : "\(interi)") + (abs(semitoni) % 2 == 1 ? "½" : "")
        return (semitoni < 0 ? "−" : "+") + numero + (abs(semitoni) <= 2 ? " tono" : " toni")
    }
}
