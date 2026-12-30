import SwiftData
import SwiftUI

struct RaccolteView: View {
    private enum FoglioAperto: Identifiable {
        case scarica, codici
        var id: Self { self }
    }

    @Environment(\.modelContext) private var contesto
    @Environment(Impostazioni.self) private var impostazioni
    @Query(sort: \Raccolta.creata) private var raccolte: [Raccolta]

    @State private var selezione: Raccolta?
    @State private var ricerca = ""
    @State private var foglio: FoglioAperto?
    @State private var creazione = false
    @State private var nuovoNome = ""
    @State private var avviso: String?
    @State private var daEliminare: Raccolta?

    private var trovate: [Raccolta] {
        let chiave = Ricerca.normalizza(ricerca)
        return chiave.isEmpty ? raccolte : raccolte.filter { Ricerca.normalizza($0.nome).contains(chiave) }
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selezione) {
                Section {
                    ForEach(trovate) { raccolta in
                        NavigationLink(value: raccolta) { riga(raccolta) }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) { pulsanteElimina(raccolta) }
                            .swipeActions(edge: .leading) { pulsantePredefinita(raccolta) }
                            .contextMenu {
                                pulsantePredefinita(raccolta)
                                pulsanteElimina(raccolta)
                            }
                    }
                } footer: {
                    if !raccolte.isEmpty { VersettoSalmo().padding(.top, 24) }
                }
            }
            .overlay {
                if raccolte.isEmpty {
                    ContentUnavailableView {
                        Label("Nessuna raccolta", systemImage: "books.vertical")
                    } description: {
                        Text("Crea una raccolta per ordinare i tuoi cantici, oppure scaricane una con un codice.")
                    } actions: {
                        Button("Nuova raccolta") { creazione = true }
                            .buttonStyle(.borderedProminent)
                        Button("Scarica con un codice") { foglio = .scarica }
                    }
                } else if trovate.isEmpty {
                    ContentUnavailableView.search(text: ricerca)
                }
            }
            .navigationTitle("Raccolte")
            .searchable(text: $ricerca, prompt: "Cerca una raccolta")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Nuova raccolta", systemImage: "folder.badge.plus") { creazione = true }
                }
                .visibilityPriority(.high)
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Scarica con un codice", systemImage: "icloud.and.arrow.down") { foglio = .scarica }
                }
                ToolbarOverflowMenu {
                    Button("Codici caricati", systemImage: "number") { foglio = .codici }
                }
            }
        } detail: {
            NavigationStack {
                if let selezione {
                    RaccoltaView(raccolta: selezione).id(selezione.uid)
                } else {
                    ContentUnavailableView("Seleziona una raccolta", systemImage: "folder")
                }
            }
        }
        .sheet(item: $foglio) { foglio in
            switch foglio {
            case .scarica: ScaricaRaccoltaView { selezione = $0 }
            case .codici: CodiciCaricatiView()
            }
        }
        .alert("Nuova raccolta", isPresented: $creazione) {
            TextField("Nome della raccolta", text: $nuovoNome)
            Button("Annulla", role: .cancel) { nuovoNome = "" }
            Button("Aggiungi", action: crea)
        }
        .alert("Attenzione", isPresented: Binding(get: { avviso != nil }, set: { if !$0 { avviso = nil } }), presenting: avviso) { _ in
            Button("OK") {}
        } message: { Text($0) }
        .confirmationDialog("Eliminare la raccolta?",
                            isPresented: Binding(get: { daEliminare != nil }, set: { if !$0 { daEliminare = nil } }),
                            titleVisibility: .visible, presenting: daEliminare) { raccolta in
            Button("Elimina “\(raccolta.nome)”", role: .destructive) { elimina(raccolta) }
        } message: { _ in
            Text("Perderai tutti i cantici presenti in questa raccolta.")
        }
    }

    private func riga(_ raccolta: Raccolta) -> some View {
        let predefinita = impostazioni.raccoltaPredefinita == raccolta.uid
        return HStack {
            Label(raccolta.nome, systemImage: predefinita ? "tag.fill" : "folder")
            Spacer()
            Text(raccolta.cantici.count, format: .number)
                .foregroundStyle(.secondary)
                .accessibilityLabel("\(raccolta.cantici.count) cantici")
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(predefinita ? "Predefinita" : "")
    }

    private func pulsantePredefinita(_ raccolta: Raccolta) -> some View {
        let predefinita = impostazioni.raccoltaPredefinita == raccolta.uid
        return Button(predefinita ? "Non usare come predefinita" : "Usa come predefinita",
                      systemImage: predefinita ? "tag.slash" : "tag") {
            impostazioni.raccoltaPredefinita = predefinita ? nil : raccolta.uid
        }
        .tint(.accentColor)
    }

    private func pulsanteElimina(_ raccolta: Raccolta) -> some View {
        // Senza ruolo distruttivo la riga resta al suo posto finché l'eliminazione non è confermata.
        Button("Elimina", systemImage: "trash") { daEliminare = raccolta }
            .tint(.red)
    }

    private func crea() {
        let nome = nuovoNome.trimmingCharacters(in: .whitespacesAndNewlines)
        nuovoNome = ""
        if let errore = NomeRaccolta.errore(nome, esistenti: raccolte) {
            avviso = errore
            return
        }
        let raccolta = Raccolta(nome: nome)
        contesto.insert(raccolta)
        try? contesto.save()
        selezione = raccolta
    }

    private func elimina(_ raccolta: Raccolta) {
        if selezione == raccolta { selezione = nil }
        if impostazioni.raccoltaPredefinita == raccolta.uid { impostazioni.raccoltaPredefinita = nil }
        contesto.delete(raccolta)
        try? contesto.save()
    }
}

enum NomeRaccolta {
    /// Messaggio da mostrare se il nome non si può usare.
    static func errore(_ nome: String, esistenti: [Raccolta]) -> String? {
        if nome.isEmpty { return "Inserisci un nome per la raccolta." }
        if esistenti.contains(where: { $0.nome == nome }) { return "Questa raccolta esiste già." }
        return nil
    }
}

private struct VersettoSalmo: View {
    var body: some View {
        VStack(spacing: 2) {
            Text("Cantategli un cantico nuovo,\nsuonate bene e con gioia")
                .font(.custom(Carattere.corsivo, size: 16, relativeTo: .callout))
            Text("Salmo 33:3").font(.caption)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}
