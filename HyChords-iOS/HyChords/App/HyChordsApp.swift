import SwiftData
import SwiftUI

@main
struct HyChordsApp: App {
    @State private var catalogo = Catalogo()
    @State private var impostazioni = Impostazioni()
    @State private var annunci = GestoreAnnunci()

    var body: some Scene {
        WindowGroup {
            RadiceView()
                .environment(catalogo)
                .environment(impostazioni)
                .environment(annunci)
                .task { await catalogo.carica() }
                .task { await annunci.avvia() }
        }
        .modelContainer(for: [Raccolta.self, CanticoRaccolta.self, CodiceCaricato.self])
    }
}

/// Le tre sezioni dell'app: Home, Raccolte e Ricerca.
/// `sidebarAdaptable` mostra la barra laterale quando c'è spazio (iPad, display interno di iPhone Duo).
struct RadiceView: View {
    private enum Sezione: Hashable { case home, raccolte, ricerca }
    @State private var sezione: Sezione = .home

    var body: some View {
        TabView(selection: $sezione) {
            Tab("Home", systemImage: "house", value: Sezione.home) {
                HomeView()
            }
            Tab("Raccolte", systemImage: "books.vertical", value: Sezione.raccolte) {
                RaccolteView()
            }
            // Senza il ruolo .search: con una vista a colonne nasconderebbe il campo di testo su iPhone.
            Tab("Ricerca", systemImage: "magnifyingglass", value: Sezione.ricerca) {
                RicercaView()
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .tabBarMinimizeBehavior(.onScrollDown)
    }
}
