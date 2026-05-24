import SwiftUI

struct ChatView: View {
    let chatId: String
    let chatName: String

    @StateObject private var viewModel: ChatViewModel
    @State private var messageText = ""
    @State private var isRecording = false

    init(chatId: String, chatName: String) {
        self.chatId = chatId
        self.chatName = chatName
        _viewModel = StateObject(wrappedValue: ChatViewModel(chatId: chatId, chatName: chatName))
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(viewModel.messages) { message in
                            MessageBubble(message: message)
                                .id(message.id)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                }
                .onChange(of: viewModel.messages.count) { _ in
                    if let last = viewModel.messages.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }

            if viewModel.isLoading {
                ProgressView()
                    .padding(8)
            }

            HStack(spacing: 8) {
                Button(action: {}) {
                    Image(systemName: "face.smiling")
                        .font(.title2)
                }
                Button(action: {}) {
                    Image(systemName: "paperclip")
                        .font(.title2)
                }
                Button(action: {}) {
                    Image(systemName: "camera")
                        .font(.title2)
                }

                TextField("Type a message", text: $messageText)
                    .textFieldStyle(.plain)
                    .padding(12)
                    .background(Color(.systemGray6))
                    .cornerRadius(20)

                Button(action: sendMessage) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 32))
                        .foregroundColor(.blue)
                }
                .disabled(messageText.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(8)
            .background(Color(.systemBackground))
        }
        .navigationTitle(chatName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 4) {
                    Button(action: {}) {
                        Image(systemName: "phone")
                    }
                    Button(action: {}) {
                        Image(systemName: "ellipsis")
                    }
                }
            }
        }
        .task { await viewModel.loadMessages() }
    }

    private func sendMessage() {
        let text = messageText.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        messageText = ""
        Task { await viewModel.sendMessage(text: text) }
    }
}

struct MessageBubble: View {
    let message: Message

    var body: some View {
        HStack {
            if message.messageType == .text {
                Text(message.ciphertext)
                    .padding(12)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(16)
                Spacer(minLength: 60)
            } else {
                HStack {
                    Image(systemName: iconForType(message.messageType))
                        .foregroundColor(.blue)
                    Text(labelForType(message.messageType))
                        .font(.subheadline)
                    Spacer()
                }
                .padding(12)
                .background(Color(.systemGray6))
                .cornerRadius(16)
            }
        }
    }

    private func iconForType(_ type: MessageType) -> String {
        switch type {
        case .image: return "photo"
        case .video: return "video"
        case .voice: return "mic"
        case .file: return "doc"
        case .link: return "link"
        case .text: return "text.alignleft"
        }
    }

    private func labelForType(_ type: MessageType) -> String {
        switch type {
        case .image: return "Image"
        case .video: return "Video"
        case .voice: return "Voice message"
        case .file: return "File"
        case .link: return "Link"
        case .text: return ""
        }
    }
}
