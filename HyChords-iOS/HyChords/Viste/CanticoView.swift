import SwiftUI

struct CanticoView: View {
    private enum Audio { case base, originale, italiana }

    @Environment(Catalogo.self) private var catalogo
    @Environment(Impostazioni.self) private var impostazioni
    @Environment(GestoreAnnunci.self) private var annunci
    @Environment(\.horizontalSizeClass) private var classeOrizzontale

    let cantico: CanticoAperto

    @State private var semitoni = 0
    @State private var semitoniSalvati = 0
    @State private var audio: Audio?
    @State private var video = LettoreYouTube()
    @State private var base = LettoreBase()

    private var ampio: Bool { classeOrizzontale == .regular }
    private var spartito: Spartito? { catalogo.spartiti[cantico.titolo] }
    private var blocchi: [Blocco] { spartito?.blocchi(per: impostazioni.strumento) ?? [] }

    var body: some View {
        ScrollView {
            contenuto
                .padding(.horizontal)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .overlay {
            if !catalogo.caricato {
                ProgressView()
            } else if spartito == nil, testoSemplice == nil {
                ContentUnavailableView("Cantico non trovato", systemImage: "music.note",
                                       description: Text("Lo spartito di questo cantico non è ancora disponibile."))
            }
        }
        .safeAreaInset(edge: .bottom) { pannelloInferiore }
        .navigationTitle(cantico.titolo)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(ampio ? .automatic : .hidden, for: .tabBar)
        .toolbar { barra }
        .sensoryFeedback(.selection, trigger: semitoni)
        .onAppear {
            semitoniSalvati = impostazioni.semitoniSalvati(per: cantico.titolo)
            semitoni = semitoniSalvati
        }
        .onDisappear {
            video.pausa()
            base.pausa()
        }
    }

    // MARK: Spartito

    private var testoSemplice: String? {
        guard let testo = catalogo.cantico(titolo: cantico.titolo)?.testo, !testo.isEmpty else { return nil }
        return testo
    }

    private var contenuto: some View {
        let zoom = CGFloat(impostazioni.zoom(ampio: ampio)) / 100
        return VStack(alignment: .leading, spacing: 4) {
            Text("\(cantico.num). \(cantico.titolo)")
                .font(.custom(Carattere.semigrassetto, size: 26 * zoom, relativeTo: .title))
                .foregroundStyle(.tint)
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, 8)
            if spartito != nil {
                ForEach(Array(blocchi.enumerated()), id: \.offset) { _, blocco in
                    if let segmenti = blocco.r {
                        RigaSpartito(segmenti: segmenti, semitoni: semitoni, dimensione: .dinamica(zoom))
                    } else {
                        Color.clear.frame(height: 20 * zoom).accessibilityHidden(true)
                    }
                }
            } else if let testoSemplice {
                Label("Accordi non ancora disponibili", systemImage: "info.circle")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text(testoSemplice)
                    .font(.custom(Carattere.normale, size: 18 * zoom, relativeTo: .body))
                    .textSelection(.enabled)
            }
        }
    }

    // MARK: Barre

    @ToolbarContentBuilder private var barra: some ToolbarContent {
        if spartito != nil {
            ToolbarItem(placement: .topBarTrailing) { menuTonalita }
                .visibilityPriority(.high)
            ToolbarItem(placement: .topBarTrailing) { menuStrumento }
                .visibilityPriority(.high)
            ToolbarItem(placement: .topBarTrailing) { menuCondividi }
        }
        ToolbarItemGroup(placement: .bottomBar) { controlliZoom }
        ToolbarSpacer(.flexible, placement: .bottomBar)
        ToolbarItem(placement: .bottomBar) { menuSuoni }
    }

    private var tonalitaCorrente: String {
        Tonalita.etichetta(originale: cantico.keyTona, semitoni: semitoni)
    }

    private var menuTonalita: some View {
        Menu {
            Picker("Tonalità", selection: $semitoni) {
                ForEach(Array(Tonalita.intervallo), id: \.self) { valore in
                    let nome = Tonalita.etichetta(originale: cantico.keyTona, semitoni: valore)
                    let spostamento = Tonalita.spostamento(valore)
                    Text(nome == spostamento ? nome : "\(nome)  (\(spostamento.lowercased()))").tag(valore)
                }
            }
            .pickerStyle(.inline)
        } label: {
            // La tonalità in uso deve essere sempre leggibile, quindi testo e non un simbolo.
            Text(tonalitaCorrente)
                .fontWeight(.semibold)
        }
        .menuOrder(.fixed)
        .accessibilityLabel("Tonalità")
        .accessibilityValue(tonalitaCorrente)
    }

    private var menuStrumento: some View {
        @Bindable var impostazioni = impostazioni
        return Menu {
            Picker("Strumento", selection: $impostazioni.strumento) {
                ForEach(Strumento.allCases) { strumento in
                    Label { Text(strumento.rawValue) } icon: { strumento.icona }
                        .tag(strumento)
                }
            }
            .pickerStyle(.inline)
        } label: {
            Label { Text("Strumento") } icon: { impostazioni.strumento.icona }
        }
        .accessibilityValue(impostazioni.strumento.rawValue)
    }

    private var foglio: Foglio {
        Foglio(num: cantico.num, titolo: cantico.titolo, blocchi: blocchi, semitoni: semitoni)
    }

    private var menuCondividi: some View {
        Menu("Condividi", systemImage: "square.and.arrow.up") {
            ShareLink(item: FoglioImmagine(foglio: foglio), preview: SharePreview(cantico.titolo)) {
                Label("Condividi immagine", systemImage: "photo")
            }
            ShareLink(item: FoglioPDF(foglio: foglio), preview: SharePreview(cantico.titolo)) {
                Label("Condividi PDF", systemImage: "doc.richtext")
            }
            Button("Stampa", systemImage: "printer") { Esportazione.stampa(foglio) }
        }
    }

    @ViewBuilder private var controlliZoom: some View {
        let zoom = impostazioni.zoom(ampio: ampio)
        Button("Riduci il testo", systemImage: "textformat.size.smaller") {
            impostazioni.cambiaZoom(ampio: ampio, direzione: -1)
        }
        .disabled(zoom <= Impostazioni.zoomMinimo)
        Button {
            impostazioni.ripristinaZoom(ampio: ampio)
        } label: {
            Text(zoom, format: .percent).monospacedDigit()
        }
        .accessibilityLabel("Dimensione del testo")
        .accessibilityValue(Text(zoom, format: .percent))
        .accessibilityHint("Ripristina la dimensione predefinita")
        Button("Ingrandisci il testo", systemImage: "textformat.size.larger") {
            impostazioni.cambiaZoom(ampio: ampio, direzione: 1)
        }
        .disabled(zoom >= Impostazioni.zoomMassimo)
    }

    private var menuSuoni: some View {
        Menu("Ascolta", systemImage: "speaker.wave.2") {
            Button(LettoreBase.haBasePropria(cantico.titolo) ? "Base" : "Base generica", systemImage: "music.note") { mostra(.base) }
            Button("Originale", systemImage: "play.rectangle") { mostra(.originale) }
                .disabled(!LettoreYouTube.idValido(cantico.idVideoYt))
            Button("Versione italiana", systemImage: "play.rectangle") { mostra(.italiana) }
                .disabled(!LettoreYouTube.idValido(cantico.idVideoYtIta))
        }
    }

    // MARK: Pannello inferiore

    @ViewBuilder private var pannelloInferiore: some View {
        VStack(alignment: .trailing, spacing: 12) {
            if semitoni != semitoniSalvati {
                Button("Salva \(tonalitaCorrente)", systemImage: "checkmark") {
                    impostazioni.salva(semitoni: semitoni, per: cantico.titolo)
                    semitoniSalvati = semitoni
                }
                .buttonStyle(.glassProminent)
                .accessibilityLabel("Salva la tonalità \(tonalitaCorrente) per questo cantico")
                .transition(.scale.combined(with: .opacity))
            }
            switch audio {
            case .base:
                PannelloBase(lettore: base, tonalita: cantico.keyTona, chiudi: chiudiAudio)
            case .originale, .italiana:
                VStack(alignment: .trailing, spacing: 8) {
                    Button("Chiudi il video", systemImage: "chevron.down", action: chiudiAudio)
                        .labelStyle(.iconOnly)
                        .buttonStyle(.glass)
                    VideoYouTube(lettore: video)
                        .frame(maxWidth: ampio ? 400 : 320)
                }
            case nil:
                EmptyView()
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.horizontal)
        .padding(.bottom, 8)
        .animation(.snappy, value: audio)
        .animation(.snappy, value: semitoni != semitoniSalvati)
    }

    private func mostra(_ scelta: Audio) {
        guard audio != scelta else { return chiudiAudio() }
        switch scelta {
        case .base:
            video.pausa()
            base.prepara(titolo: cantico.titolo)
            audio = .base
        case .originale, .italiana:
            base.pausa()
            video.pausa()
            annunci.mostraInterstitial {
                audio = scelta
                video.apri(scelta == .originale ? cantico.idVideoYt : cantico.idVideoYtIta, avvia: false)
            }
        }
    }

    private func chiudiAudio() {
        video.pausa()
        base.pausa()
        audio = nil
    }
}

/// Comandi della base audio.
private struct PannelloBase: View {
    let lettore: LettoreBase
    let tonalita: String
    let chiudi: () -> Void

    @State private var trascinamento: Double?

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                if Tonalita.etichette[tonalita] != nil {
                    Text("Tonalità della base: \(tonalita)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Chiudi", systemImage: "xmark", action: chiudi)
                    .labelStyle(.iconOnly)
                    .frame(minWidth: 44, minHeight: 32)
            }
            HStack(spacing: 12) {
                Button(lettore.inRiproduzione ? "Pausa" : "Riproduci",
                       systemImage: lettore.inRiproduzione ? "pause.fill" : "play.fill") {
                    lettore.riproduciOPausa()
                }
                .labelStyle(.iconOnly)
                .font(.title2)
                .contentTransition(.symbolEffect(.replace))
                .frame(minWidth: 44, minHeight: 44)
                Text(Tempo.testo(trascinamento ?? lettore.posizione))
                    .accessibilityHidden(true)
                Slider(value: Binding(get: { trascinamento ?? lettore.posizione }, set: { trascinamento = $0 }),
                       in: 0...max(lettore.durata, 1)) {
                    Text("Posizione nella base")
                } onEditingChanged: { inCorso in
                    guard !inCorso, let destinazione = trascinamento else { return }
                    lettore.vai(a: destinazione)
                    trascinamento = nil
                }
                .accessibilityValue(Tempo.testo(trascinamento ?? lettore.posizione))
                Text(Tempo.testo(lettore.durata))
                    .accessibilityHidden(true)
            }
            .font(.caption.monospacedDigit())
        }
        .buttonStyle(.plain)
        .padding(.horizontal)
        .padding(.vertical, 8)
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
    }
}
