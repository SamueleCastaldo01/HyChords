import SwiftData
import SwiftUI
import UIKit

/// Scarica una raccolta condivisa, a partire dal suo codice.
struct ScaricaRaccoltaView: View {
    @Environment(\.modelContext) private var contesto
    @Environment(\.dismiss) private var chiudi
    @Environment(GestoreAnnunci.self) private var annunci
    @Query private var raccolte: [Raccolta]

    let completata: (Raccolta) -> Void

    @State private var codice = ""
    @State private var nome = ""
    @State private var inCorso = false
    @State private var errore: String?

    private var codicePulito: String { codice.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
    private var nomePulito: String { nome.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Codice", text: $codice)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .monospaced()
                    TextField("Nome della nuova raccolta", text: $nome)
                } footer: {
                    if let errore {
                        Text(errore).foregroundStyle(.red)
                    } else {
                        Text("Inserisci il codice ricevuto da chi ha condiviso la raccolta.")
                    }
                }
            }
            .disabled(inCorso)
            .navigationTitle("Scarica una raccolta")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(inCorso)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Chiudi", systemImage: "xmark", role: .close) { chiudi() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if inCorso {
                        ProgressView()
                    } else {
                        Button("Scarica") { Task { await scarica() } }
                            .disabled(codicePulito.isEmpty || nomePulito.isEmpty)
                    }
                }
            }
            .safeAreaInset(edge: .bottom) { BannerPubblicita() }
        }
    }

    private func scarica() async {
        if let problema = NomeRaccolta.errore(nomePulito, esistenti: raccolte) {
            errore = problema
            return
        }
        inCorso = true
        errore = nil
        defer { inCorso = false }
        do {
            let remoti = try await ServizioRaccolte().scarica(codice: codicePulito)
            let raccolta = Raccolta(nome: nomePulito)
            contesto.insert(raccolta)
            raccolta.cantici = remoti.map {
                CanticoRaccolta(num: $0.num, titolo: $0.titolo, keyTona: $0.tona, tipologia: $0.tipologia,
                                testo: $0.testo, idVideoYt: $0.idVideoYt, idVideoYtIta: $0.idVideoYtIta)
            }
            try contesto.save()
            annunci.mostraPremio(valePerCaricare: false) {
                completata(raccolta)
                chiudi()
            }
        } catch {
            errore = error.localizedDescription
        }
    }
}

/// Carica una raccolta online e mostra il codice da condividere.
struct CaricaRaccoltaView: View {
    @Environment(\.modelContext) private var contesto
    @Environment(\.dismiss) private var chiudi
    @Environment(GestoreAnnunci.self) private var annunci
    let raccolta: Raccolta

    @State private var inCorso = false
    @State private var errore: String?
    @State private var codice: String?

    private var annunciMancanti: Int { max(0, Configurazione.annunciPerCaricare - annunci.premiOttenuti) }

    var body: some View {
        NavigationStack {
            Form {
                if let codice {
                    sezioneCodice(codice)
                } else {
                    sezioneCaricamento
                }
            }
            .navigationTitle(codice == nil ? "Carica online" : "Raccolta caricata")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(inCorso)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Chiudi", systemImage: "xmark", role: .close) { chiudi() }
                }
            }
            .safeAreaInset(edge: .bottom) { BannerPubblicita() }
            .task { await annunci.caricaPremio() }
        }
    }

    private var sezioneCaricamento: some View {
        Section {
            LabeledContent("Raccolta", value: raccolta.nome)
            LabeledContent("Cantici", value: raccolta.cantici.count, format: .number)
            if annunciMancanti > 0 {
                if annunci.premioDisponibile {
                    Button("Guarda un annuncio (ne mancano \(annunciMancanti))", systemImage: "play.rectangle") {
                        annunci.mostraPremio(valePerCaricare: true)
                    }
                } else if annunci.caricamentoPremio {
                    HStack {
                        Text("Caricamento dell'annuncio…")
                        Spacer()
                        ProgressView()
                    }
                } else {
                    Button("Annuncio non disponibile. Riprova", systemImage: "arrow.clockwise") {
                        Task { await annunci.caricaPremio() }
                    }
                }
            } else {
                Button { Task { await carica() } } label: {
                    HStack {
                        Label("Carica", systemImage: "icloud.and.arrow.up")
                        Spacer()
                        if inCorso { ProgressView() }
                    }
                }
                .disabled(inCorso)
            }
        } footer: {
            if let errore {
                Text(errore).foregroundStyle(.red)
            } else {
                Text("Guarda \(Configurazione.annunciPerCaricare) annunci per caricare la raccolta. Riceverai un codice: chi lo inserisce può scaricarne una copia.")
            }
        }
    }

    private func sezioneCodice(_ codice: String) -> some View {
        Section {
            Text(codice)
                .font(.title.monospaced().bold())
                .frame(maxWidth: .infinity)
                .textSelection(.enabled)
                .speechSpellsOutCharacters()
            ShareLink(item: codice, subject: Text("Codice della raccolta \(raccolta.nome)")) {
                Label("Condividi", systemImage: "square.and.arrow.up")
            }
            PulsanteCopia(testo: codice)
        } footer: {
            Text("Condividi questo codice per condividere la raccolta. Lo ritrovi in “Codici caricati”.")
        }
    }

    private func carica() async {
        inCorso = true
        errore = nil
        defer { inCorso = false }
        let cantici = raccolta.canticiOrdinati.map {
            CanticoRemoto(titolo: $0.titolo, num: $0.num, tona: $0.keyTona, tipologia: $0.tipologia,
                          testo: $0.testo, idVideoYt: $0.idVideoYt, idVideoYtIta: $0.idVideoYtIta)
        }
        do {
            let nuovo = try await ServizioRaccolte().carica(cantici, nomeRaccolta: raccolta.nome)
            contesto.insert(CodiceCaricato(nomeRaccolta: raccolta.nome, codice: nuovo))
            try? contesto.save()
            annunci.azzeraPremi()
            codice = nuovo
        } catch {
            errore = error.localizedDescription
        }
    }
}

/// Gli ultimi 20 codici caricati da questo dispositivo.
struct CodiciCaricatiView: View {
    @Environment(\.dismiss) private var chiudi
    @Query(Self.recenti) private var codici: [CodiceCaricato]

    private static var recenti: FetchDescriptor<CodiceCaricato> {
        var descrizione = FetchDescriptor<CodiceCaricato>(sortBy: [SortDescriptor(\.data, order: .reverse)])
        descrizione.fetchLimit = 20
        return descrizione
    }

    var body: some View {
        NavigationStack {
            List(codici) { elemento in
                HStack {
                    VStack(alignment: .leading) {
                        Text(elemento.nomeRaccolta)
                        Text(elemento.codice)
                            .font(.callout.monospaced())
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                    Spacer()
                    PulsanteCopia(testo: elemento.codice)
                        .labelStyle(.iconOnly)
                        .buttonStyle(.borderless)
                }
            }
            .overlay {
                if codici.isEmpty {
                    ContentUnavailableView("Nessun codice", systemImage: "number",
                                           description: Text("Qui trovi i codici delle raccolte che carichi online."))
                }
            }
            .navigationTitle("Codici caricati")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Chiudi", systemImage: "xmark", role: .close) { chiudi() }
                }
            }
        }
    }
}

private struct PulsanteCopia: View {
    let testo: String
    @State private var copiato = 0

    var body: some View {
        Button(copiato > 0 ? "Copiato" : "Copia", systemImage: copiato > 0 ? "checkmark" : "doc.on.doc") {
            UIPasteboard.general.string = testo
            copiato += 1
        }
        .contentTransition(.symbolEffect(.replace))
        .sensoryFeedback(.success, trigger: copiato)
    }
}
