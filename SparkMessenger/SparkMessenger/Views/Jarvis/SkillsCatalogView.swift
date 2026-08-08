import SwiftUI

/// F33: экран «Скиллы Jarvis» — каталог, вкл/выкл, счётчики вызовов, память.
struct SkillsCatalogView: View {
    let registry: SkillRegistry
    @ObservedObject var memory: JarvisMemoryStore
    @Environment(\.dismiss) private var dismiss
    @State private var showClearConfirmation = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Jarvis умеет \(registry.allSkills.count) вещей. Отключи ненужные — они перестанут срабатывать.")
                        .font(.footnote)
                        .foregroundColor(.white.opacity(0.6))
                }

                Section("Скиллы") {
                    ForEach(registry.allSkills, id: \.id) { skill in
                        SkillRow(skill: skill, usage: memory.usageCount(skillID: skill.id))
                    }
                }

                Section("Память") {
                    LabeledContent("Сохранено фактов", value: "\(memory.allFacts().count)")
                    Button("Очистить память", role: .destructive) {
                        showClearConfirmation = true
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(
                LinearGradient(
                    colors: [Color(hex: "0A0A1A"), Color(hex: "0F0C29"), Color(hex: "1A1A2E")],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            )
            .navigationTitle("Скиллы Jarvis")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Готово") { dismiss() }
                }
            }
            .confirmationDialog(
                "Очистить всю память Jarvis? Это удалит все сохранённые факты и счётчики.",
                isPresented: $showClearConfirmation,
                titleVisibility: .visible
            ) {
                Button("Очистить", role: .destructive) { memory.clear() }
                Button("Отмена", role: .cancel) {}
            }
            .preferredColorScheme(.dark)
        }
    }
}

/// Строка скилла: иконка, описание, счётчик, вкл/выкл.
private struct SkillRow: View {
    let skill: JarvisSkill
    let usage: Int

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: skill.icon)
                .font(.system(size: 18))
                .foregroundColor(Color(hex: "6C63FF"))
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(skill.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                Text(skill.summary)
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.6))
                    .lineLimit(2)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text("\(usage)×")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.4))
                Toggle("", isOn: Binding(
                    get: { SkillRegistry.isEnabled(skill.id) },
                    set: { SkillRegistry.setEnabled(skill.id, $0) }
                ))
                .labelsHidden()
                .scaleEffect(0.85)
            }
        }
        .padding(.vertical, 4)
    }
}
