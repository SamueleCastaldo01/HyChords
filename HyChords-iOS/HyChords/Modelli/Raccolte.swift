import Foundation
import SwiftData

@Model
final class Raccolta {
    var uid = UUID()
    var nome = ""
    var creata = Date.now
    @Relationship(deleteRule: .cascade, inverse: \CanticoRaccolta.raccolta)
    var cantici: [CanticoRaccolta] = []

    init(nome: String) { self.nome = nome }

    var canticiOrdinati: [CanticoRaccolta] {
        cantici.sorted {
            let (a, b) = (Int($0.num) ?? 0, Int($1.num) ?? 0)
            return a == b ? $0.titolo.localizedStandardCompare($1.titolo) == .orderedAscending : a < b
        }
    }
}

@Model
final class CanticoRaccolta {
    var num = ""
    var titolo = ""
    var keyTona = ""
    var tipologia = ""
    var testo = ""
    var idVideoYt = ""
    var idVideoYtIta = ""
    var raccolta: Raccolta?

    init(num: String, titolo: String, keyTona: String, tipologia: String, testo: String, idVideoYt: String, idVideoYtIta: String) {
        self.num = num
        self.titolo = titolo
        self.keyTona = keyTona
        self.tipologia = tipologia
        self.testo = testo
        self.idVideoYt = idVideoYt
        self.idVideoYtIta = idVideoYtIta
    }
}

/// Codice di una raccolta caricata online da questo dispositivo.
@Model
final class CodiceCaricato {
    var nomeRaccolta = ""
    var codice = ""
    var data = Date.now

    init(nomeRaccolta: String, codice: String) {
        self.nomeRaccolta = nomeRaccolta
        self.codice = codice
    }
}

/// Dati necessari per aprire un cantico, dal catalogo o da una raccolta.
nonisolated struct CanticoAperto: Hashable, Sendable {
    let num: String
    let titolo: String
    let keyTona: String
    let idVideoYt: String
    let idVideoYtIta: String

    init(_ cantico: Cantico) {
        num = cantico.num
        titolo = cantico.titolo
        keyTona = cantico.keyTona
        idVideoYt = cantico.idVideoYt
        idVideoYtIta = cantico.idVideoYtIta
    }

    @MainActor init(_ cantico: CanticoRaccolta) {
        num = cantico.num
        titolo = cantico.titolo
        keyTona = cantico.keyTona
        idVideoYt = cantico.idVideoYt
        idVideoYtIta = cantico.idVideoYtIta
    }
}
