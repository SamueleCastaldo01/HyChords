import SwiftUI

nonisolated enum Carattere {
    static let normale = "Newsreader16pt-Regular"
    static let corsivo = "Newsreader16pt-Italic"
    static let semigrassetto = "Newsreader16pt-SemiBold"
}

extension Color {
    /// Il colore dell'app preso dal catalogo: `accentColor` diventa il blu di sistema
    /// nelle viste disegnate fuori dall'interfaccia, come PDF e immagini.
    static let marchio = Color("AccentColor")
}

/// Una riga di testo con gli accordi (e l'eventuale linea melodica) sopra le sillabe.
struct RigaSpartito: View {
    enum Dimensione {
        /// Segue la dimensione del testo di sistema, moltiplicata per lo zoom.
        case dinamica(CGFloat)
        /// Per stampa e condivisione.
        case fissa(CGFloat)
    }

    let segmenti: [Segmento]
    let semitoni: Int
    let dimensione: Dimensione

    var body: some View {
        let pezzi = Impaginazione.pezzi(di: segmenti, semitoni: semitoni)
        SpartitoLayout {
            ForEach(Array(pezzi.enumerated()), id: \.offset) { indice, pezzo in
                if let accordo = pezzo.accordo {
                    Text(verbatim: accordo.testo)
                        .font(carattere(Carattere.semigrassetto, 0.76))
                        .foregroundStyle(accordo.evidenziata ? Color(.evidenza) : Color.marchio)
                        .fixedSize()
                        .layoutValue(key: Posto.self, value: .init(ruolo: .accordo, pezzo: indice, parola: pezzo.parola))
                }
                if !pezzo.melodia.isEmpty {
                    melodia(pezzo.melodia)
                        .font(carattere(Carattere.semigrassetto, 0.72))
                        .fixedSize()
                        .layoutValue(key: Posto.self, value: .init(ruolo: .melodia, pezzo: indice, parola: pezzo.parola))
                }
                // Gli spazi unificatori conservano gli allineamenti dello spartito originale.
                Text(verbatim: pezzo.testo.replacing(" ", with: "\u{00A0}"))
                    .font(carattere(pezzo.grassetto ? Carattere.semigrassetto : Carattere.normale, 1))
                    .foregroundStyle(pezzo.grassetto ? Color.marchio : Color.primary)
                    .fixedSize()
                    .layoutValue(key: Posto.self, value: .init(ruolo: .testo, pezzo: indice, parola: pezzo.parola))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(pezzi.map(\.testo).joined())
        .accessibilityValue(descrizioneAccordi(pezzi))
    }

    private func carattere(_ nome: String, _ proporzione: CGFloat) -> Font {
        switch dimensione {
        case .dinamica(let zoom): .custom(nome, size: 18 * zoom * proporzione, relativeTo: .body)
        case .fissa(let punti): .custom(nome, fixedSize: punti * proporzione)
        }
    }

    private func melodia(_ note: [Pezzo.Nota]) -> Text {
        var testo = AttributedString()
        for nota in note {
            var parte = AttributedString(nota.testo.replacing(" ", with: "\u{00A0}"))
            parte.foregroundColor = nota.evidenziata ? Color(.evidenza) : Color(.melodia)
            testo += parte
        }
        return Text(testo)
    }

    private func descrizioneAccordi(_ pezzi: [Pezzo]) -> String {
        let accordi = pezzi.compactMap(\.accordo?.testo)
        guard !accordi.isEmpty else { return "" }
        let letti = accordi.map {
            $0.replacing("#", with: " diesis").replacing("b", with: " bemolle").replacing("-", with: " minore")
        }
        return "Accordi: " + letti.joined(separator: ", ")
    }
}

nonisolated struct Posto: LayoutValueKey, Sendable {
    enum Ruolo: Sendable { case accordo, melodia, testo }
    var ruolo = Ruolo.testo
    var pezzo = 0
    var parola = 0

    static let defaultValue = Posto()
    typealias Value = Posto
}

/// Dispone le parole una dopo l'altra andando a capo quando serve. Gli accordi non occupano spazio
/// nella riga di testo, ma due accordi vicini non si sovrappongono mai.
nonisolated struct SpartitoLayout: Layout {
    private struct Elemento {
        var accordo: Int?
        var melodia: Int?
        var testo = 0
        var parola = 0
    }

    private struct Disposizione {
        var punti: [Int: CGPoint] = [:]
        var dimensione = CGSize.zero
    }

    private let distanzaAccordi: CGFloat = 5

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        disponi(subviews, larghezza: proposal.width ?? .infinity).dimensione
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let disposizione = disponi(subviews, larghezza: bounds.width)
        for (indice, punto) in disposizione.punti {
            subviews[indice].place(at: CGPoint(x: bounds.minX + punto.x, y: bounds.minY + punto.y),
                                   anchor: .topLeading, proposal: .unspecified)
        }
    }

    private func disponi(_ subviews: Subviews, larghezza: CGFloat) -> Disposizione {
        let misure = subviews.map { $0.sizeThatFits(.unspecified) }
        let parole = raggruppa(subviews)
        var disposizione = Disposizione()
        var riga: [(elemento: Elemento, x: CGFloat)] = []
        var x: CGFloat = 0
        var fineAccordo = -CGFloat.infinity
        var y: CGFloat = 0

        func prova(_ parola: [Elemento], da inizio: CGFloat, accordo fineIniziale: CGFloat)
            -> (posizioni: [CGFloat], fine: CGFloat, fineAccordo: CGFloat) {
            var x = inizio
            var fine = fineIniziale
            var posizioni: [CGFloat] = []
            for elemento in parola {
                if let accordo = elemento.accordo {
                    x = max(x, fine + distanzaAccordi)
                    fine = x + misure[accordo].width
                }
                posizioni.append(x)
                x += misure[elemento.testo].width
            }
            return (posizioni, x, fine)
        }

        func chiudiRiga() {
            let accordi = riga.compactMap { $0.elemento.accordo }.map { misure[$0].height }.max() ?? 0
            let melodia = riga.compactMap { $0.elemento.melodia }.map { misure[$0].height }.max() ?? 0
            let testo = riga.map { misure[$0.elemento.testo].height }.max() ?? 0
            // L'interlinea del carattere lascia già spazio sopra le lettere: accordi e testo si avvicinano.
            let altezzaAccordi = accordi * 0.94
            for (elemento, x) in riga {
                if let indice = elemento.accordo { disposizione.punti[indice] = CGPoint(x: x, y: y) }
                if let indice = elemento.melodia { disposizione.punti[indice] = CGPoint(x: x, y: y + altezzaAccordi) }
                disposizione.punti[elemento.testo] = CGPoint(x: x, y: y + altezzaAccordi + melodia)
            }
            disposizione.dimensione.width = max(disposizione.dimensione.width, x, fineAccordo)
            y += altezzaAccordi + melodia + testo
            riga = []
            x = 0
            fineAccordo = -.infinity
        }

        for parola in parole {
            var esito = prova(parola, da: x, accordo: fineAccordo)
            if max(esito.fine, esito.fineAccordo) > larghezza + 0.5, !riga.isEmpty {
                chiudiRiga()
                esito = prova(parola, da: 0, accordo: -.infinity)
            }
            riga += zip(parola, esito.posizioni).map { (elemento: $0, x: $1) }
            x = esito.fine
            fineAccordo = esito.fineAccordo
        }
        if !riga.isEmpty { chiudiRiga() }
        disposizione.dimensione.height = y
        return disposizione
    }

    private func raggruppa(_ subviews: Subviews) -> [[Elemento]] {
        var elementi: [Elemento] = []
        var pezzoCorrente = -1
        for (indice, vista) in subviews.enumerated() {
            let posto = vista[Posto.self]
            if posto.pezzo != pezzoCorrente {
                pezzoCorrente = posto.pezzo
                elementi.append(Elemento(parola: posto.parola))
            }
            switch posto.ruolo {
            case .accordo: elementi[elementi.count - 1].accordo = indice
            case .melodia: elementi[elementi.count - 1].melodia = indice
            case .testo: elementi[elementi.count - 1].testo = indice
            }
        }
        return elementi.reduce(into: []) { parole, elemento in
            if let ultima = parole.last?.last, ultima.parola == elemento.parola {
                parole[parole.count - 1].append(elemento)
            } else {
                parole.append([elemento])
            }
        }
    }
}
