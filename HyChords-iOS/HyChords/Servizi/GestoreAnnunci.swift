import GoogleMobileAds
import Observation
import SwiftUI
import UserMessagingPlatform

/// Annunci AdMob: interstitial, interstitial con premio e banner.
///
/// Prima di richiedere annunci raccoglie il consenso previsto in Europa (GDPR). Tutte le richieste
/// sono non personalizzate, quindi l'app non traccia l'utente e non serve App Tracking Transparency.
@Observable
final class GestoreAnnunci: NSObject {
    private(set) var pronto = false
    private(set) var premioDisponibile = false
    private(set) var caricamentoPremio = false
    /// Annunci guardati per sbloccare il caricamento di una raccolta.
    private(set) var premiOttenuti = 0
    private(set) var opzioniPrivacyRichieste = false

    @ObservationIgnored private var avviato = false
    @ObservationIgnored private var interstitial: InterstitialAd?
    @ObservationIgnored private var conPremio: RewardedInterstitialAd?
    @ObservationIgnored private var alTermine: (() -> Void)?
    @ObservationIgnored private var braniCambiati = 0

    func avvia() async {
        guard !avviato else { return }
        avviato = true
        try? await ConsentInformation.shared.requestConsentInfoUpdate(with: RequestParameters())
        try? await ConsentForm.loadAndPresentIfRequired(from: nil)
        opzioniPrivacyRichieste = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
        await inizializza()
    }

    func mostraOpzioniPrivacy() async {
        try? await ConsentForm.presentPrivacyOptionsForm(from: nil)
        await inizializza()
    }

    private func inizializza() async {
        guard !pronto, ConsentInformation.shared.canRequestAds else { return }
        _ = await MobileAds.shared.start()
        pronto = true
        await caricaInterstitial()
        await caricaPremio()
    }

    static func richiesta() -> Request {
        let richiesta = Request()
        let extra = Extras()
        extra.additionalParameters = ["npa": "1"]
        richiesta.register(extra)
        return richiesta
    }

    private func caricaInterstitial() async {
        interstitial = try? await InterstitialAd.load(with: Configurazione.Annunci.interstitial, request: Self.richiesta())
        interstitial?.fullScreenContentDelegate = self
    }

    func caricaPremio() async {
        guard pronto, conPremio == nil, !caricamentoPremio else { return }
        caricamentoPremio = true
        conPremio = try? await RewardedInterstitialAd.load(with: Configurazione.Annunci.interstitialConPremio, request: Self.richiesta())
        conPremio?.fullScreenContentDelegate = self
        premioDisponibile = conPremio != nil
        caricamentoPremio = false
    }

    // MARK: Presentazione

    /// Mostra un interstitial, se è pronto, e poi prosegue.
    func mostraInterstitial(poi prosegui: @escaping () -> Void) {
        guard let interstitial, alTermine == nil else { return prosegui() }
        alTermine = prosegui
        interstitial.present(from: nil)
    }

    /// Un interstitial ogni tre cambi di brano, come nell'app React Native.
    func cambioBrano(poi prosegui: @escaping () -> Void) {
        guard braniCambiati >= 2 else {
            braniCambiati += 1
            return prosegui()
        }
        braniCambiati = 0
        mostraInterstitial(poi: prosegui)
    }

    /// - Parameter valePerCaricare: `false` per l'annuncio mostrato quando si scarica una raccolta.
    func mostraPremio(valePerCaricare: Bool, poi prosegui: @escaping () -> Void = {}) {
        guard let conPremio, alTermine == nil else { return prosegui() }
        alTermine = prosegui
        conPremio.present(from: nil) { [weak self] in
            if valePerCaricare { self?.premiOttenuti += 1 }
        }
    }

    func azzeraPremi() { premiOttenuti = 0 }

    private func chiuso(_ annuncio: AnyObject) {
        let prosegui = alTermine
        alTermine = nil
        if annuncio === interstitial {
            interstitial = nil
            Task { await caricaInterstitial() }
        } else {
            conPremio = nil
            premioDisponibile = false
            Task { await caricaPremio() }
        }
        prosegui?()
    }
}

extension GestoreAnnunci: FullScreenContentDelegate {
    func adDidDismissFullScreenContent(_ ad: any FullScreenPresentingAd) {
        chiuso(ad)
    }

    func ad(_ ad: any FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: any Error) {
        chiuso(ad)
    }
}

/// Banner adattivo ancorato in fondo ai fogli delle raccolte.
struct BannerPubblicita: View {
    @Environment(GestoreAnnunci.self) private var annunci
    @State private var larghezza: CGFloat = 0

    var body: some View {
        if annunci.pronto {
            let formato = largeAnchoredAdaptiveBanner(width: max(larghezza, 320))
            Color.clear
                .frame(maxWidth: .infinity)
                .frame(height: larghezza > 0 ? formato.size.height : 50)
                .overlay {
                    if larghezza > 0 {
                        Contenitore(formato: formato).id(larghezza)
                    }
                }
                .onGeometryChange(for: CGFloat.self, of: \.size.width) { larghezza = $0 }
        }
    }

    private struct Contenitore: UIViewRepresentable {
        let formato: AdSize

        func makeUIView(context: Context) -> BannerView {
            let banner = BannerView(adSize: formato)
            banner.adUnitID = Configurazione.Annunci.banner
            banner.load(GestoreAnnunci.richiesta())
            return banner
        }

        func updateUIView(_ uiView: BannerView, context: Context) {}
    }
}
