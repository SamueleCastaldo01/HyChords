import Foundation
import Observation

nonisolated struct Cantico: Decodable, Hashable, Identifiable, Sendable {
    let num: String
    let titolo: String
    let keyTona: String
    let tipologia: String
    let testo: String
    let idVideoYt: String
    let idVideoYtIta: String

    var id: String { titolo }
}

nonisolated struct Inno: Decodable, Hashable, Identifiable, Sendable {
    let num: String
    let titolo: String
    let keyTona: String
    let tipologia: String
    let testo: String

    var id: String { num }

    /// Scansione dello spartito; alcuni numeri dell'innario non esistono.
    var immagine: URL? {
        guard let n = Int(num) else { return nil }
        return Bundle.main.url(forResource: "inno_" + String(format: "%03d", n), withExtension: "jpg")
    }
}

nonisolated struct Artista: Decodable, Hashable, Identifiable, Sendable {
    let nome: String
    let logo: String
    let album: [Album]
    var id: String { nome }
}

nonisolated struct Album: Decodable, Hashable, Identifiable, Sendable {
    let titolo: String
    let anno: String
    let copertina: String
    let brani: [Brano]
    var id: String { copertina }
}

nonisolated struct Brano: Decodable, Hashable, Identifiable, Sendable {
    let num: String
    let titolo: String
    let durata: String
    let linkYt: String
    let creato: String

    var id: String { num + linkYt }

    var secondi: Double {
        let parti = durata.split(separator: ":").compactMap { Double($0) }
        guard parti.count == 2 else { return 0 }
        return parti[0] * 60 + parti[1]
    }
}

/// Elemento con il testo di ricerca già normalizzato, per filtrare senza rallentare la digitazione.
nonisolated struct Indicizzato<Voce: Identifiable & Sendable>: Identifiable, Sendable where Voce.ID: Sendable {
    let voce: Voce
    let indice: String
    var id: Voce.ID { voce.id }
}

/// Contenuti inclusi nell'app: cantici, innario, album e spartiti.
@Observable
final class Catalogo {
    private(set) var cantici: [Indicizzato<Cantico>] = []
    private(set) var inni: [Indicizzato<Inno>] = []
    private(set) var artisti: [Artista] = []
    private(set) var spartiti: [String: Spartito] = [:]
    private(set) var caricato = false

    @ObservationIgnored private var perTitolo: [String: Cantico] = [:]

    func carica() async {
        guard !caricato else { return }
        let dati = await Self.leggi()
        artisti = dati.artisti
        cantici = dati.cantici
        inni = dati.inni
        spartiti = dati.spartiti
        perTitolo = Dictionary(dati.cantici.map { ($0.voce.titolo, $0.voce) }, uniquingKeysWith: { prima, _ in prima })
        caricato = true
    }

    func cantico(titolo: String) -> Cantico? { perTitolo[titolo] }

    nonisolated struct Dati: Sendable {
        let cantici: [Indicizzato<Cantico>]
        let inni: [Indicizzato<Inno>]
        let artisti: [Artista]
        let spartiti: [String: Spartito]
    }

    @concurrent
    static func leggi() async -> Dati {
        let cantici: [Cantico] = decodifica("cantici")
        let inni: [Inno] = decodifica("inni")
        return Dati(
            cantici: cantici.map { Indicizzato(voce: $0, indice: Ricerca.indice($0.num, $0.titolo, $0.testo)) },
            inni: inni.map { Indicizzato(voce: $0, indice: Ricerca.indice($0.num, $0.titolo, $0.testo)) },
            artisti: decodifica("artisti"),
            spartiti: decodifica("spartiti")
        )
    }

    /// I file fanno parte del bundle: se mancano o non sono validi è un errore di compilazione dell'app.
    nonisolated private static func decodifica<T: Decodable>(_ nome: String) -> T {
        guard let url = Bundle.main.url(forResource: nome, withExtension: "json") else {
            fatalError("Risorsa mancante: \(nome).json")
        }
        do {
            return try JSONDecoder().decode(T.self, from: Data(contentsOf: url))
        } catch {
            fatalError("Risorsa non valida: \(nome).json – \(error)")
        }
    }
}
