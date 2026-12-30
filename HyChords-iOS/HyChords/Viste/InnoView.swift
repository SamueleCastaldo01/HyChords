import SwiftUI
import UIKit

/// Spartito scansionato di un inno, ingrandibile con le dita o con un doppio tocco.
struct InnoView: View {
    let inno: Inno
    @State private var immagine: UIImage?
    @Environment(\.horizontalSizeClass) private var classeOrizzontale

    var body: some View {
        Group {
            if let immagine {
                ImmagineIngrandibile(immagine: immagine, descrizione: "Spartito dell'inno \(inno.num), \(inno.titolo)")
                    .ignoresSafeArea(edges: .bottom)
            } else if inno.immagine == nil {
                ContentUnavailableView("Non esiste", systemImage: "music.note",
                                       description: Text("L'inno \(inno.num) non è presente nell'innario."))
            } else {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("\(inno.num). \(inno.titolo)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(classeOrizzontale == .regular ? .automatic : .hidden, for: .tabBar)
        .task {
            guard let url = inno.immagine else { return }
            immagine = await Self.carica(url)
        }
    }

    @concurrent
    private static func carica(_ url: URL) async -> UIImage? {
        await UIImage(contentsOfFile: url.path(percentEncoded: false))?.byPreparingForDisplay()
    }
}

private struct ImmagineIngrandibile: UIViewRepresentable {
    let immagine: UIImage
    let descrizione: String

    func makeUIView(context: Context) -> VistaZoom { VistaZoom(immagine: immagine, descrizione: descrizione) }
    func updateUIView(_ uiView: VistaZoom, context: Context) {}

    final class VistaZoom: UIScrollView, UIScrollViewDelegate {
        private let vista: UIImageView
        private var ultimaDimensione = CGSize.zero

        init(immagine: UIImage, descrizione: String) {
            vista = UIImageView(image: immagine)
            super.init(frame: .zero)
            delegate = self
            showsHorizontalScrollIndicator = false
            vista.frame = CGRect(origin: .zero, size: immagine.size)
            vista.isAccessibilityElement = true
            vista.accessibilityLabel = descrizione
            vista.accessibilityTraits = .image
            addSubview(vista)
            contentSize = immagine.size

            let doppioTocco = UITapGestureRecognizer(target: self, action: #selector(alterna))
            doppioTocco.numberOfTapsRequired = 2
            addGestureRecognizer(doppioTocco)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) non supportato") }

        override func layoutSubviews() {
            super.layoutSubviews()
            // Ricalcola l'adattamento quando la finestra cambia dimensione (rotazione, iPhone Duo, iPad).
            if bounds.size != ultimaDimensione, bounds.width > 0, bounds.height > 0, let originale = vista.image?.size {
                ultimaDimensione = bounds.size
                let area = bounds.inset(by: adjustedContentInset)
                let adattata = min(max(area.width, 1) / originale.width, max(area.height, 1) / originale.height)
                minimumZoomScale = adattata
                maximumZoomScale = max(adattata * 5, 1)
                zoomScale = adattata
            }
            centra()
        }

        private func centra() {
            let area = bounds.inset(by: adjustedContentInset)
            vista.center = CGPoint(x: max(contentSize.width, area.width) / 2, y: max(contentSize.height, area.height) / 2)
        }

        func viewForZooming(in scrollView: UIScrollView) -> UIView? { vista }
        func scrollViewDidZoom(_ scrollView: UIScrollView) { centra() }

        @objc private func alterna(_ gesto: UITapGestureRecognizer) {
            if zoomScale > minimumZoomScale * 1.01 {
                setZoomScale(minimumZoomScale, animated: true)
            } else {
                let scala = min(minimumZoomScale * 2.5, maximumZoomScale)
                let punto = gesto.location(in: vista)
                let dimensione = CGSize(width: bounds.width / scala, height: bounds.height / scala)
                zoom(to: CGRect(x: punto.x - dimensione.width / 2, y: punto.y - dimensione.height / 2,
                                width: dimensione.width, height: dimensione.height), animated: true)
            }
        }
    }
}
