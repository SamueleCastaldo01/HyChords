import Foundation
import Observation

/// Preferenze locali (equivalente di AsyncStorage nell'app React Native).
@Observable
final class Impostazioni {
    static let zoomMinimo = 70
    static let zoomMassimo = 170
    static let passoZoom = 10
    static let zoomPredefinitoCompatto = 100
    static let zoomPredefinitoAmpio = 110

    @ObservationIgnored private let archivio: UserDefaults

    /// Lo strumento scelto resta valido per tutti i cantici.
    var strumento: Strumento {
        didSet { archivio.set(strumento.rawValue, forKey: "strumento") }
    }
    private(set) var zoomCompatto: Int {
        didSet { archivio.set(zoomCompatto, forKey: "zoom.compatto") }
    }
    private(set) var zoomAmpio: Int {
        didSet { archivio.set(zoomAmpio, forKey: "zoom.ampio") }
    }
    /// Raccolta mostrata in "Aggiunta" nella Ricerca.
    var raccoltaPredefinita: UUID? {
        didSet { archivio.set(raccoltaPredefinita?.uuidString, forKey: "raccoltaPredefinita") }
    }

    init(archivio: UserDefaults = .standard) {
        self.archivio = archivio
        strumento = archivio.string(forKey: "strumento").flatMap { Strumento(rawValue: $0) } ?? .piano
        zoomCompatto = Self.zoomValido(archivio.object(forKey: "zoom.compatto"), oppure: Self.zoomPredefinitoCompatto)
        zoomAmpio = Self.zoomValido(archivio.object(forKey: "zoom.ampio"), oppure: Self.zoomPredefinitoAmpio)
        raccoltaPredefinita = archivio.string(forKey: "raccoltaPredefinita").flatMap { UUID(uuidString: $0) }
    }

    private static func zoomValido(_ valore: Any?, oppure predefinito: Int) -> Int {
        guard let n = valore as? Int, (zoomMinimo...zoomMassimo).contains(n) else { return predefinito }
        return n
    }

    // MARK: Zoom: un valore per il display compatto e uno per quello ampio

    func zoom(ampio: Bool) -> Int { ampio ? zoomAmpio : zoomCompatto }

    func cambiaZoom(ampio: Bool, direzione: Int) {
        imposta(zoom(ampio: ampio) + direzione * Self.passoZoom, ampio: ampio)
    }

    func ripristinaZoom(ampio: Bool) {
        imposta(ampio ? Self.zoomPredefinitoAmpio : Self.zoomPredefinitoCompatto, ampio: ampio)
    }

    private func imposta(_ valore: Int, ampio: Bool) {
        let limitato = min(max(valore, Self.zoomMinimo), Self.zoomMassimo)
        if ampio { zoomAmpio = limitato } else { zoomCompatto = limitato }
    }

    // MARK: Tonalità salvata per ogni cantico

    func semitoniSalvati(per titolo: String) -> Int {
        let n = archivio.integer(forKey: "tonalita.\(titolo)")
        return Tonalita.intervallo.contains(n) ? n : 0
    }

    func salva(semitoni: Int, per titolo: String) {
        archivio.set(semitoni, forKey: "tonalita.\(titolo)")
    }
}
