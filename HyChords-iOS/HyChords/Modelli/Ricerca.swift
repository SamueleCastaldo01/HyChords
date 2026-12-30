import Foundation

/// Categorie dei cantici: la lettera è quella usata nel campo `tipologia` dei dati.
nonisolated enum Categoria: String, CaseIterable, Identifiable, Sendable {
    case apertura = "A"
    case brevi = "B"
    case testimonianze = "T"
    case lode = "L"
    case adorazione = "P"
    case chiusura = "C"

    var id: Self { self }

    var nome: String {
        switch self {
        case .apertura: "Apertura"
        case .brevi: "Brevi"
        case .testimonianze: "Testimonianze"
        case .lode: "Di Lode"
        case .adorazione: "Adorazione"
        case .chiusura: "Chiusura"
        }
    }
}

nonisolated enum Ricerca {
    /// Ignora maiuscole, accenti, punteggiatura e spazi ripetuti.
    static func normalizza(_ testo: String) -> String {
        let piegato = testo.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "it"))
        let puliti = String(String.UnicodeScalarView(piegato.unicodeScalars.filter {
            CharacterSet.alphanumerics.contains($0) || CharacterSet.whitespacesAndNewlines.contains($0)
        }))
        return puliti.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// I campi sono separati da un a capo, così una ricerca non può corrispondere a cavallo di due campi.
    static func indice(_ campi: String...) -> String {
        campi.map(normalizza).joined(separator: "\n")
    }

    /// Un cantico deve appartenere a tutte le categorie selezionate, come nell'app React Native.
    static func corrisponde(tipologia: String, a categorie: Set<Categoria>) -> Bool {
        categorie.allSatisfy { tipologia.contains($0.rawValue) }
    }
}
