import SwiftUI

struct BSSchoolPickerSheet: View {
    let institutions: [(name: String, url: String, region: String)]
    let onSelect: ((name: String, url: String, region: String)) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var searchText: String = ""
    @State private var selectedRegion: String? = nil

    private var regions: [String] {
        var seen = Set<String>()
        var result: [String] = []
        for inst in institutions {
            if seen.insert(inst.region).inserted {
                result.append(inst.region)
            }
        }
        return result
    }

    private var filtered: [(name: String, url: String, region: String)] {
        var list = institutions
        if let region = selectedRegion {
            list = list.filter { $0.region == region }
        }
        if !searchText.isEmpty {
            list = list.filter {
                $0.name.localizedStandardContains(searchText) ||
                $0.url.localizedStandardContains(searchText)
            }
        }
        return list
    }

    private var groupedByRegion: [(region: String, schools: [(name: String, url: String, region: String)])] {
        var dict: [String: [(name: String, url: String, region: String)]] = [:]
        for inst in filtered {
            dict[inst.region, default: []].append(inst)
        }
        let order = regions
        return order.compactMap { region in
            guard let schools = dict[region], !schools.isEmpty else { return nil }
            return (region: region, schools: schools)
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        regionChip(label: "All", isSelected: selectedRegion == nil) {
                            selectedRegion = nil
                        }
                        ForEach(regions, id: \.self) { region in
                            regionChip(label: region, isSelected: selectedRegion == region) {
                                selectedRegion = selectedRegion == region ? nil : region
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 10)
                }
                .background(Color(.systemGroupedBackground))

                List {
                    if groupedByRegion.isEmpty {
                        ContentUnavailableView {
                            Label("No Schools Found", systemImage: "building.2")
                        } description: {
                            Text("Try a different search or clear filters.")
                        }
                    } else {
                        ForEach(groupedByRegion, id: \.region) { group in
                            Section(group.region) {
                                ForEach(group.schools, id: \.url) { school in
                                    Button {
                                        onSelect(school)
                                    } label: {
                                        HStack(spacing: 12) {
                                            ZStack {
                                                RoundedRectangle(cornerRadius: 8)
                                                    .fill(Color.orange.opacity(0.1))
                                                    .frame(width: 34, height: 34)
                                                Text(String(school.name.prefix(1)))
                                                    .font(.caption.bold())
                                                    .foregroundStyle(.orange)
                                            }
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(school.name)
                                                    .font(.subheadline.weight(.medium))
                                                    .foregroundStyle(.primary)
                                                Text(school.url)
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                                    .lineLimit(1)
                                            }
                                            Spacer()
                                            Image(systemName: "chevron.right")
                                                .font(.caption2.weight(.semibold))
                                                .foregroundStyle(.tertiary)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
            .navigationTitle("Find Your School")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Search schools...")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func regionChip(label: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(isSelected ? .white : .secondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(isSelected ? Color.orange : Color(.tertiarySystemGroupedBackground))
                .clipShape(Capsule())
        }
        .sensoryFeedback(.selection, trigger: isSelected)
    }
}
