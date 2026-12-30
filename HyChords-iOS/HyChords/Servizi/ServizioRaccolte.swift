import Foundation

/// Cantico così come è salvato nella raccolta Firestore "cantici", condivisa con l'app React Native.
nonisolated struct CanticoRemoto: Equatable, Sendable {
    var titolo: String
    var num: String
    var tona: String
    var tipologia: String
    var testo: String
    var idVideoYt: String
    var idVideoYtIta: String
}

/// Condivisione delle raccolte tramite codice.
///
/// Usa l'API REST di Firestore: stessi dati e stesse regole di accesso dell'app React Native,
/// senza dover aggiungere l'SDK Firebase al progetto.
nonisolated struct ServizioRaccolte: Sendable {
    enum Errore: LocalizedError {
        case codiceInesistente
        case raccoltaVuota
        case raccoltaTroppoGrande
        case server(Int)

        var errorDescription: String? {
            switch self {
            case .codiceInesistente: "Nessuna raccolta trovata con questo codice."
            case .raccoltaVuota: "La raccolta non contiene cantici."
            case .raccoltaTroppoGrande: "Una raccolta può contenere al massimo 500 cantici."
            case .server(let stato): "Il servizio non è disponibile in questo momento (errore \(stato)). Riprova più tardi."
            }
        }
    }

    var sessione: URLSession = .shared

    private static let documenti = "projects/\(Configurazione.firebaseProjectID)/databases/(default)/documents"

    /// Codice di 8 caratteri, nello stesso formato dell'app React Native.
    static func nuovoCodice() -> String {
        String(UUID().uuidString.replacing("-", with: "").prefix(8)).lowercased()
    }

    func scarica(codice: String) async throws -> [CanticoRemoto] {
        let corpo = RichiestaQuery(structuredQuery: .init(
            from: [.init(collectionId: "cantici")],
            where: .init(fieldFilter: .init(
                field: .init(fieldPath: "idRaccolta"),
                op: "EQUAL",
                value: Valore(codice)
            ))
        ))
        let dati = try await invia(corpo, metodo: "runQuery")
        let cantici = try Self.leggiRisposta(dati)
        guard !cantici.isEmpty else { throw Errore.codiceInesistente }
        return cantici
    }

    /// Salva tutti i cantici in un'unica operazione: o vengono caricati tutti, o nessuno.
    func carica(_ cantici: [CanticoRemoto], nomeRaccolta: String) async throws -> String {
        guard !cantici.isEmpty else { throw Errore.raccoltaVuota }
        guard cantici.count <= 500 else { throw Errore.raccoltaTroppoGrande }
        let codice = Self.nuovoCodice()
        let scritture = cantici.map { cantico in
            Scrittura(
                update: Documento(
                    name: "\(Self.documenti)/cantici/\(UUID().uuidString.replacing("-", with: ""))",
                    fields: [
                        "titolo": Valore(cantico.titolo),
                        "num": Valore(cantico.num),
                        "tona": Valore(cantico.tona),
                        "tipologia": Valore(cantico.tipologia),
                        "nomeRaccolta": Valore(nomeRaccolta),
                        "idRaccolta": Valore(codice),
                        "testo": Valore(cantico.testo),
                        "idVideoYt": Valore(cantico.idVideoYt),
                        "idVideoYtIta": Valore(cantico.idVideoYtIta),
                    ]
                ),
                currentDocument: .init(exists: false)
            )
        }
        _ = try await invia(RichiestaCommit(writes: scritture), metodo: "commit")
        return codice
    }

    static func leggiRisposta(_ dati: Data) throws -> [CanticoRemoto] {
        try JSONDecoder().decode([RispostaQuery].self, from: dati).compactMap { risposta in
            guard let campi = risposta.document?.fields else { return nil }
            func testo(_ chiave: String) -> String { campi[chiave]?.testo ?? "" }
            return CanticoRemoto(
                titolo: testo("titolo"), num: testo("num"), tona: testo("tona"), tipologia: testo("tipologia"),
                testo: testo("testo"), idVideoYt: testo("idVideoYt"), idVideoYtIta: testo("idVideoYtIta")
            )
        }
    }

    private func invia(_ corpo: some Encodable, metodo: String) async throws -> Data {
        var url = URLComponents()
        url.scheme = "https"
        url.host = "firestore.googleapis.com"
        url.path = "/v1/\(Self.documenti):\(metodo)"
        url.queryItems = [URLQueryItem(name: "key", value: Configurazione.firebaseAPIKey)]
        guard let indirizzo = url.url else { throw URLError(.badURL) }

        var richiesta = URLRequest(url: indirizzo)
        richiesta.httpMethod = "POST"
        richiesta.setValue("application/json", forHTTPHeaderField: "Content-Type")
        richiesta.httpBody = try JSONEncoder().encode(corpo)
        let (dati, risposta) = try await sessione.data(for: richiesta)
        let stato = (risposta as? HTTPURLResponse)?.statusCode ?? 0
        guard stato == 200 else { throw Errore.server(stato) }
        return dati
    }

    // MARK: Formato REST di Firestore

    private struct Valore: Codable {
        var stringValue: String?
        var integerValue: String?

        init(_ testo: String) { stringValue = testo }
        var testo: String? { stringValue ?? integerValue }
    }

    private struct Documento: Codable {
        var name: String?
        var fields: [String: Valore]?
    }

    private struct RispostaQuery: Decodable { var document: Documento? }

    private struct Scrittura: Encodable {
        struct Condizione: Encodable { let exists: Bool }
        let update: Documento
        let currentDocument: Condizione
    }

    private struct RichiestaCommit: Encodable { let writes: [Scrittura] }

    private struct RichiestaQuery: Encodable {
        struct Query: Encodable {
            struct Origine: Encodable { let collectionId: String }
            struct Condizione: Encodable { let fieldFilter: Filtro }
            struct Filtro: Encodable {
                struct Campo: Encodable { let fieldPath: String }
                let field: Campo
                let op: String
                let value: Valore
            }
            let from: [Origine]
            let `where`: Condizione
        }
        let structuredQuery: Query
    }
}
