import SwiftUI

struct HomeView: View {
    @Environment(Catalogo.self) private var catalogo
    @Environment(GestoreAnnunci.self) private var annunci
    @Namespace private var transizione

    private struct Destinazione: Hashable {
        let artista: String
        let album: Album
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 32) {
                    ForEach(catalogo.artisti) { artista in
                        sezione(artista)
                    }
                }
                .padding(.vertical)
            }
            .background { SfondoMarchio() }
            .overlay { if !catalogo.caricato { ProgressView() } }
            .navigationTitle("HyChords")
            .toolbar {
                if annunci.opzioniPrivacyRichieste {
                    ToolbarOverflowMenu {
                        Button("Privacy degli annunci", systemImage: "hand.raised") {
                            Task { await annunci.mostraOpzioniPrivacy() }
                        }
                    }
                }
            }
            .navigationDestination(for: Destinazione.self) { destinazione in
                AlbumView(artista: destinazione.artista, album: destinazione.album)
                    .navigationTransition(.zoom(sourceID: destinazione.album.id, in: transizione))
            }
        }
    }

    private func sezione(_ artista: Artista) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(artista.logo)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 44, height: 44)
                    .clipShape(.circle)
                    .accessibilityHidden(true)
                Text(artista.nome)
                    .font(.custom(Carattere.semigrassetto, size: 24, relativeTo: .title2))
                    .accessibilityAddTraits(.isHeader)
            }
            .padding(.horizontal)

            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: 16) {
                    ForEach(artista.album) { album in
                        NavigationLink(value: Destinazione(artista: artista.nome, album: album)) {
                            CopertinaAlbum(album: album)
                                .matchedTransitionSource(id: album.id, in: transizione)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
        }
    }
}

private struct CopertinaAlbum: View {
    let album: Album
    @ScaledMetric(relativeTo: .subheadline) private var lato: CGFloat = 160

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(album.copertina)
                .resizable()
                .scaledToFill()
                .frame(width: min(lato, 240), height: min(lato, 240))
                .clipShape(.rect(cornerRadius: 16))
                .accessibilityHidden(true)
            Text(album.titolo)
                .font(.subheadline.weight(.medium))
            if !album.anno.isEmpty {
                Text(album.anno)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: min(lato, 240), alignment: .leading)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// Il colore del marchio sta nel contenuto, sotto le barre in Liquid Glass.
struct SfondoMarchio: View {
    var body: some View {
        LinearGradient(
            colors: [Color.accentColor.opacity(0.28), Color.accentColor.opacity(0.06), .clear],
            startPoint: .top, endPoint: .bottom
        )
        .background(Color(.systemBackground))
        .ignoresSafeArea()
    }
}
