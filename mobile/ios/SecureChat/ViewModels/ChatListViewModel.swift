import Foundation
import Combine

@MainActor
class ChatListViewModel: ObservableObject {
    @Published var chats: [Chat] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let api = APIClient.shared

    func loadChats() async {
        isLoading = true
        errorMessage = nil
        do {
            chats = try await api.getChats()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func refresh() async {
        await loadChats()
    }
}

@MainActor
class ChatViewModel: ObservableObject {
    @Published var messages: [Message] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let api = APIClient.shared
    let chatId: String
    let chatName: String

    init(chatId: String, chatName: String) {
        self.chatId = chatId
        self.chatName = chatName
    }

    func loadMessages() async {
        isLoading = true
        errorMessage = nil
        do {
            let response = try await api.getMessages(chatId: chatId)
            messages = response.messages
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func sendMessage(text: String) async {
        do {
            let _ = try await api.sendMessage(chatId: chatId, ciphertext: text, messageType: "text")
            await loadMessages()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
