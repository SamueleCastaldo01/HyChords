import CoreTransferable
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Un cantico pronto per essere condiviso o stampato, nella tonalità e per lo strumento scelti.
nonisolated struct Foglio: Sendable {
    let num: String
    let titolo: String
    let blocchi: [Blocco]
    let semitoni: Int

    var nomeFile: String {
        let nome = titolo.components(separatedBy: CharacterSet(charactersIn: "/\\:?%*|\"<>")).joined(separator: " ")
        return nome.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Le strofe, da non spezzare tra due pagine.
    var strofe: [[Blocco]] {
        blocchi.split { $0.r == nil }.map { Array($0) }
    }
}

nonisolated struct FoglioPDF: Transferable, Sendable {
    let foglio: Foglio

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .pdf) { elemento in
            let dati = await Esportazione.pdf(elemento.foglio)
            let url = URL.temporaryDirectory.appending(path: elemento.foglio.nomeFile + ".pdf")
            try dati.write(to: url, options: .atomic)
            return SentTransferredFile(url)
        }
    }
}

nonisolated struct FoglioImmagine: Transferable, Sendable {
    let foglio: Foglio

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { elemento in
            guard let dati = await Esportazione.immagine(elemento.foglio) else { throw CocoaError(.fileWriteUnknown) }
            return dati
        }
        .suggestedFileName { $0.foglio.nomeFile + ".png" }
    }
}

enum Esportazione {
    private static let pagina = CGRect(x: 0, y: 0, width: 595, height: 842) // A4
    private static let margine: CGFloat = 40
    private static let spazio: CGFloat = 16

    private static var larghezzaUtile: CGFloat { pagina.width - margine * 2 }

    static func immagine(_ foglio: Foglio) -> Data? {
        let vista = VStack(alignment: .leading, spacing: spazio) {
            TitoloStampa(foglio: foglio)
            ForEach(Array(foglio.strofe.enumerated()), id: \.offset) { _, strofa in
                StrofaStampa(blocchi: strofa, semitoni: foglio.semitoni)
            }
        }
        .frame(width: larghezzaUtile, alignment: .leading)
        .padding(margine)
        .background(.white)
        .environment(\.colorScheme, .light)
        let renderer = ImageRenderer(content: vista)
        renderer.scale = 3
        return renderer.uiImage?.pngData()
    }

    /// PDF vettoriale in formato A4, con le strofe distribuite su più pagine se necessario.
    static func pdf(_ foglio: Foglio) -> Data {
        var viste = [AnyView(TitoloStampa(foglio: foglio))]
        viste += foglio.strofe.map { AnyView(StrofaStampa(blocchi: $0, semitoni: foglio.semitoni)) }

        let dati = NSMutableData()
        var riquadro = pagina
        guard let consumatore = CGDataConsumer(data: dati),
              let contesto = CGContext(consumer: consumatore, mediaBox: &riquadro, nil) else { return Data() }

        let altezzaUtile = pagina.height - margine * 2
        var y: CGFloat = 0
        contesto.beginPDFPage(nil)
        for vista in viste {
            let contenuto = vista
                .frame(width: larghezzaUtile, alignment: .leading)
                .environment(\.colorScheme, .light)
            ImageRenderer(content: contenuto).render { dimensione, disegna in
                // Una strofa più alta della pagina viene ridotta per non perderne una parte.
                let scala = min(1, altezzaUtile / max(dimensione.height, 1))
                let altezza = dimensione.height * scala
                if y > 0, y + altezza > altezzaUtile {
                    contesto.endPDFPage()
                    contesto.beginPDFPage(nil)
                    y = 0
                }
                contesto.saveGState()
                contesto.translateBy(x: margine, y: pagina.height - margine - y - altezza)
                contesto.scaleBy(x: scala, y: scala)
                disegna(contesto)
                contesto.restoreGState()
                y += altezza + spazio
            }
        }
        contesto.endPDFPage()
        contesto.closePDF()
        return dati as Data
    }

    static func stampa(_ foglio: Foglio) {
        let informazioni = UIPrintInfo(dictionary: nil)
        informazioni.jobName = foglio.titolo
        informazioni.outputType = .general
        let controllore = UIPrintInteractionController.shared
        controllore.printInfo = informazioni
        controllore.printingItem = pdf(foglio)
        controllore.present(animated: true)
    }

    private struct TitoloStampa: View {
        let foglio: Foglio
        var body: some View {
            Text("\(foglio.num). \(foglio.titolo)")
                .font(.custom(Carattere.semigrassetto, fixedSize: 22))
                .foregroundStyle(Color.marchio)
        }
    }

    private struct StrofaStampa: View {
        let blocchi: [Blocco]
        let semitoni: Int
        var body: some View {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(Array(blocchi.enumerated()), id: \.offset) { _, blocco in
                    RigaSpartito(segmenti: blocco.r ?? [], semitoni: semitoni, dimensione: .fissa(14))
                }
            }
        }
    }
}
