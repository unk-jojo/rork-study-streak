import SwiftUI

struct ShareContentSheet: View {
    let contextName: String
    let accentColor: Color
    let sharedHomework: [SharedHomework]
    let sharedClasses: [SharedClass]
    let onShareHomework: (Assignment) -> Void
    let onShareClass: (ClassPeriod) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTab: ShareTab = .received
    @State private var showHomeworkPicker: Bool = false
    @State private var showClassPicker: Bool = false

    enum ShareTab: String, CaseIterable {
        case received = "Shared With Me"
        case share = "Share"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Tab", selection: $selectedTab) {
                    ForEach(ShareTab.allCases, id: \.self) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.top, 8)

                ScrollView {
                    switch selectedTab {
                    case .received:
                        receivedContent
                    case .share:
                        shareContent
                    }
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Shared Content")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showHomeworkPicker) {
                HomeworkPickerSheet(accentColor: accentColor, onSelect: onShareHomework)
            }
            .sheet(isPresented: $showClassPicker) {
                ClassPickerSheet(accentColor: accentColor, onSelect: onShareClass)
            }
        }
    }

    private var receivedContent: some View {
        VStack(spacing: 16) {
            if !sharedHomework.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: "doc.text.fill")
                            .foregroundStyle(accentColor)
                        Text("Shared Homework")
                            .font(.headline)
                    }
                    .padding(.horizontal)

                    ForEach(sharedHomework) { hw in
                        SharedHomeworkCard(homework: hw, accentColor: accentColor)
                    }
                    .padding(.horizontal)
                }
                .padding(.top, 16)
            }

            if !sharedClasses.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: "building.columns.fill")
                            .foregroundStyle(accentColor)
                        Text("Shared Classes")
                            .font(.headline)
                    }
                    .padding(.horizontal)

                    ForEach(sharedClasses) { cls in
                        SharedClassCard(sharedClass: cls, accentColor: accentColor)
                    }
                    .padding(.horizontal)
                }
                .padding(.top, sharedHomework.isEmpty ? 16 : 8)
            }

            if sharedHomework.isEmpty && sharedClasses.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "tray")
                        .font(.system(size: 40))
                        .foregroundStyle(.tertiary)
                    Text("Nothing Shared Yet")
                        .font(.headline)
                    Text("Homework and classes shared in \(contextName) will appear here")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 60)
            }
        }
        .padding(.bottom, 24)
    }

    private var shareContent: some View {
        VStack(spacing: 16) {
            Button {
                showHomeworkPicker = true
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: "doc.text.fill")
                        .font(.title2)
                        .foregroundStyle(accentColor)
                        .frame(width: 48, height: 48)
                        .background(accentColor.opacity(0.1))
                        .clipShape(.rect(cornerRadius: 12))

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Share Homework")
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text("Share an assignment with \(contextName)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
            }
            .buttonStyle(.plain)

            Button {
                showClassPicker = true
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: "building.columns.fill")
                        .font(.title2)
                        .foregroundStyle(.purple)
                        .frame(width: 48, height: 48)
                        .background(Color.purple.opacity(0.1))
                        .clipShape(.rect(cornerRadius: 12))

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Share Class Schedule")
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text("Share a class with \(contextName)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
            }
            .buttonStyle(.plain)
        }
        .padding()
    }
}

private struct SharedHomeworkCard: View {
    let homework: SharedHomework
    let accentColor: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "doc.text.fill")
                .font(.body)
                .foregroundStyle(accentColor)
                .frame(width: 40, height: 40)
                .background(accentColor.opacity(0.1))
                .clipShape(.rect(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 4) {
                Text(homework.assignmentTitle)
                    .font(.subheadline.bold())
                HStack(spacing: 8) {
                    Text(homework.className)
                        .font(.caption)
                        .foregroundStyle(accentColor)
                    Text("·")
                        .foregroundStyle(.tertiary)
                    Text("Due \(homework.dueDate.formatted(.dateTime.month().day()))")
                        .font(.caption)
                        .foregroundStyle(homework.isDueSoon ? .orange : .secondary)
                }
                HStack(spacing: 4) {
                    Text(homework.sharedByEmoji)
                        .font(.caption2)
                    Text("Shared by \(homework.sharedBy)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer()

            if homework.isDueSoon {
                Text("SOON")
                    .font(.system(size: 8, weight: .heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.orange)
                    .clipShape(Capsule())
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

private struct SharedClassCard: View {
    let sharedClass: SharedClass
    let accentColor: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "building.columns.fill")
                .font(.body)
                .foregroundStyle(Color.fromName(sharedClass.colorName))
                .frame(width: 40, height: 40)
                .background(Color.fromName(sharedClass.colorName).opacity(0.1))
                .clipShape(.rect(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 4) {
                Text(sharedClass.className)
                    .font(.subheadline.bold())
                HStack(spacing: 8) {
                    if !sharedClass.teacher.isEmpty {
                        Text(sharedClass.teacher)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if !sharedClass.schedule.isEmpty {
                        Text(sharedClass.schedule)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                HStack(spacing: 4) {
                    Text(sharedClass.sharedByEmoji)
                        .font(.caption2)
                    Text("Shared by \(sharedClass.sharedBy)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer()
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

struct HomeworkPickerSheet: View {
    let accentColor: Color
    let onSelect: (Assignment) -> Void
    @State private var viewModel = HomeworkViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if viewModel.assignments.filter({ !$0.isCompleted }).isEmpty {
                    ContentUnavailableView("No Homework", systemImage: "doc.text", description: Text("Add homework in the Homework Planner first"))
                } else {
                    ForEach(viewModel.assignments.filter { !$0.isCompleted }) { assignment in
                        Button {
                            onSelect(assignment)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: assignment.type.iconName)
                                    .foregroundStyle(Color.fromName(assignment.type.colorName))
                                    .frame(width: 32, height: 32)
                                    .background(Color.fromName(assignment.type.colorName).opacity(0.1))
                                    .clipShape(.rect(cornerRadius: 8))

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(assignment.title)
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.primary)
                                    HStack(spacing: 6) {
                                        Text(assignment.className)
                                            .font(.caption)
                                            .foregroundStyle(accentColor)
                                        Text("Due \(assignment.dueDate.formatted(.dateTime.month().day()))")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }

                                Spacer()

                                Image(systemName: "paperplane.fill")
                                    .font(.caption)
                                    .foregroundStyle(accentColor)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Share Homework")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

struct ClassPickerSheet: View {
    let accentColor: Color
    let onSelect: (ClassPeriod) -> Void
    @State private var viewModel = ClassScheduleViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if viewModel.classes.isEmpty {
                    ContentUnavailableView("No Classes", systemImage: "building.columns", description: Text("Add classes in the Class Schedule first"))
                } else {
                    ForEach(viewModel.classes) { classPeriod in
                        Button {
                            onSelect(classPeriod)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: classPeriod.iconName)
                                    .foregroundStyle(Color.fromName(classPeriod.colorName))
                                    .frame(width: 32, height: 32)
                                    .background(Color.fromName(classPeriod.colorName).opacity(0.1))
                                    .clipShape(.rect(cornerRadius: 8))

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(classPeriod.name)
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.primary)
                                    HStack(spacing: 6) {
                                        if !classPeriod.teacher.isEmpty {
                                            Text(classPeriod.teacher)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        Text(classPeriod.daysString)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }

                                Spacer()

                                Image(systemName: "paperplane.fill")
                                    .font(.caption)
                                    .foregroundStyle(accentColor)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Share Class")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
