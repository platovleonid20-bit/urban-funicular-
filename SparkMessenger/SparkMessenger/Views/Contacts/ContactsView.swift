import SwiftUI

struct ContactsView: View {
    var isPickerMode: Bool = false
    @StateObject private var viewModel = ContactsViewModel()
    @State private var searchText = ""
    @State private var showInvite = false

    var filteredContacts: [User] {
        if searchText.isEmpty { return viewModel.contacts }
        return viewModel.contacts.filter {
            $0.displayName.localizedCaseInsensitiveContains(searchText) ||
            $0.username.localizedCaseInsensitiveContains(searchText)
        }
    }

    var groupedContacts: [(String, [User])] {
        let grouped = Dictionary(grouping: filteredContacts) { String($0.displayName.prefix(1)) }
        return grouped.sorted { $0.key < $1.key }
    }

    var body: some View {
        Group {
            if isPickerMode {
                content
            } else {
                NavigationStack {
                    content
                        .navigationTitle("Контакты")
                        .navigationBarTitleDisplayMode(.large)
                        .toolbar {
                            ToolbarItem(placement: .navigationBarTrailing) {
                                Button(action: { showInvite = true }) {
                                    Image(systemName: "person.badge.plus")
                                        .foregroundColor(Color(hex: "6C63FF"))
                                }
                            }
                        }
                }
            }
        }
        .sheet(isPresented: $showInvite) {
            InviteView()
        }
    }

    private var content: some View {
        VStack(spacing: 0) {
            SearchBar(text: $searchText, placeholder: "Поиск контактов")
                .padding(.horizontal, 16)
                .padding(.vertical, 8)

            List {
                Section {
                    Button(action: { showInvite = true }) {
                        HStack(spacing: 14) {
                            Circle()
                                .fill(Color(hex: "6C63FF").opacity(0.12))
                                .frame(width: 48, height: 48)
                                .overlay(
                                    Image(systemName: "person.badge.plus.fill")
                                        .font(.system(size: 20))
                                        .foregroundColor(Color(hex: "6C63FF"))
                                )
                            Text("Пригласить друзей")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(Color(hex: "6C63FF"))
                        }
                    }
                }

                ForEach(groupedContacts, id: \.0) { letter, contacts in
                    Section(header: Text(letter).font(.system(size: 13, weight: .semibold))) {
                        ForEach(contacts) { contact in
                            ContactRow(contact: contact, isPickerMode: isPickerMode)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }
}

struct ContactRow: View {
    let contact: User
    let isPickerMode: Bool

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(LinearGradient(
                        colors: [Color(hex: "6C63FF"), Color(hex: "3B82F6")],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ))
                    .frame(width: 48, height: 48)
                Text(String(contact.displayName.prefix(2)).uppercased())
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)

                if contact.isOnline {
                    Circle()
                        .fill(Color(hex: "2ECC71"))
                        .frame(width: 13, height: 13)
                        .overlay(Circle().stroke(Color(.systemBackground), lineWidth: 2))
                        .offset(x: 17, y: 17)
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(contact.displayName)
                        .font(.system(size: 16, weight: .medium))
                    if contact.isPremium {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 11))
                            .foregroundColor(Color(hex: "FFD700"))
                    }
                }
                Text("@\(contact.username)")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }

            Spacer()

            if isPickerMode {
                Image(systemName: "message.fill")
                    .foregroundColor(Color(hex: "6C63FF"))
            } else {
                HStack(spacing: 16) {
                    Button(action: {}) {
                        Image(systemName: "phone.fill")
                            .font(.system(size: 16))
                            .foregroundColor(Color(hex: "6C63FF"))
                    }
                    Button(action: {}) {
                        Image(systemName: "video.fill")
                            .font(.system(size: 16))
                            .foregroundColor(Color(hex: "6C63FF"))
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct InviteView: View {
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Image(systemName: "person.2.wave.2.fill")
                    .font(.system(size: 60))
                    .foregroundColor(Color(hex: "6C63FF"))
                    .padding(.top, 30)

                Text("Пригласи друзей!")
                    .font(.system(size: 24, weight: .bold))

                Text("Поделитесь ссылкой и получите бонусные Spark за каждого приглашённого друга")
                    .font(.system(size: 15))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                HStack(spacing: 12) {
                    HStack {
                        Text("sparkmsg.app/invite/alex")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                        Spacer()
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Color(.systemGray6))
                    .cornerRadius(12)

                    Button(action: {}) {
                        Image(systemName: "doc.on.doc.fill")
                            .font(.system(size: 20))
                            .foregroundColor(Color(hex: "6C63FF"))
                    }
                }
                .padding(.horizontal, 24)

                Button(action: {}) {
                    HStack(spacing: 8) {
                        Image(systemName: "square.and.arrow.up")
                        Text("Поделиться ссылкой")
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        LinearGradient(
                            colors: [Color(hex: "6C63FF"), Color(hex: "3B82F6")],
                            startPoint: .leading, endPoint: .trailing
                        )
                    )
                    .cornerRadius(16)
                    .padding(.horizontal, 24)
                }

                Spacer()
            }
            .navigationTitle("Пригласить")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") { dismiss() }
                }
            }
        }
    }
}
