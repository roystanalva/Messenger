import SwiftUI

struct ChatListView: View {
    @StateObject private var viewModel = ChatListViewModel()

    var body: some View {
        NavigationView {
            List {
                ForEach(viewModel.chats) { chat in
                    NavigationLink(destination: ChatView(chatId: chat.id, chatName: chat.name ?? "Chat")) {
                        ChatRow(chat: chat)
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("SecureChat")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink(destination: SettingsView()) {
                        Image(systemName: "gearshape")
                    }
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: {}) {
                        Image(systemName: "square.and.pencil")
                    }
                }
            }
            .searchable(text: .constant(""), prompt: "Search chats or contacts")
            .refreshable { await viewModel.refresh() }
            .task { await viewModel.loadChats() }
        }
    }
}

struct ChatRow: View {
    let chat: Chat

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.2))
                    .frame(width: 48, height: 48)
                Text(chat.name?.prefix(2).uppercased() ?? "?")
                    .fontWeight(.semibold)
                    .foregroundColor(.blue)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(chat.name ?? "Unknown")
                    .fontWeight(.semibold)
                Text(chat.lastMessage?.preview ?? "No messages yet")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(chat.lastMessage?.timestamp ?? "")
                    .font(.caption)
                    .foregroundColor(.secondary)
                if chat.unreadCount > 0 {
                    Text("\(chat.unreadCount)")
                        .font(.caption2)
                        .padding(6)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .clipShape(Circle())
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct SettingsView: View {
    var body: some View {
        List {
            Section("Account") {
                NavigationLink("Privacy", destination: PrivacySettingsView())
                NavigationLink("Security", destination: SecuritySettingsView())
                NavigationLink("Notifications", destination: EmptyView())
                NavigationLink("Data & Storage", destination: EmptyView())
            }
            Section("Security") {
                NavigationLink("App Lock", destination: EmptyView())
                NavigationLink("Security Code", destination: EmptyView())
            }
            Section("About") {
                Text("Help")
                Text("Privacy Policy")
                Text("Version 1.0.0")
            }
        }
        .navigationTitle("Settings")
    }
}

struct PrivacySettingsView: View {
    @State private var lastSeen = "Everyone"
    @State private var profilePhoto = "My Contacts"
    @State private var status = "Everyone"

    let options = ["Everyone", "My Contacts", "Nobody"]

    var body: some View {
        List {
            Section("Who can see my personal info") {
                Picker("Last Seen & Online", selection: $lastSeen) {
                    ForEach(options, id: \.self) { Text($0) }
                }
                Picker("Profile Photo", selection: $profilePhoto) {
                    ForEach(options, id: \.self) { Text($0) }
                }
                Picker("Status", selection: $status) {
                    ForEach(options, id: \.self) { Text($0) }
                }
            }
            Section("Blocked") {
                Text("Blocked users (2)")
            }
            Section("Disappearing Messages") {
                Picker("Default timer", selection: .constant("24 hours")) {
                    Text("Off").tag("Off")
                    Text("24 hours").tag("24 hours")
                    Text("7 days").tag("7 days")
                    Text("90 days").tag("90 days")
                }
            }
        }
        .navigationTitle("Privacy")
    }
}

struct SecuritySettingsView: View {
    var body: some View {
        List {
            Section("App Lock") {
                Toggle("Require Passcode", isOn: .constant(false))
                Toggle("Use Face ID", isOn: .constant(false))
            }
            Section("Encryption") {
                Text("Security code TBD")
                    .foregroundColor(.secondary)
            }
        }
        .navigationTitle("Security")
    }
}
