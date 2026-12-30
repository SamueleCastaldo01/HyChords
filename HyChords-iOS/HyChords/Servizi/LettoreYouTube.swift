import Observation
import SwiftUI
import WebKit

/// Lettore YouTube basato sull'IFrame Player API ufficiale.
@Observable
final class LettoreYouTube: NSObject {
    private(set) var inRiproduzione = false
    private(set) var tempo: Double = 0
    private(set) var durata: Double = 0
    private(set) var nonRiproducibile = false
    private(set) var idVideo: String?

    /// Chiamata quando il video termina.
    @ObservationIgnored var alTermine: (() -> Void)?
    @ObservationIgnored private var paginaPronta = false
    @ObservationIgnored private var avviaAppenaPronto = false

    @ObservationIgnored private(set) lazy var webView: WKWebView = {
        let configurazione = WKWebViewConfiguration()
        configurazione.allowsInlineMediaPlayback = true
        configurazione.mediaTypesRequiringUserActionForPlayback = []
        configurazione.userContentController.add(Ricevitore(lettore: self), name: "lettore")
        let vista = WKWebView(frame: .zero, configuration: configurazione)
        vista.navigationDelegate = self
        vista.uiDelegate = self
        vista.scrollView.isScrollEnabled = false
        vista.isOpaque = false
        vista.backgroundColor = .black
        return vista
    }()

    /// YouTube richiede che l'app si identifichi con un indirizzo di provenienza basato sul bundle ID.
    nonisolated private static let origine = "https://com.twinpower.hychords"

    nonisolated static func idValido(_ id: String) -> Bool {
        id.wholeMatch(of: /[A-Za-z0-9_-]{11}/) != nil
    }

    func apri(_ id: String, avvia: Bool) {
        guard Self.idValido(id) else { return }
        nonRiproducibile = false
        tempo = 0
        durata = 0
        avviaAppenaPronto = avvia
        let primaApertura = idVideo == nil
        idVideo = id
        if primaApertura {
            webView.loadHTMLString(Self.pagina(id: id), baseURL: URL(string: Self.origine))
        } else if paginaPronta {
            esegui(avvia ? "p.loadVideoById('\(id)')" : "p.cueVideoById('\(id)')")
        }
    }

    func riproduciOPausa() { inRiproduzione ? pausa() : riproduci() }

    func riproduci() {
        if paginaPronta { esegui("p.playVideo()") } else { avviaAppenaPronto = true }
    }

    func pausa() {
        avviaAppenaPronto = false
        if paginaPronta { esegui("p.pauseVideo()") }
    }

    func vai(a secondi: Double) {
        tempo = secondi
        if paginaPronta { esegui("p.seekTo(\(secondi), true)") }
    }

    private func esegui(_ comando: String) {
        webView.evaluateJavaScript(comando + "; null")
    }

    fileprivate func ricevi(_ messaggio: [String: Any]) {
        switch messaggio["tipo"] as? String {
        case "pronto":
            paginaPronta = true
            // Nel frattempo potrebbe essere stato scelto un altro video.
            if let idVideo, idVideo != messaggio["id"] as? String {
                esegui(avviaAppenaPronto ? "p.loadVideoById('\(idVideo)')" : "p.cueVideoById('\(idVideo)')")
            } else if avviaAppenaPronto {
                esegui("p.playVideo()")
            }
        case "stato":
            let stato = messaggio["valore"] as? Int
            if stato == 1 { inRiproduzione = true }
            if stato == 0 || stato == 2 || stato == 5 { inRiproduzione = false }
            if stato == 0 { alTermine?() }
        case "tempo":
            tempo = messaggio["tempo"] as? Double ?? tempo
            durata = messaggio["durata"] as? Double ?? durata
        case "errore":
            inRiproduzione = false
            nonRiproducibile = true
        default:
            break
        }
    }

    nonisolated private static func pagina(id: String) -> String {
        """
        <!DOCTYPE html>
        <html lang="it"><head>
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <meta name="referrer" content="strict-origin-when-cross-origin">
        <style>html,body{margin:0;height:100%;background:#000;overflow:hidden}#p{width:100%;height:100%}</style>
        </head><body><div id="p"></div>
        <script src="https://www.youtube.com/iframe_api"></script>
        <script>
        var p, pronto = false;
        function invia(m) { window.webkit.messageHandlers.lettore.postMessage(m); }
        function onYouTubeIframeAPIReady() {
          p = new YT.Player('p', {
            width: '100%', height: '100%', videoId: '\(id)',
            playerVars: { playsinline: 1, rel: 0, hl: 'it', origin: '\(origine)', widget_referrer: '\(origine)' },
            events: {
              onReady: function () { pronto = true; invia({ tipo: 'pronto', id: '\(id)' }); },
              onStateChange: function (e) { invia({ tipo: 'stato', valore: e.data }); },
              onError: function (e) { invia({ tipo: 'errore', valore: e.data }); }
            }
          });
        }
        setInterval(function () {
          if (pronto && p.getPlayerState() === 1) {
            invia({ tipo: 'tempo', tempo: p.getCurrentTime(), durata: p.getDuration() });
          }
        }, 500);
        </script></body></html>
        """
    }

    /// WKUserContentController trattiene il ricevitore: il riferimento debole evita un ciclo.
    private final class Ricevitore: NSObject, WKScriptMessageHandler {
        weak var lettore: LettoreYouTube?
        init(lettore: LettoreYouTube) { self.lettore = lettore }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let corpo = message.body as? [String: Any] else { return }
            lettore?.ricevi(corpo)
        }
    }
}

extension LettoreYouTube: WKNavigationDelegate, WKUIDelegate {
    /// I collegamenti toccati nel lettore (titolo, logo) si aprono fuori dall'app.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url, url.scheme == "https" { UIApplication.shared.open(url) }
        return nil
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard navigationAction.navigationType == .linkActivated, let url = navigationAction.request.url else { return .allow }
        if url.scheme == "https" { await UIApplication.shared.open(url) }
        return .cancel
    }
}

struct VideoYouTube: View {
    let lettore: LettoreYouTube

    var body: some View {
        ContenitoreWeb(vista: lettore.webView)
            .overlay {
                if lettore.nonRiproducibile, let id = lettore.idVideo, let url = URL(string: "https://www.youtube.com/watch?v=\(id)") {
                    ContentUnavailableView {
                        Label("Video non riproducibile qui", systemImage: "play.slash")
                    } actions: {
                        Link("Apri su YouTube", destination: url)
                            .buttonStyle(.bordered)
                    }
                    .background(.background)
                }
            }
            .aspectRatio(16 / 9, contentMode: .fit)
            .clipShape(.rect(cornerRadius: 16))
    }

    private struct ContenitoreWeb: UIViewRepresentable {
        let vista: WKWebView
        func makeUIView(context: Context) -> WKWebView { vista }
        func updateUIView(_ uiView: WKWebView, context: Context) {}
    }
}
