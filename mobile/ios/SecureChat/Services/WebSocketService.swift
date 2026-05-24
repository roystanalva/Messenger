import Foundation

actor WebSocketService: NSObject {
    static let shared = WebSocketService()
    private var webSocket: URLSessionWebSocketTask?
    private let session = URLSession.shared
    private var isConnected = false

    private var onMessage: ((String, [String: Any]) -> Void)?
    private var onConnectionChange: ((Bool) -> Void)?

    func connect(token: String) {
        guard let url = URL(string: "wss://ws.securechat.io/v1?token=\(token)") else { return }

        let config = URLSessionConfiguration.default
        let session = URLSession(configuration: config, delegate: self, delegateQueue: OperationQueue())
        webSocket = session.webSocketTask(with: url)
        webSocket?.resume()
        receiveMessage()
    }

    private func receiveMessage() {
        webSocket?.receive { [weak self] result in
            Task { [weak self] in
                switch result {
                case .success(let message):
                    switch message {
                    case .string(let text):
                        await self?.handleMessage(text)
                    case .data(let data):
                        if let text = String(data: data, encoding: .utf8) {
                            await self?.handleMessage(text)
                        }
                    @unknown default: break
                    }
                    await self?.receiveMessage()
                case .failure(let error):
                    print("WebSocket receive error: \(error)")
                    await self?.setConnected(false)
                }
            }
        }
    }

    private func handleMessage(_ text: String) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let type = json["type"] as? String else { return }
        let payload = json["payload"] as? [String: Any] ?? [:]
        onMessage?(type, payload)
    }

    func sendTyping(chatId: String) {
        send(["type": "typing.start", "payload": ["chat_id": chatId]])
    }

    func sendStopTyping(chatId: String) {
        send(["type": "typing.stop", "payload": ["chat_id": chatId]])
    }

    private func send(_ dict: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: dict),
              let text = String(data: data, encoding: .utf8) else { return }
        webSocket?.send(.string(text)) { error in
            if let error = error { print("WebSocket send error: \(error)") }
        }
    }

    func setMessageHandler(_ handler: @escaping (String, [String: Any]) -> Void) {
        onMessage = handler
    }

    func setConnectionHandler(_ handler: @escaping (Bool) -> Void) {
        onConnectionChange = handler
    }

    private func setConnected(_ connected: Bool) {
        isConnected = connected
        onConnectionChange?(connected)
    }

    func disconnect() {
        webSocket?.cancel(with: .normalClosure, reason: nil)
        webSocket = nil
        setConnected(false)
    }
}

extension WebSocketService: URLSessionWebSocketDelegate {
    nonisolated func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didOpenWithProtocol protocol: String?) {
        Task { await self.setConnected(true) }
    }

    nonisolated func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?) {
        Task { await self.setConnected(false) }
    }
}
