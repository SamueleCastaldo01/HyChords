import SwiftUI

/// Ascolto di un album: elenco dei brani, avanzamento automatico e riproduzione casuale.
struct AlbumView: View {
    @Environment(GestoreAnnunci.self) private var annunci
    let artista: String
    let album: Album

    @State private var lettore = LettoreYouTube()
    @State private var coda = CodaRiproduzione(brani: [])
    @State private var corrente: Brano?
    @State private var casuale = false
    @State private var trascinamento: Double?

    private var durata: Double {
        lettore.durata > 0 ? lettore.durata : (corrente?.secondi ?? 0)
    }

    var body: some View {
        List {
            Section {
                intestazione
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            Section {
                ForEach(album.brani) { brano in
                    riga(brano)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background { SfondoMarchio() }
        .overlay(alignment: .bottom) {
            if album.brani.isEmpty {
                ContentUnavailableView("Nessun brano", systemImage: "music.note.list",
                                       description: Text("I brani di questo album non sono ancora disponibili."))
                    .containerRelativeFrame(.vertical) { altezza, _ in altezza * 0.4 }
            }
        }
        .navigationTitle(album.titolo)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarMinimizationBehavior(.onScrollDown, for: .navigationBar)
        .onAppear {
            if coda.brani.isEmpty { coda = CodaRiproduzione(brani: album.brani) }
            lettore.alTermine = successivo
        }
        .onDisappear {
            lettore.pausa()
            lettore.alTermine = nil
        }
    }

    private var intestazione: some View {
        VStack(spacing: 16) {
            Group {
                if corrente == nil {
                    Image(album.copertina)
                        .resizable()
                        .scaledToFit()
                        .clipShape(.rect(cornerRadius: 20))
                        .frame(maxWidth: 240)
                        .accessibilityHidden(true)
                } else {
                    // Le condizioni di YouTube richiedono che il video resti visibile durante l'ascolto.
                    VideoYouTube(lettore: lettore)
                        .frame(maxWidth: 560)
                }
            }
            .frame(maxWidth: .infinity)

            VStack(spacing: 4) {
                Text(corrente?.titolo ?? album.titolo)
                    .font(.custom(Carattere.semigrassetto, size: 26, relativeTo: .title))
                    .multilineTextAlignment(.center)
                Text([artista, album.anno].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if !album.brani.isEmpty { comandi }
        }
        .padding(.vertical, 8)
    }

    private var comandi: some View {
        VStack(spacing: 12) {
            if corrente != nil {
                VStack(spacing: 0) {
                    Slider(value: Binding(get: { min(trascinamento ?? lettore.tempo, durata) },
                                          set: { trascinamento = $0 }),
                           in: 0...max(durata, 1)) {
                        Text("Posizione nel brano")
                    } onEditingChanged: { inCorso in
                        guard !inCorso, let destinazione = trascinamento else { return }
                        lettore.vai(a: destinazione)
                        trascinamento = nil
                    }
                    .accessibilityValue(Tempo.testo(trascinamento ?? lettore.tempo))
                    HStack {
                        Text(Tempo.testo(trascinamento ?? lettore.tempo))
                        Spacer()
                        Text(Tempo.testo(durata))
                    }
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                }
            }

            HStack(spacing: 16) {
                Button {
                    if corrente == nil { iniziaAlbum() } else { lettore.riproduciOPausa() }
                } label: {
                    // Non è una Label: dentro una List l'icona prenderebbe lo stesso colore del pulsante.
                    HStack {
                        Image(systemName: lettore.inRiproduzione ? "pause.fill" : "play.fill")
                            .contentTransition(.symbolEffect(.replace))
                        Text(lettore.inRiproduzione ? "Pausa" : "Riproduci")
                    }
                    .frame(minWidth: 120)
                }
                .buttonStyle(.borderedProminent)

                Toggle("Casuale", systemImage: "shuffle", isOn: $casuale)
                    .toggleStyle(.button)
                    .buttonStyle(.bordered)
            }
            .controlSize(.large)
            .sensoryFeedback(.selection, trigger: casuale)
        }
    }

    private func riga(_ brano: Brano) -> some View {
        let selezionato = brano == corrente
        return Button { scegli(brano) } label: {
            HStack(spacing: 12) {
                Group {
                    if selezionato {
                        Image(systemName: "waveform")
                            .symbolEffect(.variableColor.iterative, isActive: lettore.inRiproduzione)
                            .foregroundStyle(.tint)
                    } else {
                        Text(brano.num).foregroundStyle(.secondary)
                    }
                }
                .font(.body.monospacedDigit())
                .frame(minWidth: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(brano.titolo)
                        .font(.custom(Carattere.semigrassetto, size: 18, relativeTo: .body))
                        .foregroundStyle(selezionato ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                    Text(brano.creato)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(brano.durata)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selezionato ? [.isButton, .isSelected] : .isButton)
    }

    // MARK: Riproduzione

    private func iniziaAlbum() {
        if let brano = casuale ? album.brani.randomElement() : album.brani.first { scegli(brano) }
    }

    private func scegli(_ brano: Brano) {
        lettore.pausa()
        annunci.cambioBrano {
            coda.segna(brano)
            corrente = brano
            trascinamento = nil
            lettore.apri(brano.linkYt, avvia: true)
        }
    }

    private func successivo() {
        guard let corrente, let prossimo = coda.successivo(a: corrente, casuale: casuale) else { return }
        scegli(prossimo)
    }
}

enum Tempo {
    static func testo(_ secondi: Double) -> String {
        let totale = secondi.isFinite ? max(0, Int(secondi)) : 0
        return Duration.seconds(totale).formatted(.time(pattern: .minuteSecond(padMinuteToLength: 2)))
    }
}
