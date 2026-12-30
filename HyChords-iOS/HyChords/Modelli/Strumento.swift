import SwiftUI

nonisolated enum Strumento: String, CaseIterable, Identifiable, Sendable {
    case piano = "Piano"
    case chitarra = "Chitarra"
    case elettrica = "Elettrica"
    case basso = "Basso"
    case batteria = "Batteria"
    case testo = "Testo"

    var id: Self { self }

    @MainActor var icona: Image {
        switch self {
        case .piano: Image(systemName: "pianokeys")
        case .chitarra: Image(systemName: "guitars")
        case .elettrica: Image(.strumentoElettrica)
        case .basso: Image(.strumentoBasso)
        case .batteria: Image(systemName: "metronome")
        case .testo: Image(systemName: "text.alignleft")
        }
    }
}
