import SwiftUI

struct BSSchoolPickerSheet: View {
    let institutions: [(name: String, url: String, region: String)]
    let onSelect: ((name: String, url: String, region: String)) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var searchText: String = ""
    @State private var selectedRegion: String? = nil
    @State private var customURL: String = ""
    @State private var showCustomEntry: Bool = false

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

    private func regionCount(_ region: String) -> Int {
        institutions.filter { $0.region == region }.count
    }

    private var filtered: [(name: String, url: String, region: String)] {
        var list = institutions
        if let region = selectedRegion {
            list = list.filter { $0.region == region }
        }
        if !searchText.isEmpty {
            list = list.filter {
                $0.name.localizedStandardContains(searchText) ||
                $0.url.localizedStandardContains(searchText) ||
                $0.region.localizedStandardContains(searchText)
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
                VStack(spacing: 0) {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(
                                    LinearGradient(colors: [.orange.opacity(0.15), .orange.opacity(0.08)], startPoint: .topLeading, endPoint: .bottomTrailing)
                                )
                                .frame(width: 40, height: 40)
                            Image(systemName: "graduationcap.fill")
                                .font(.body)
                                .foregroundStyle(.orange)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(institutions.count) Schools")
                                .font(.subheadline.weight(.semibold))
                            Text("Search by name, URL, or region")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if let region = selectedRegion {
                            Button {
                                withAnimation(.snappy(duration: 0.2)) { selectedRegion = nil }
                            } label: {
                                HStack(spacing: 4) {
                                    Text(region)
                                        .font(.caption2.weight(.semibold))
                                    Image(systemName: "xmark")
                                        .font(.system(size: 8, weight: .bold))
                                }
                                .foregroundStyle(.orange)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color.orange.opacity(0.1))
                                .clipShape(Capsule())
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 14)
                    .padding(.bottom, 10)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            regionChip(label: "All", count: institutions.count, isSelected: selectedRegion == nil) {
                                withAnimation(.snappy(duration: 0.2)) { selectedRegion = nil }
                            }
                            ForEach(regions, id: \.self) { region in
                                regionChip(label: region, count: regionCount(region), isSelected: selectedRegion == region) {
                                    withAnimation(.snappy(duration: 0.2)) {
                                        selectedRegion = selectedRegion == region ? nil : region
                                    }
                                }
                            }
                        }
                        .padding(.bottom, 10)
                    }
                    .contentMargins(.horizontal, 16)
                }
                .background(Color(.systemGroupedBackground))

                List {
                    if !searchText.isEmpty && filtered.isEmpty {
                        Section {
                            VStack(spacing: 16) {
                                ZStack {
                                    Circle()
                                        .fill(Color(.tertiarySystemGroupedBackground))
                                        .frame(width: 64, height: 64)
                                    Image(systemName: "magnifyingglass")
                                        .font(.title2)
                                        .foregroundStyle(.tertiary)
                                }

                                VStack(spacing: 6) {
                                    Text("No results for \"\(searchText)\"")
                                        .font(.subheadline.weight(.semibold))
                                    Text("Your school might not be listed.\nEnter its Brightspace URL manually below.")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .multilineTextAlignment(.center)
                                }

                                Button {
                                    withAnimation { showCustomEntry = true }
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: "plus.circle.fill")
                                        Text("Enter URL Manually")
                                    }
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.orange)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                        }
                    } else if groupedByRegion.isEmpty {
                        ContentUnavailableView {
                            Label("No Schools Found", systemImage: "building.2")
                        } description: {
                            Text("Try a different search or clear filters.")
                        }
                    } else {
                        ForEach(groupedByRegion, id: \.region) { group in
                            Section {
                                ForEach(group.schools, id: \.url) { school in
                                    Button {
                                        onSelect(school)
                                    } label: {
                                        HStack(spacing: 12) {
                                            ZStack {
                                                RoundedRectangle(cornerRadius: 10)
                                                    .fill(
                                                        LinearGradient(
                                                            colors: [.orange.opacity(0.12), .orange.opacity(0.06)],
                                                            startPoint: .topLeading,
                                                            endPoint: .bottomTrailing
                                                        )
                                                    )
                                                    .frame(width: 38, height: 38)
                                                Text(String(school.name.prefix(1)))
                                                    .font(.subheadline.bold())
                                                    .foregroundStyle(.orange)
                                            }
                                            VStack(alignment: .leading, spacing: 3) {
                                                Text(school.name)
                                                    .font(.subheadline.weight(.medium))
                                                    .foregroundStyle(.primary)
                                                    .lineLimit(1)
                                                Text(school.url)
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                                    .lineLimit(1)
                                            }
                                            Spacer()
                                            Image(systemName: "arrow.right.circle")
                                                .font(.body)
                                                .foregroundStyle(.orange.opacity(0.35))
                                        }
                                    }
                                }
                            } header: {
                                HStack {
                                    Text(group.region)
                                    Spacer()
                                    Text("\(group.schools.count)")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 2)
                                        .background(Color(.tertiarySystemGroupedBackground))
                                        .clipShape(Capsule())
                                }
                            }
                        }
                    }

                    Section {
                        Button {
                            withAnimation { showCustomEntry.toggle() }
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color.blue.opacity(0.1))
                                        .frame(width: 38, height: 38)
                                    Image(systemName: "globe")
                                        .font(.subheadline)
                                        .foregroundStyle(.blue)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Can't find your school?")
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(.primary)
                                    Text("Enter your Brightspace URL manually")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: showCustomEntry ? "chevron.up" : "chevron.down")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                        }

                        if showCustomEntry {
                            VStack(spacing: 12) {
                                HStack(spacing: 10) {
                                    Image(systemName: "link")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                    TextField("myschool.brightspace.com", text: $customURL)
                                        .font(.body)
                                        .textContentType(.URL)
                                        .keyboardType(.URL)
                                        .autocorrectionDisabled()
                                        .textInputAutocapitalization(.never)
                                        .submitLabel(.go)
                                        .onSubmit {
                                            submitCustomURL()
                                        }
                                }
                                .padding(12)
                                .background(Color(.tertiarySystemGroupedBackground))
                                .clipShape(.rect(cornerRadius: 10))

                                Button {
                                    submitCustomURL()
                                } label: {
                                    Text("Connect")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 44)
                                        .background(
                                            customURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                            ? Color.gray
                                            : Color.orange
                                        )
                                        .clipShape(.rect(cornerRadius: 12))
                                }
                                .disabled(customURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                                HStack(alignment: .top, spacing: 6) {
                                    Image(systemName: "lightbulb.fill")
                                        .font(.system(size: 10))
                                        .foregroundStyle(.yellow)
                                        .padding(.top, 1)
                                    Text("Search \"[school name] Brightspace\" on Google, or check your school's IT help page to find the URL.")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    } header: {
                        Text("Manual Entry")
                    }
                }
                .listStyle(.insetGrouped)
            }
            .navigationTitle("Find Your School")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Search school name or URL...")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func submitCustomURL() {
        let trimmed = customURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var cleaned = trimmed
        if cleaned.hasPrefix("https://") { cleaned = String(cleaned.dropFirst(8)) }
        if cleaned.hasPrefix("http://") { cleaned = String(cleaned.dropFirst(7)) }
        while cleaned.hasSuffix("/") { cleaned = String(cleaned.dropLast()) }
        onSelect((name: cleaned, url: cleaned, region: "Custom"))
    }

    private func regionChip(label: String, count: Int, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Text(label)
                    .font(.caption.weight(.semibold))
                if isSelected {
                    Text("\(count)")
                        .font(.system(size: 9, weight: .heavy))
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.white.opacity(0.9))
                        .clipShape(Capsule())
                }
            }
            .foregroundStyle(isSelected ? .white : .secondary)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(isSelected ? Color.orange : Color(.tertiarySystemGroupedBackground))
            .clipShape(Capsule())
        }
        .sensoryFeedback(.selection, trigger: isSelected)
    }
}
