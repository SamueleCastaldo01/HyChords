import Foundation

/// Decide il brano successivo di un album, in ordine o casuale senza ripetizioni.
nonisolated struct CodaRiproduzione: Sendable {
    let brani: [Brano]
    private(set) var riprodotti: Set<Brano.ID> = []

    init(brani: [Brano]) { self.brani = brani }

    mutating func segna(_ brano: Brano) { riprodotti.insert(brano.id) }

    /// Restituisce `nil` alla fine dell'album.
    mutating func successivo(a corrente: Brano, casuale: Bool) -> Brano? {
        if casuale {
            guard let scelto = brani.filter({ !riprodotti.contains($0.id) }).randomElement() else {
                riprodotti = []
                return nil
            }
            return scelto
        }
        guard let indice = brani.firstIndex(of: corrente), indice + 1 < brani.count else { return nil }
        return brani[indice + 1]
    }
}
