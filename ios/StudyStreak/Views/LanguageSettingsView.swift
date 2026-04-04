import SwiftUI

struct LanguageSettingsView: View {
    @Environment(LocalizationManager.self) private var localization
    @State private var searchText: String = ""

    private var filteredLanguages: [LocalizationManager.AppLanguage] {
        guard !searchText.isEmpty else { return LocalizationManager.AppLanguage.allCases }
        return LocalizationManager.AppLanguage.allCases.filter {
            $0.displayName.localizedCaseInsensitiveContains(searchText) ||
            $0.englishName.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        List {
            ForEach(filteredLanguages) { language in
                Button {
                    withAnimation(.snappy) {
                        localization.currentLanguage = language
                    }
                } label: {
                    HStack(spacing: 14) {
                        Text(language.flag)
                            .font(.title2)
                            .frame(width: 36)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(language.displayName)
                                .font(.body.weight(.medium))
                                .foregroundStyle(.primary)
                            Text(language.englishName)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        if localization.currentLanguage == language {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.title3)
                                .foregroundStyle(.orange)
                                .symbolEffect(.bounce, value: localization.currentLanguage)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(
                    localization.currentLanguage == language
                    ? Color.orange.opacity(0.06)
                    : Color(.secondarySystemGroupedBackground)
                )
            }
        }
        .searchable(text: $searchText, prompt: "Search languages")
        .navigationTitle(localization.localized("settings.language"))
        .navigationBarTitleDisplayMode(.large)
        .sensoryFeedback(.selection, trigger: localization.currentLanguage)
    }
}
