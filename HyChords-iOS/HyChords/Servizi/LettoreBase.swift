import AVFoundation
import Observation

/// Riproduce la base audio inclusa nell'app per un cantico.
@Observable
final class LettoreBase: NSObject, AVAudioPlayerDelegate {
    private(set) var inRiproduzione = false
    private(set) var durata: TimeInterval = 0
    var posizione: TimeInterval = 0

    @ObservationIgnored private var lettore: AVAudioPlayer?
    @ObservationIgnored private var aggiornamento: Task<Void, Never>?

    /// Basi disponibili, per titolo del cantico. Per aggiungerne una basta copiare il file in
    /// Resources/Audio e inserirlo qui.
    nonisolated private static let basi: [String: (nome: String, tipo: String)] = [
        "Meraviglioso sei": ("base_meraviglioso_sei", "mp3"),
    ]
    /// Come nell'app React Native, gli altri cantici usano una traccia generica.
    nonisolated private static let predefinita = (nome: "base_predefinita", tipo: "wav")

    nonisolated static func haBasePropria(_ titolo: String) -> Bool { basi[titolo] != nil }

    func prepara(titolo: String) {
        guard lettore == nil else { return }
        let base = Self.basi[titolo] ?? Self.predefinita
        guard let url = Bundle.main.url(forResource: base.nome, withExtension: base.tipo),
              let nuovo = try? AVAudioPlayer(contentsOf: url) else { return }
        nuovo.delegate = self
        nuovo.prepareToPlay()
        lettore = nuovo
        durata = nuovo.duration
    }

    func riproduciOPausa() {
        guard let lettore else { return }
        if lettore.isPlaying {
            pausa()
        } else {
            inRiproduzione = true
            Task {
                await SessioneAudio.attiva()
                // Nel frattempo potrebbe essere stata premuta la pausa.
                guard inRiproduzione else { return }
                lettore.play()
                avviaAggiornamento()
            }
        }
    }

    func pausa() {
        lettore?.pause()
        inRiproduzione = false
        aggiornamento?.cancel()
    }

    func vai(a secondi: TimeInterval) {
        lettore?.currentTime = secondi
        posizione = secondi
    }

    private func avviaAggiornamento() {
        aggiornamento?.cancel()
        aggiornamento = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, let lettore = self.lettore else { return }
                self.posizione = lettore.currentTime
                // Un'interruzione (telefonata, altra app) mette in pausa il lettore senza passare da qui.
                if !lettore.isPlaying { self.inRiproduzione = false; return }
                try? await Task.sleep(for: .milliseconds(250))
            }
        }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.aggiornamento?.cancel()
            self.inRiproduzione = false
            self.posizione = 0
        }
    }
}

enum SessioneAudio {
    /// La musica si sente anche con l'interruttore silenzioso attivo.
    /// L'attivazione può richiedere tempo, quindi non avviene sul thread principale.
    @concurrent
    static func attiva() async {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
    }
}
