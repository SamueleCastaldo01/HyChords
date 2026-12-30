import SwiftData
import SwiftUI

struct RicercaView: View {
    private enum Elenco: String, CaseIterable, Identifiable {
        case tutti = "Tutti"
        case aggiunta = "Aggiunta"
        case inni = "Inni di lode"
        var id: Self { self }
    }

    private enum Selezione: Hashable {
        case cantico(CanticoAperto)
        case inno(Inno)
    }

    @Environment(Catalogo.self) private var catalogo
    @Environment(Impostazioni.self) private var impostazioni
    @Query private var raccolte: [Raccolta]

    @State private var elenco: Elenco = .tutti
    @State private var testo = ""
    @State private var categorie: Set<Categoria> = []
    @State private var selezione: Selezione?

    private var predefinita: Raccolta? {
        raccolte.first { $0.uid == impostazioni.raccoltaPredefinita }
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selezione) {
                Section {
                    risultati
                } header: {
                    Picker("Elenco", selection: $elenco) {
                        ForEach(Elenco.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .textCase(nil)
                    .padding(.bottom, 8)
                }
            }
            .listStyle(.plain)
            .overlay { stato }
            .navigationTitle("Ricerca")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    FiltroCategorie(categorie: $categorie)
                }
                .visibilityPriority(.high)
            }
            .searchable(text: $testo, placement: .navigationBarDrawer(displayMode: .always), prompt: "Titolo, numero o testo")
            .autocorrectionDisabled()
            .scrollDismissesKeyboard(.immediately)
        } detail: {
            NavigationStack {
                switch selezione {
                case .cantico(let cantico): CanticoView(cantico: cantico).id(cantico)
                case .inno(let inno): InnoView(inno: inno).id(inno)
                case nil: ContentUnavailableView("Scegli un cantico", systemImage: "music.note.list")
                }
            }
        }
    }

    // MARK: Risultati

    private var canticiTrovati: [Cantico] {
        let chiave = Ricerca.normalizza(testo)
        return catalogo.cantici.compactMap {
            (chiave.isEmpty || $0.indice.contains(chiave)) && Ricerca.corrisponde(tipologia: $0.voce.tipologia, a: categorie) ? $0.voce : nil
        }
    }

    private var inniTrovati: [Inno] {
        let chiave = Ricerca.normalizza(testo)
        return catalogo.inni.compactMap {
            (chiave.isEmpty || $0.indice.contains(chiave)) && Ricerca.corrisponde(tipologia: $0.voce.tipologia, a: categorie) ? $0.voce : nil
        }
    }

    private var aggiuntaTrovata: [CanticoRaccolta] {
        let chiave = Ricerca.normalizza(testo)
        return (predefinita?.canticiOrdinati ?? []).filter {
            (chiave.isEmpty || Ricerca.indice($0.num, $0.titolo, $0.testo).contains(chiave))
                && Ricerca.corrisponde(tipologia: $0.tipologia, a: categorie)
        }
    }

    @ViewBuilder private var risultati: some View {
        switch elenco {
        case .tutti:
            ForEach(canticiTrovati) { cantico in
                NavigationLink(value: Selezione.cantico(CanticoAperto(cantico))) {
                    RigaCantico(num: cantico.num, titolo: cantico.titolo)
                }
            }
        case .aggiunta:
            ForEach(aggiuntaTrovata) { cantico in
                NavigationLink(value: Selezione.cantico(CanticoAperto(cantico))) {
                    RigaCantico(num: cantico.num, titolo: cantico.titolo)
                }
            }
        case .inni:
            ForEach(inniTrovati) { inno in
                NavigationLink(value: Selezione.inno(inno)) {
                    RigaCantico(num: inno.num, titolo: inno.titolo)
                }
            }
        }
    }

    @ViewBuilder private var stato: some View {
        if !catalogo.caricato {
            ProgressView()
        } else if elenco == .aggiunta, predefinita == nil {
            ContentUnavailableView("Nessuna raccolta predefinita", systemImage: "tag",
                                   description: Text("In Raccolte, tieni premuta una raccolta e scegli “Usa come predefinita” per trovarla qui."))
        } else if nessunRisultato {
            if testo.isEmpty {
                ContentUnavailableView("Nessun cantico trovato", systemImage: "music.note.list")
            } else {
                ContentUnavailableView.search(text: testo)
            }
        }
    }

    private var nessunRisultato: Bool {
        switch elenco {
        case .tutti: canticiTrovati.isEmpty
        case .aggiunta: aggiuntaTrovata.isEmpty
        case .inni: inniTrovati.isEmpty
        }
    }
}
