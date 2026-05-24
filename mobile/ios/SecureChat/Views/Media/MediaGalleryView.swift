import SwiftUI

struct MediaGalleryView: View {
    let messages: [Message]

    private var mediaMessages: [Message] {
        messages.filter { $0.messageType == .image || $0.messageType == .video }
    }

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 2),
                GridItem(.flexible(), spacing: 2),
                GridItem(.flexible(), spacing: 2),
                GridItem(.flexible(), spacing: 2),
            ], spacing: 2) {
                ForEach(mediaMessages) { message in
                    Rectangle()
                        .fill(Color(.systemGray5))
                        .aspectRatio(1, contentMode: .fill)
                        .overlay(
                            Image(systemName: message.messageType == .video ? "play.circle" : "photo")
                                .foregroundColor(.white)
                                .font(.title2)
                        )
                }
            }
        }
        .navigationTitle("Shared Media")
        .toolbar {
            HStack(spacing: 2) {
                Button("Media") {}
                    .fontWeight(.semibold)
                Button("Links") {}
                    .foregroundColor(.secondary)
                Button("Files") {}
                    .foregroundColor(.secondary)
            }
        }
    }
}
