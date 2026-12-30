import Foundation
import Testing
@testable import HyChords

struct TonalitaTests {
    private static let gradi = ["DO": 0, "RE": 2, "MI": 4, "FA": 5, "SOL": 7, "LA": 9, "SI": 11]

    /// Altezza della nota (0–11), per confrontare grafie diverse dello stesso suono.
    private func altezza(_ nota: String) throws -> Int {
        let radice = nota.replacing(/[#b\-]/, with: "")
        let grado = try #require(Self.gradi[radice])
        return (grado + (nota.contains("#") ? 1 : 0) - (nota.contains("b") ? 1 : 0) + 12) % 12
    }

    @Test(arguments: Array(Tonalita.intervallo))
    func ogniNotaSiSpostaDelNumeroGiustoDiSemitoni(semitoni: Int) throws {
        for segnaposto in Tonalita.segnaposto {
            let originale = try altezza(Tonalita.trasponi("{\(segnaposto)}", di: 0))
            let trasposta = try altezza(Tonalita.trasponi("{\(segnaposto)}", di: semitoni))
            #expect(trasposta == (originale + semitoni + 12) % 12, "\(segnaposto) di \(semitoni)")
        }
    }

    @Test func leEtichetteDelMenuCorrispondonoAlloSpostamento() throws {
        for (tonalita, nomi) in Tonalita.etichette {
            #expect(nomi.count == 13)
            for (indice, nome) in nomi.enumerated() {
                #expect(try altezza(nome) == (altezza(tonalita) + indice - 6 + 12) % 12, "\(tonalita) → \(nome)")
                #expect(nome.hasSuffix("-") == tonalita.hasSuffix("-"))
            }
        }
    }

    @Test func traspone() {
        #expect(Tonalita.trasponi("{a}/{cDiesis}-", di: 0) == "LA/DO#-")
        #expect(Tonalita.trasponi("{g}- {a}7", di: 2) == "LA- SI7")
        #expect(Tonalita.trasponi("x4", di: 2) == "x4")
        #expect(Tonalita.etichetta(originale: "RE-", semitoni: 2) == "MI-")
        #expect(Tonalita.etichetta(originale: "d", semitoni: 3) == "+1½ toni")
    }
}

struct RicercaTests {
    @Test func ignoraAccentiMaiuscoleEPunteggiatura() {
        let indice = Ricerca.indice("6", "Lode all'Agnello", "Risuscitò dai morti")
        for chiave in ["LODE ALLAGNELLO", "all'agnello", "risuscito", "6"] {
            #expect(indice.contains(Ricerca.normalizza(chiave)), "\(chiave)")
        }
        #expect(!indice.contains(Ricerca.normalizza("agnello risuscito")))
    }

    @Test func leCategorieSiCombinano() {
        #expect(Ricerca.corrisponde(tipologia: "ALT", a: [.apertura, .lode]))
        #expect(!Ricerca.corrisponde(tipologia: "L", a: [.apertura, .lode]))
        #expect(Ricerca.corrisponde(tipologia: "", a: []))
    }
}

struct ImpaginazioneTests {
    @Test func laParolaNonSiSpezzaSuUnAccordo() throws {
        let json = #"[{"t":"siamo invinc"},{"a":"{a}/{cDiesis}-"},{"t":"ibili "},{"a":"{d}-"}]"#
        let segmenti = try JSONDecoder().decode([Segmento].self, from: Data(json.utf8))
        let pezzi = Impaginazione.pezzi(di: segmenti, semitoni: 0)
        #expect(pezzi.map(\.testo) == ["siamo ", "invinc", "ibili ", ""])
        #expect(pezzi[1].parola == pezzi[2].parola)
        #expect(pezzi[2].accordo?.testo == "LA/DO#-")
        #expect(pezzi[3].accordo?.testo == "RE-")
    }
}

struct CodaTests {
    private let brani = (1...4).map { Brano(num: "\($0)", titolo: "", durata: "4:30", linkYt: "v\($0)", creato: "") }

    @Test func inOrdineSiFermaAllUltimo() {
        var coda = CodaRiproduzione(brani: brani)
        #expect(coda.successivo(a: brani[0], casuale: false) == brani[1])
        #expect(coda.successivo(a: brani[3], casuale: false) == nil)
        #expect(brani[0].secondi == 270)
    }

    @Test func casualeNonRipeteIBrani() {
        var coda = CodaRiproduzione(brani: brani)
        var ascoltati = [brani[2]]
        coda.segna(brani[2])
        while let prossimo = coda.successivo(a: ascoltati.last!, casuale: true) {
            coda.segna(prossimo)
            ascoltati.append(prossimo)
        }
        #expect(ascoltati.count == 4)
        #expect(Set(ascoltati) == Set(brani))
    }
}

struct ServizioRaccolteTests {
    @Test func leggeLaRispostaDiFirestore() throws {
        let json = """
        [{"document":{"name":"x","fields":{"titolo":{"stringValue":"Insieme a te"},"num":{"stringValue":"12"},
        "tona":{"stringValue":"RE-"},"testo":{"nullValue":null}}},"readTime":"2026-01-01T00:00:00Z"}]
        """
        let cantici = try ServizioRaccolte.leggiRisposta(Data(json.utf8))
        #expect(cantici.count == 1)
        #expect(cantici.first?.titolo == "Insieme a te")
        #expect(cantici.first?.testo == "")
        // Un codice inesistente produce una risposta senza documenti.
        #expect(try ServizioRaccolte.leggiRisposta(Data(#"[{"readTime":"2026-01-01T00:00:00Z"}]"#.utf8)).isEmpty)
    }

    @Test func ilCodiceHaOttoCaratteri() {
        #expect(ServizioRaccolte.nuovoCodice().wholeMatch(of: /[0-9a-f]{8}/) != nil)
    }
}

/// I contenuti convertiti dall'app React Native ci sono tutti.
struct CatalogoTests {
    @Test func contenutiCompleti() async {
        let dati = await Catalogo.leggi()
        #expect(dati.cantici.count == 463)
        #expect(dati.inni.count == 699)
        #expect(dati.spartiti.count == 248)
        #expect(dati.artisti.count == 10)
        #expect(dati.inni.filter { $0.voce.immagine != nil }.count == 672)
    }

    @Test func ogniAccordoSiPuoTrasporre() async {
        for spartito in await Catalogo.leggi().spartiti.values {
            for segmento in (spartito.accordi + (spartito.elettrica ?? [])).flatMap({ $0.r ?? [] }) {
                guard let accordo = segmento.a else { continue }
                #expect(!Tonalita.trasponi(accordo, di: 3).contains("{"))
            }
        }
    }
}
