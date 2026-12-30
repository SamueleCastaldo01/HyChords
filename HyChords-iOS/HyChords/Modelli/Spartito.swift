import Foundation

/// Spartito testuale generato dai componenti JSX di `cantici/aggiunta`.
/// Gli accordi contengono segnaposto (`{d}/{fDiesis}`) sostituiti dalla nota nella tonalità scelta.
nonisolated struct Spartito: Decodable, Sendable {
    let accordi: [Blocco]
    /// Presente solo se la chitarra elettrica ha una parte propria.
    let elettrica: [Blocco]?
    let testo: [Blocco]

    func blocchi(per strumento: Strumento) -> [Blocco] {
        switch strumento {
        case .testo: testo
        case .elettrica: elettrica ?? accordi
        case .piano, .chitarra, .basso, .batteria: accordi
        }
    }
}

/// Una riga dello spartito oppure, se `r` è assente, lo spazio tra due strofe.
nonisolated struct Blocco: Decodable, Hashable, Sendable {
    let r: [Segmento]?
}

nonisolated struct Segmento: Decodable, Hashable, Sendable {
    /// Testo cantato.
    let t: String?
    /// Testo in evidenza ("Coro:", "bis", …).
    let b: Bool?
    /// Accordo.
    let a: String?
    /// Colore dell'accordo, se diverso dal normale.
    let c: String?
    /// Linea melodica: coppie [testo, colore].
    let m: [[String]]?
}

/// Parte di una parola, con ciò che va scritto sopra la prima lettera.
nonisolated struct Pezzo: Hashable, Sendable {
    struct Nota: Hashable, Sendable {
        let testo: String
        let evidenziata: Bool
    }

    var testo = ""
    var grassetto = false
    var accordo: Nota?
    var melodia: [Nota] = []
    /// I pezzi della stessa parola non vengono mai separati andando a capo.
    var parola = 0
}

nonisolated enum Impaginazione {
    private static let arancione = "#D84B20"

    static func pezzi(di segmenti: [Segmento], semitoni: Int) -> [Pezzo] {
        var risultato: [Pezzo] = []
        var inAttesa = Pezzo()
        var parola = 0

        func chiudi(testo: String, grassetto: Bool) {
            inAttesa.testo = testo
            inAttesa.grassetto = grassetto
            inAttesa.parola = parola
            risultato.append(inAttesa)
            inAttesa = Pezzo()
        }

        for segmento in segmenti {
            if let accordo = segmento.a {
                if inAttesa.accordo != nil { chiudi(testo: "", grassetto: false) }
                inAttesa.accordo = .init(testo: Tonalita.trasponi(accordo, di: semitoni),
                                         evidenziata: segmento.c == arancione)
            } else if let melodia = segmento.m {
                inAttesa.melodia += melodia.compactMap { coppia in
                    guard let testo = coppia.first else { return nil }
                    return .init(testo: Tonalita.trasponi(testo, di: semitoni),
                                 evidenziata: coppia.last == arancione)
                }
            } else if let testo = segmento.t {
                for porzione in dividi(testo) {
                    chiudi(testo: porzione, grassetto: segmento.b ?? false)
                    if porzione.last?.isWhitespace == true { parola += 1 }
                }
            }
        }
        if inAttesa.accordo != nil || !inAttesa.melodia.isEmpty {
            chiudi(testo: "", grassetto: false)
        }
        return risultato
    }

    /// Divide dopo ogni gruppo di spazi, conservandoli: "Te siamo " → ["Te ", "siamo "].
    static func dividi(_ testo: String) -> [String] {
        var porzioni: [String] = []
        var corrente = ""
        for carattere in testo {
            if !carattere.isWhitespace, corrente.last?.isWhitespace == true {
                porzioni.append(corrente)
                corrente = ""
            }
            corrente.append(carattere)
        }
        if !corrente.isEmpty { porzioni.append(corrente) }
        return porzioni
    }
}
