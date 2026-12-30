import SwiftData
import SwiftUI

/// I cantici di una raccolta.
struct RaccoltaView: View {
    private enum FoglioAperto: Identifiable {
        case aggiungi, carica
        var id: Self { self }
    }

    @Environment(\.modelContext) private var contesto
    let raccolta: Raccolta

    @State private var ricerca = ""
    @State private var categorie: Set<Categoria> = []
    @State private var foglio: FoglioAperto?
    @State private var daEliminare: CanticoRaccolta?

    private var trovati: [CanticoRaccolta] {
        let chiave = Ricerca.normalizza(ricerca)
        return raccolta.canticiOrdinati.filter {
            (chiave.isEmpty || Ricerca.indice($0.num, $0.titolo).contains(chiave))
                && Ricerca.corrisponde(tipologia: $0.tipologia, a: categorie)
        }
    }

    var body: some View {
        List {
            ForEach(trovati) { cantico in
                NavigationLink(value: CanticoAperto(cantico)) {
                    RigaCantico(num: cantico.num, titolo: cantico.titolo)
                }
                .swipeActions(allowsFullSwipe: false) { pulsanteElimina(cantico) }
                .contextMenu { pulsanteElimina(cantico) }
            }
        }
        .listStyle(.plain)
        .overlay {
            if raccolta.cantici.isEmpty {
                ContentUnavailableView {
                    Label("Raccolta vuota", systemImage: "music.note.list")
                } actions: {
                    Button("Aggiungi un cantico") { foglio = .aggiungi }
                        .buttonStyle(.borderedProminent)
                }
            } else if trovati.isEmpty {
                ContentUnavailableView("Nessun cantico trovato", systemImage: "music.note.list")
            }
        }
        .navigationTitle(raccolta.nome)
        .searchable(text: $ricerca, prompt: "Titolo o numero")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Aggiungi un cantico", systemImage: "plus") { foglio = .aggiungi }
            }
            .visibilityPriority(.high)
            ToolbarItem(placement: .topBarTrailing) { FiltroCategorie(categorie: $categorie) }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Carica online", systemImage: "icloud.and.arrow.up") { foglio = .carica }
                    .disabled(raccolta.cantici.isEmpty)
            }
        }
        .navigationDestination(for: CanticoAperto.self) { CanticoView(cantico: $0) }
        .sheet(item: $foglio) { foglio in
            switch foglio {
            case .aggiungi: AggiungiCanticoView(raccolta: raccolta)
            case .carica: CaricaRaccoltaView(raccolta: raccolta)
            }
        }
        .confirmationDialog("Rimuovere il cantico?",
                            isPresented: Binding(get: { daEliminare != nil }, set: { if !$0 { daEliminare = nil } }),
                            titleVisibility: .visible, presenting: daEliminare) { cantico in
            Button("Rimuovi “\(cantico.num). \(cantico.titolo)”", role: .destructive) {
                contesto.delete(cantico)
                try? contesto.save()
            }
        }
    }

    private func pulsanteElimina(_ cantico: CanticoRaccolta) -> some View {
        Button("Rimuovi", systemImage: "trash") { daEliminare = cantico }
            .tint(.red)
    }
}

/// Aggiunta di un cantico: numero nella raccolta e titolo scelto dal catalogo.
struct AggiungiCanticoView: View {
    @Environment(\.modelContext) private var contesto
    @Environment(\.dismiss) private var chiudi
    let raccolta: Raccolta

    @State private var numero = ""
    @State private var scelto: Cantico?
    @State private var errore: String?
    @State private var aggiunti = 0
    @FocusState private var numeroAttivo: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Numero", text: $numero)
                        .keyboardType(.numberPad)
                        .focused($numeroAttivo)
                    NavigationLink {
                        SceltaCanticoView(scelto: $scelto)
                    } label: {
                        LabeledContent("Cantico", value: scelto?.titolo ?? "Seleziona")
                    }
                } footer: {
                    if let errore {
                        Text(errore).foregroundStyle(.red)
                    } else if aggiunti > 0 {
                        Text("Cantici aggiunti: \(aggiunti)")
                    }
                }
            }
            .navigationTitle("Aggiungi un cantico")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Chiudi", systemImage: "xmark", role: .close) { chiudi() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Aggiungi", action: aggiungi)
                        .disabled(scelto == nil || Int(numero) == nil)
                }
            }
            .safeAreaInset(edge: .bottom) { BannerPubblicita() }
            .sensoryFeedback(.success, trigger: aggiunti)
            .onAppear { if scelto == nil { numeroAttivo = true } }
        }
    }

    private func aggiungi() {
        guard let scelto, Int(numero) != nil else { return }
        guard !raccolta.cantici.contains(where: { $0.titolo == scelto.titolo }) else {
            errore = "Questo cantico è già stato inserito nella raccolta."
            return
        }
        raccolta.cantici.append(CanticoRaccolta(
            num: numero, titolo: scelto.titolo, keyTona: scelto.keyTona, tipologia: scelto.tipologia,
            testo: scelto.testo, idVideoYt: scelto.idVideoYt, idVideoYtIta: scelto.idVideoYtIta
        ))
        try? contesto.save()
        errore = nil
        aggiunti += 1
        // Pronto per il cantico successivo.
        self.scelto = nil
        numero = ""
        numeroAttivo = true
    }
}

private struct SceltaCanticoView: View {
    @Environment(Catalogo.self) private var catalogo
    @Environment(\.dismiss) private var chiudi
    @Binding var scelto: Cantico?
    @State private var ricerca = ""

    private var trovati: [Cantico] {
        let chiave = Ricerca.normalizza(ricerca)
        return catalogo.cantici.map(\.voce).filter {
            chiave.isEmpty || Ricerca.normalizza($0.titolo).contains(chiave)
        }
    }

    var body: some View {
        List(trovati) { cantico in
            Button {
                scelto = cantico
                chiudi()
            } label: {
                HStack {
                    Text(cantico.titolo).foregroundStyle(.primary)
                    Spacer()
                    if cantico == scelto { Image(systemName: "checkmark").foregroundStyle(.tint) }
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(cantico == scelto ? .isSelected : [])
        }
        .overlay { if trovati.isEmpty { ContentUnavailableView.search(text: ricerca) } }
        .navigationTitle("Seleziona il cantico")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $ricerca, prompt: "Titolo")
    }
}
