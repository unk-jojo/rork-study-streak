import SwiftUI

struct ImportBrightspaceCoursesView: View {
    let viewModel: StudyViewModel
    let brightspaceViewModel: BrightspaceViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedCourseIds: Set<Int> = []
    @State private var isImporting: Bool = false
    @State private var importedCount: Int = 0
    @State private var showSuccess: Bool = false

    private var availableCourses: [BSMyEnrollment] {
        brightspaceViewModel.activeCourses.filter { enrollment in
            viewModel.subjectLinkedToBrightspaceCourse("\(enrollment.orgUnit.id)") == nil
        }
    }

    private var alreadyLinkedCourses: [BSMyEnrollment] {
        brightspaceViewModel.activeCourses.filter { enrollment in
            viewModel.subjectLinkedToBrightspaceCourse("\(enrollment.orgUnit.id)") != nil
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if !brightspaceViewModel.isSignedIn {
                    notSignedInView
                } else if brightspaceViewModel.isLoading {
                    loadingView
                } else if brightspaceViewModel.activeCourses.isEmpty {
                    emptyView
                } else {
                    coursesList
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Import from Brightspace")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Import") {
                        importSelected()
                    }
                    .fontWeight(.semibold)
                    .disabled(selectedCourseIds.isEmpty || isImporting)
                }
            }
            .overlay {
                if showSuccess {
                    successOverlay
                }
            }
        }
    }

    private var coursesList: some View {
        List {
            if !availableCourses.isEmpty {
                Section {
                    Button {
                        if selectedCourseIds.count == availableCourses.count {
                            selectedCourseIds.removeAll()
                        } else {
                            selectedCourseIds = Set(availableCourses.map(\.orgUnit.id))
                        }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: selectedCourseIds.count == availableCourses.count ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(selectedCourseIds.count == availableCourses.count ? .orange : .secondary)
                            Text("Select All")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("\(selectedCourseIds.count) selected")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section("Available Courses") {
                    ForEach(availableCourses, id: \.orgUnit.id) { enrollment in
                        BSImportCourseRow(
                            enrollment: enrollment,
                            isSelected: selectedCourseIds.contains(enrollment.orgUnit.id),
                            onToggle: {
                                if selectedCourseIds.contains(enrollment.orgUnit.id) {
                                    selectedCourseIds.remove(enrollment.orgUnit.id)
                                } else {
                                    selectedCourseIds.insert(enrollment.orgUnit.id)
                                }
                            }
                        )
                    }
                }
            }

            if !alreadyLinkedCourses.isEmpty {
                Section("Already Linked") {
                    ForEach(alreadyLinkedCourses, id: \.orgUnit.id) { enrollment in
                        HStack(spacing: 12) {
                            bsCourseIcon(for: enrollment)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(enrollment.orgUnit.name)
                                    .font(.subheadline.weight(.medium))
                                    .lineLimit(1)
                                if let subject = viewModel.subjectLinkedToBrightspaceCourse("\(enrollment.orgUnit.id)") {
                                    HStack(spacing: 4) {
                                        Image(systemName: "link")
                                            .font(.system(size: 9))
                                        Text("Linked to \(subject.name)")
                                            .font(.caption)
                                    }
                                    .foregroundStyle(.orange)
                                }
                            }

                            Spacer()

                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.orange)
                        }
                        .opacity(0.6)
                    }
                }
            }

            if availableCourses.isEmpty && !alreadyLinkedCourses.isEmpty {
                Section {
                    VStack(spacing: 12) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.title)
                            .foregroundStyle(.orange)
                        Text("All Courses Linked")
                            .font(.subheadline.weight(.semibold))
                        Text("All your Brightspace courses are already linked to subjects.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                }
            }
        }
    }

    private func bsCourseIcon(for enrollment: BSMyEnrollment) -> some View {
        let courseColors: [Color] = [.blue, .green, .purple, .orange, .teal, .indigo, .pink, .mint]
        let hash = abs(enrollment.orgUnit.id.hashValue)
        let color = courseColors[hash % courseColors.count]

        return RoundedRectangle(cornerRadius: 10)
            .fill(color.gradient)
            .frame(width: 40, height: 40)
            .overlay {
                Text(String(enrollment.orgUnit.name.prefix(2)).uppercased())
                    .font(.caption.bold())
                    .foregroundStyle(.white)
            }
    }

    private var notSignedInView: some View {
        VStack(spacing: 20) {
            Image(systemName: "building.columns.fill")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("Not Connected")
                .font(.title3.weight(.bold))
            Text("Sign in to Brightspace first\nfrom the Brightspace section to import courses.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(40)
    }

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .controlSize(.large)
            Text("Loading courses...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var emptyView: some View {
        VStack(spacing: 16) {
            Image(systemName: "tray.fill")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text("No Courses Found")
                .font(.title3.weight(.bold))
            Text("You don't have any active courses\nin Brightspace.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private var successOverlay: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(.orange)
                .symbolEffect(.bounce, value: showSuccess)
            Text("\(importedCount) Course\(importedCount == 1 ? "" : "s") Imported")
                .font(.title3.weight(.bold))
            Text("Linked to your subjects")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(40)
        .background(.ultraThinMaterial)
        .clipShape(.rect(cornerRadius: 24))
        .transition(.scale.combined(with: .opacity))
    }

    private func importSelected() {
        isImporting = true
        var count = 0
        for courseId in selectedCourseIds {
            guard let enrollment = brightspaceViewModel.activeCourses.first(where: { $0.orgUnit.id == courseId }) else { continue }
            viewModel.importBrightspaceCourseAsSubject(
                courseId: "\(enrollment.orgUnit.id)",
                courseName: enrollment.orgUnit.name
            )
            count += 1
        }
        importedCount = count
        isImporting = false

        withAnimation(.spring(duration: 0.4)) {
            showSuccess = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            dismiss()
        }
    }
}

private struct BSImportCourseRow: View {
    let enrollment: BSMyEnrollment
    let isSelected: Bool
    let onToggle: () -> Void

    private let courseColors: [Color] = [.blue, .green, .purple, .orange, .teal, .indigo, .pink, .mint]

    private var courseColor: Color {
        let hash = abs(enrollment.orgUnit.id.hashValue)
        return courseColors[hash % courseColors.count]
    }

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(courseColor.gradient)
                    .frame(width: 40, height: 40)
                    .overlay {
                        Text(String(enrollment.orgUnit.name.prefix(2)).uppercased())
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                    }

                VStack(alignment: .leading, spacing: 3) {
                    Text(enrollment.orgUnit.name)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    HStack(spacing: 8) {
                        if let code = enrollment.orgUnit.code, !code.isEmpty {
                            Text(code)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        if let role = enrollment.access?.classlListRoleName, !role.isEmpty {
                            HStack(spacing: 3) {
                                Image(systemName: "person.fill")
                                    .font(.system(size: 8))
                                Text(role)
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                    }
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? .orange : .secondary)
            }
        }
        .sensoryFeedback(.selection, trigger: isSelected)
    }
}
