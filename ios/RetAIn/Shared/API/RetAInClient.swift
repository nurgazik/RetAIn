import Foundation

/// Client for the M1 transform service (src/service/app.py is the contract).
final class RetAInClient {
    static let shared = RetAInClient()
    private let session: URLSession
    private let decoder: JSONDecoder = { let d = JSONDecoder(); d.keyDecodingStrategy = .convertFromSnakeCase; return d }()

    init(session: URLSession = .shared) { self.session = session }

    var baseURL: URL { SessionStore.serverURL }

    private func request(_ path: String, method: String = "GET", body: [String: Any]? = nil, auth: Bool = true,
                         query: [URLQueryItem] = []) throws -> URLRequest {
        var url = baseURL.appending(path: path)
        if !query.isEmpty { url = url.appending(queryItems: query) }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.timeoutInterval = 60
        req.setValue(TimeZone.current.identifier, forHTTPHeaderField: "X-Timezone")  // the user's day (D51)
        if auth {
            guard let token = SessionStore.token else { throw APIError.noSession }
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        return req
    }

    private func send<T: Decodable>(_ req: URLRequest, as type: T.Type) async throws -> T {
        let (data, response) = try await session.data(for: req)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        if code >= 400 {
            let detail = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["detail"]
            throw APIError.http(code, (detail as? String) ?? String(data: data, encoding: .utf8) ?? "")
        }
        do { return try decoder.decode(T.self, from: data) }
        catch { throw APIError.decode(String(describing: error)) }
    }

    // MARK: auth
    func signInWithApple(identityToken: String, nonce: String) async throws -> AuthResponse {
        try await send(request("v1/auth/apple", method: "POST",
                               body: ["identity_token": identityToken, "nonce": nonce], auth: false), as: AuthResponse.self)
    }
    func me() async throws -> Me { try await send(request("v1/me"), as: Me.self) }
    func points() async throws -> Points { try await send(request("v1/points"), as: Points.self) }   // D76
    func stats() async throws -> UserStats { try await send(request("v1/stats"), as: UserStats.self) }  // D74

    // MARK: words
    private struct WordsEnvelope: Decodable { let words: [Word] }
    func words() async throws -> [Word] { try await send(request("v1/words"), as: WordsEnvelope.self).words }
    /// `via`: the word whose synonyms it was added from (D92).
    func addWord(_ word: String, definition: String? = nil, via: String? = nil) async throws -> Word {
        var body: [String: Any] = ["word": word]
        if let definition, !definition.isEmpty { body["definition"] = definition }
        if let via { body["via"] = via }
        return try await send(request("v1/words", method: "POST", body: body), as: Word.self)
    }
    func setWordStatus(_ id: Int, _ status: String) async throws -> Word {
        try await send(request("v1/words/\(id)", method: "PATCH", body: ["status": status]), as: Word.self)
    }
    /// D62: a soft delete; the word disappears from the list. Saving it again starts fresh.
    func deleteWord(_ id: Int) async throws -> Word {
        try await send(request("v1/words/\(id)", method: "DELETE"), as: Word.self)
    }
    /// The user's note (D59); blank clears it.
    /// D92: a word's card without saving it, at once (no examples unless the shared card has them); 404 when
    /// the dictionary doesn't have it.
    func lookup(_ word: String) async throws -> Lookup {
        try await send(request("v1/lookup", query: [URLQueryItem(name: "word", value: word)]), as: Lookup.self)
    }
    /// D94: dictionary words for a search the user's own words don't answer (the typed word first, then common
    /// words starting with it); no model.
    func dictionary(_ q: String) async throws -> [DictionaryHit] {
        struct Envelope: Decodable { let results: [DictionaryHit] }
        return try await send(request("v1/dictionary", query: [URLQueryItem(name: "q", value: q)]), as: Envelope.self).results
    }
    /// The same after the server writes the examples (one model call, ~2–5 s; kept for everyone).
    func lookupWithExamples(_ word: String) async throws -> Lookup {
        try await send(request("v1/lookup", method: "POST", body: ["word": word]), as: Lookup.self)
    }
    /// D97: the discover deck's next cards (no model call).
    /// `holding`: words already on the phone, not yet swiped, so the server deals new ones (and no near-twins of them).
    func discoverNext(limit: Int = 5, holding: [String] = []) async throws -> DiscoverDeck {
        var query = [URLQueryItem(name: "limit", value: String(limit))]
        if !holding.isEmpty { query.append(URLQueryItem(name: "exclude", value: holding.joined(separator: ","))) }
        return try await send(request("v1/discover/next", query: query), as: DiscoverDeck.self)
    }
    /// D97: the reader's verdict on a deck card (retained | skipped | known). Retained saves the word like Add does.
    func discoverSwipe(_ word: String, verdict: String, source: String, via: String? = nil) async throws {
        struct Reply: Decodable { let verdict: String }
        var body: [String: Any] = ["verdict": verdict, "source": source]
        if let via { body["via"] = via }
        _ = try await send(request("v1/discover/\(word)", method: "POST", body: body), as: Reply.self)   // pool words: a–z only
    }
    func setNote(_ id: Int, _ note: String) async throws -> Word {
        try await send(request("v1/words/\(id)", method: "PATCH", body: ["note": note]), as: Word.self)
    }

    // MARK: practice (D56)
    /// Today's set; the first call of the day builds it (a few seconds when a sentence must be written).
    func practiceToday() async throws -> PracticeSet {
        var req = try request("v1/practice/today"); req.timeoutInterval = 90
        return try await send(req, as: PracticeSet.self)
    }
    /// The next round of one exercise: words no exercise has had today first (D79) → the whole set.
    func practiceRound(exercise: String) async throws -> PracticeSet {
        var req = try request("v1/practice/round", method: "POST", body: ["exercise": exercise]); req.timeoutInterval = 90
        return try await send(req, as: PracticeSet.self)
    }
    /// A finished hangman game: its guess log, for the server to re-check and store (D69).
    func practiceHangman(wordId: Int, guesses: [Character], hint: Bool, seconds: Double) async throws -> HangmanResult {
        try await send(request("v1/practice/hangman", method: "POST",
                               body: ["word_id": wordId, "guesses": guesses.map(String.init), "hint": hint, "seconds": seconds]),
                       as: HangmanResult.self)
    }
    /// `seconds`: from the exercise appearing to this answer (D74).
    func practiceFill(wordId: Int, answer: String, seconds: Double? = nil) async throws -> FillResult {
        var body: [String: Any] = ["word_id": wordId, "answer": answer]
        if let seconds { body["seconds"] = seconds }
        return try await send(request("v1/practice/fill", method: "POST", body: body), as: FillResult.self)
    }
    func practiceHint(wordId: Int) async throws -> HintResult {
        try await send(request("v1/practice/hint", method: "POST", body: ["word_id": wordId]), as: HintResult.self)
    }
    /// "Use it or explain it" (D78): a sentence or an explanation; the server decides which. `hint`: the last hint
    /// opened ("meaning" | "note"), nil for none.
    func practiceWrite(wordId: Int, answer: String, hint: String?, seconds: Double? = nil) async throws -> WriteResult {
        var body: [String: Any] = ["word_id": wordId, "answer": answer]
        if let hint { body["hint"] = hint }
        if let seconds { body["seconds"] = seconds }
        return try await send(request("v1/practice/write", method: "POST", body: body), as: WriteResult.self)
    }

    // MARK: transform
    /// sourceFields: byline / site_name / published / dek — shown in the reader's header only.
    func transform(text: String, title: String?, url: String?, source: String, meta: [String: Any]? = nil,
                   sourceFields: [String: String] = [:]) async throws -> TransformAccepted {
        var body: [String: Any] = ["text": text, "title": title ?? "", "url": url ?? "", "source": source]
        body.merge(sourceFields) { current, _ in current }
        if let meta { body["meta"] = meta }
        return try await send(request("v1/transform", method: "POST", body: body), as: TransformAccepted.self)
    }
    /// Phases as the server passes them, then the finished piece (or an error).
    func events(pieceId: String) throws -> AsyncThrowingStream<TransformEvent, Error> {
        var req = try request("v1/transform/\(pieceId)/events")
        req.timeoutInterval = 300
        req.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        let decoder = self.decoder
        return AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    for try await (event, data) in SSEReader.events(for: req) {
                        switch event {
                        case "phase": continuation.yield(.phase(data))
                        case "piece":
                            let piece = try decoder.decode(Piece.self, from: Data(data.utf8))
                            continuation.yield(.piece(piece))
                        case "error": continuation.yield(.error(data))
                        default: break
                        }
                    }
                    continuation.finish()
                } catch { continuation.finish(throwing: error) }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    // MARK: diagnostics (metadata only, never content)
    func diagnostic(kind: String, payload: [String: Any]) async {
        guard let req = try? request("v1/diagnostics", method: "POST", body: ["kind": kind, "payload": payload]) else { return }
        _ = try? await session.data(for: req)
    }

    // MARK: pieces
    private struct PiecesEnvelope: Decodable { let pieces: [PieceSummary] }
    func pieces(limit: Int = 50) async throws -> [PieceSummary] {
        try await send(request("v1/pieces", query: [URLQueryItem(name: "limit", value: String(limit))]), as: PiecesEnvelope.self).pieces
    }
    func piece(_ id: String) async throws -> Piece { try await send(request("v1/pieces/\(id)"), as: Piece.self) }

    // MARK: events and stats (D74)
    func wordStats(_ id: Int) async throws -> WordStats { try await send(request("v1/words/\(id)/stats"), as: WordStats.self) }
    /// A batch from the event queue; the server keeps, ignores (resent) or rejects each one.
    func postEvents(_ events: [EventQueue.Event]) async throws {
        let list = try JSONSerialization.jsonObject(with: JSONEncoder().encode(events))
        _ = try await send(request("v1/events", method: "POST", body: ["events": list]), as: EventsResult.self)
    }
}
