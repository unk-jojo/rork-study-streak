import SwiftUI
import UIKit
import PhotosUI

struct HomeworkScannerView: View {
    @State private var viewModel = HomeworkScannerViewModel()
    @State private var homeworkVM = HomeworkViewModel()
    @State private var showCamera: Bool = false
    @State private var showPhotoPicker: Bool = false
    @State private var showManualEntry: Bool = false
    @State private var showTaskReview: Bool = false
    @State private var manualText: String = ""
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var addedCount: Int = 0
    @State private var showSuccess: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    scanOptionsSection
                    if !viewModel.extractedTasks.isEmpty {
                        extractedTasksSection
                    }
                    recentScansInfo
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Homework Scanner")
            .sheet(isPresented: $showCamera) {
                CameraProxySheet()
            }
            .photosPicker(isPresented: $showPhotoPicker, selection: $selectedPhoto, matching: .images)
            .onChange(of: selectedPhoto) { _, newValue in
                guard let newValue else { return }
                Task {
                    await processPickedPhoto(newValue)
                }
            }
            .sheet(isPresented: $showManualEntry) {
                ManualEntrySheet(text: $manualText) {
                    viewModel.processScannedText(manualText)
                    manualText = ""
                }
            }
            .alert("Added to Study Plan", isPresented: $showSuccess) {
                Button("OK") {}
            } message: {
                Text("\(addedCount) task\(addedCount == 1 ? "" : "s") added to your homework planner.")
            }
        }
    }

    private var scanOptionsSection: some View {
        VStack(spacing: 16) {
            HStack(spacing: 12) {
                Image(systemName: "doc.viewfinder.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(
                        LinearGradient(colors: [.orange, .red], startPoint: .top, endPoint: .bottom)
                    )

                VStack(alignment: .leading, spacing: 4) {
                    Text("Scan Homework")
                        .font(.title3.bold())
                    Text("Take a photo or import an image of your homework to automatically create tasks.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(
                LinearGradient(
                    colors: [.orange.opacity(0.08), .clear],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .background(.regularMaterial)
            .clipShape(.rect(cornerRadius: 20))

            HStack(spacing: 12) {
                ScanOptionButton(
                    icon: "camera.fill",
                    title: "Camera",
                    subtitle: "Take photo",
                    color: .blue
                ) {
                    showCamera = true
                }

                ScanOptionButton(
                    icon: "photo.on.rectangle",
                    title: "Photos",
                    subtitle: "Pick image",
                    color: .green
                ) {
                    showPhotoPicker = true
                }

                ScanOptionButton(
                    icon: "text.cursor",
                    title: "Manual",
                    subtitle: "Type text",
                    color: .purple
                ) {
                    showManualEntry = true
                }
            }
        }
    }

    private var extractedTasksSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "checklist")
                    .foregroundStyle(.orange)
                Text("Extracted Tasks")
                    .font(.title3.bold())
                Spacer()
                Text("\(viewModel.extractedTasks.filter(\.isSelected).count) selected")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if viewModel.isProcessing {
                HStack {
                    Spacer()
                    ProgressView()
                        .padding()
                    Spacer()
                }
            } else {
                VStack(spacing: 8) {
                    Picker("Class", selection: $viewModel.selectedClassName) {
                        Text("Select Class").tag("")
                        ForEach(viewModel.customClassNames, id: \.self) { name in
                            Text(name).tag(name)
                        }
                    }
                    .pickerStyle(.menu)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 12))

                    ForEach($viewModel.extractedTasks) { $task in
                        ScannedTaskRow(task: $task)
                    }

                    Button {
                        let assignments = viewModel.convertToAssignments()
                        for assignment in assignments {
                            homeworkVM.addAssignment(assignment)
                        }
                        addedCount = assignments.count
                        viewModel.extractedTasks = []
                        viewModel.scannedText = ""
                        showSuccess = true
                    } label: {
                        Label("Add to Study Plan", systemImage: "plus.circle.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(.orange)
                            .foregroundStyle(.white)
                            .clipShape(.rect(cornerRadius: 14))
                    }
                    .disabled(viewModel.extractedTasks.filter(\.isSelected).isEmpty)
                    .padding(.top, 4)
                }
            }

            if let error = viewModel.scanError {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                .padding(12)
                .background(.red.opacity(0.08))
                .clipShape(.rect(cornerRadius: 10))
            }
        }
    }

    private var recentScansInfo: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("How It Works")
                .font(.title3.bold())

            VStack(spacing: 10) {
                HowItWorksRow(step: "1", icon: "camera.fill", title: "Capture", description: "Take a photo of your homework or assignment sheet")
                HowItWorksRow(step: "2", icon: "text.viewfinder", title: "Extract", description: "AI reads and identifies individual tasks")
                HowItWorksRow(step: "3", icon: "checklist", title: "Review", description: "Edit tasks, set due dates and priorities")
                HowItWorksRow(step: "4", icon: "calendar.badge.plus", title: "Plan", description: "Add tasks to your homework planner")
            }
        }
    }

    private func processPickedPhoto(_ item: PhotosPickerItem) async {
        guard let data = try? await item.loadTransferable(type: Data.self),
              let uiImage = UIImage(data: data),
              let cgImage = uiImage.cgImage else {
            viewModel.scanError = "Could not load image"
            return
        }
        viewModel.recognizeText(from: cgImage)
    }
}

private struct ScanOptionButton: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(color)
                    .frame(width: 48, height: 48)
                    .background(color.opacity(0.12))
                    .clipShape(.rect(cornerRadius: 14))

                VStack(spacing: 2) {
                    Text(title)
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

private struct ScannedTaskRow: View {
    @Binding var task: HomeworkScannerViewModel.ScannedTask

    var body: some View {
        HStack(spacing: 12) {
            Button {
                task.isSelected.toggle()
            } label: {
                Image(systemName: task.isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(task.isSelected ? .orange : .secondary)
            }

            VStack(alignment: .leading, spacing: 6) {
                TextField("Task", text: $task.title)
                    .font(.subheadline)

                HStack(spacing: 16) {
                    DatePicker("", selection: $task.dueDate, displayedComponents: .date)
                        .labelsHidden()
                        .scaleEffect(0.85, anchor: .leading)

                    Picker("", selection: $task.priority) {
                        ForEach(Assignment.Priority.allCases, id: \.self) { priority in
                            Label(priority.rawValue, systemImage: priority.iconName).tag(priority)
                        }
                    }
                    .pickerStyle(.menu)
                    .scaleEffect(0.85, anchor: .leading)
                }
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
        .opacity(task.isSelected ? 1 : 0.5)
    }
}

private struct HowItWorksRow: View {
    let step: String
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(spacing: 14) {
            Text(step)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(.orange)
                .clipShape(Circle())

            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(.orange)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.bold())
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
    }
}

private struct CameraProxySheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Spacer()
                Image(systemName: "camera.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(.secondary)
                Text("Camera Preview")
                    .font(.title2)
                    .fontWeight(.semibold)
                Text("Install this app on your device\nvia the Rork App to use the camera.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemGroupedBackground))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

private struct ManualEntrySheet: View {
    @Binding var text: String
    let onProcess: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Paste or type your homework text below. Each line will be converted to a task.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Homework Text") {
                    TextEditor(text: $text)
                        .frame(minHeight: 200)
                }
            }
            .navigationTitle("Enter Homework")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Process") {
                        onProcess()
                        dismiss()
                    }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.large])
    }
}
