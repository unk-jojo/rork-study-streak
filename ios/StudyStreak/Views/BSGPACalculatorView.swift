import SwiftUI

struct BSGPACalculatorView: View {
    @Bindable var viewModel: BrightspaceViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedCourseId: Int?
    @State private var showWhatIf: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    semesterOverviewCard
                    courseGPAList
                    if let courseId = selectedCourseId {
                        whatIfSection(courseId: courseId)
                    }
                    gradeDistributionCard
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("GPA Calculator")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var semesterOverviewCard: some View {
        VStack(spacing: 16) {
            HStack(spacing: 20) {
                if let gpa = viewModel.estimatedSemesterGPA {
                    VStack(spacing: 4) {
                        Text(String(format: "%.2f", gpa))
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                            .foregroundStyle(gpaColor(gpa))
                        Text("Semester GPA")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Divider().frame(height: 50)
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "book.closed.fill")
                            .font(.caption)
                            .foregroundStyle(.blue)
                        Text("\(viewModel.semesterCreditsAttempted) courses")
                            .font(.subheadline)
                    }
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                        Text("\(viewModel.semesterGradedCourses) with grades")
                            .font(.subheadline)
                    }
                    if let overall = viewModel.overallGPA {
                        HStack(spacing: 8) {
                            Image(systemName: "percent")
                                .font(.caption)
                                .foregroundStyle(.orange)
                            Text("\(Int(overall))% overall avg")
                                .font(.subheadline)
                        }
                    }
                }

                Spacer()
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    private var courseGPAList: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "list.bullet.rectangle.fill")
                    .font(.caption)
                    .foregroundStyle(.indigo)
                Text("Course Grades")
                    .font(.subheadline.bold())
                Spacer()
                Text("Tap to calculate")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            ForEach(viewModel.activeCourses, id: \.orgUnit.id) { enrollment in
                let orgId = enrollment.orgUnit.id
                let avg = viewModel.courseGradeAverage(for: orgId)
                let isSelected = selectedCourseId == orgId

                Button {
                    withAnimation(.snappy(duration: 0.3)) {
                        if selectedCourseId == orgId {
                            selectedCourseId = nil
                        } else {
                            selectedCourseId = orgId
                            viewModel.initializeWhatIfGrades(for: orgId)
                        }
                    }
                } label: {
                    HStack(spacing: 12) {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(courseColor(for: orgId).gradient)
                            .frame(width: 36, height: 36)
                            .overlay {
                                Text(String(enrollment.orgUnit.name.prefix(2)).uppercased())
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white)
                            }

                        VStack(alignment: .leading, spacing: 2) {
                            Text(enrollment.orgUnit.name)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            if let avg {
                                HStack(spacing: 6) {
                                    Text(viewModel.gradeLetter(for: avg))
                                        .font(.caption.bold())
                                        .foregroundStyle(gradeLetterColor(avg))
                                    Text("·")
                                        .foregroundStyle(.tertiary)
                                    Text("\(Int(avg))%")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Text("·")
                                        .foregroundStyle(.tertiary)
                                    Text(String(format: "%.1f", viewModel.gradePoints(for: avg)))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            } else {
                                Text("No grades yet")
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                            .rotationEffect(.degrees(isSelected ? 90 : 0))
                    }
                    .padding(12)
                    .background(isSelected ? courseColor(for: orgId).opacity(0.06) : Color(.tertiarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(isSelected ? courseColor(for: orgId).opacity(0.2) : Color.clear, lineWidth: 1)
                    )
                }
                .sensoryFeedback(.selection, trigger: isSelected)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    @ViewBuilder
    private func whatIfSection(courseId: Int) -> some View {
        let enrollment = viewModel.activeCourses.first { $0.orgUnit.id == courseId }
        let whatIfAvg = viewModel.whatIfAverage(for: courseId)
        let originalAvg = viewModel.courseGradeAverage(for: courseId)

        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "wand.and.stars")
                    .font(.caption)
                    .foregroundStyle(.purple)
                Text("What-If Calculator")
                    .font(.subheadline.bold())
                Spacer()
                Button {
                    viewModel.resetWhatIfGrades(for: courseId)
                } label: {
                    Text("Reset")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.purple)
                }
            }

            if let whatIfAvg, let originalAvg {
                HStack(spacing: 20) {
                    VStack(spacing: 2) {
                        Text("\(Int(originalAvg))%")
                            .font(.title3.bold().monospacedDigit())
                            .foregroundStyle(.secondary)
                        Text("Current")
                            .font(.system(size: 9))
                            .foregroundStyle(.tertiary)
                    }

                    Image(systemName: "arrow.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)

                    VStack(spacing: 2) {
                        Text("\(Int(whatIfAvg))%")
                            .font(.title3.bold().monospacedDigit())
                            .foregroundStyle(whatIfAvg >= originalAvg ? .green : .red)
                        Text("What-If")
                            .font(.system(size: 9))
                            .foregroundStyle(.tertiary)
                    }

                    Spacer()

                    let diff = whatIfAvg - originalAvg
                    if abs(diff) > 0.1 {
                        HStack(spacing: 3) {
                            Image(systemName: diff > 0 ? "arrow.up.right" : "arrow.down.right")
                                .font(.system(size: 10, weight: .bold))
                            Text(String(format: "%+.1f%%", diff))
                                .font(.caption.bold().monospacedDigit())
                        }
                        .foregroundStyle(diff > 0 ? .green : .red)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background((diff > 0 ? Color.green : Color.red).opacity(0.1))
                        .clipShape(Capsule())
                    }
                }
                .padding(12)
                .background(Color(.tertiarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 12))
            }

            if let grades = viewModel.whatIfGrades[courseId] {
                ForEach(Array(grades.enumerated()), id: \.element.id) { index, grade in
                    VStack(spacing: 6) {
                        HStack {
                            Text(grade.name)
                                .font(.caption.weight(.medium))
                                .lineLimit(1)
                            Spacer()
                            Text("\(Int(grade.whatIfNumerator))/\(Int(grade.whatIfDenominator))")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                            if grade.whatIfDenominator > 0 {
                                Text("\(Int(grade.percentage))%")
                                    .font(.caption.weight(.bold).monospacedDigit())
                                    .foregroundStyle(gradeLetterColor(grade.percentage))
                            }
                        }

                        HStack(spacing: 12) {
                            Text("Score")
                                .font(.system(size: 10))
                                .foregroundStyle(.tertiary)
                                .frame(width: 32)
                            Slider(
                                value: Binding(
                                    get: { viewModel.whatIfGrades[courseId]?[index].whatIfNumerator ?? 0 },
                                    set: { viewModel.whatIfGrades[courseId]?[index].whatIfNumerator = $0 }
                                ),
                                in: 0...grade.whatIfDenominator,
                                step: 1
                            )
                            .tint(.purple)
                        }

                        if grade.hasChanged {
                            HStack(spacing: 4) {
                                Image(systemName: "pencil.circle.fill")
                                    .font(.system(size: 9))
                                Text("Modified")
                                    .font(.system(size: 9))
                            }
                            .foregroundStyle(.purple.opacity(0.7))
                        }
                    }
                    .padding(10)
                    .background(grade.hasChanged ? Color.purple.opacity(0.04) : Color(.tertiarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 10))
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private var gradeDistributionCard: some View {
        let dist = viewModel.gradeLetterDistribution
        guard !dist.isEmpty else { return AnyView(EmptyView()) }

        let letterOrder = ["A", "A-", "B+", "B", "B-", "C+", "C", "C-", "D+", "D", "F"]
        let maxCount = dist.values.max() ?? 1

        return AnyView(
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 6) {
                    Image(systemName: "chart.bar.xaxis")
                        .font(.caption)
                        .foregroundStyle(.teal)
                    Text("Grade Distribution")
                        .font(.subheadline.bold())
                    Spacer()
                }

                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(letterOrder, id: \.self) { letter in
                        let count = dist[letter] ?? 0
                        VStack(spacing: 4) {
                            if count > 0 {
                                Text("\(count)")
                                    .font(.system(size: 9, weight: .bold).monospacedDigit())
                                    .foregroundStyle(.primary)
                            }
                            RoundedRectangle(cornerRadius: 4)
                                .fill(count > 0 ? letterBarColor(letter) : Color(.tertiarySystemGroupedBackground))
                                .frame(height: count > 0 ? CGFloat(count) / CGFloat(maxCount) * 60 : 4)
                            Text(letter)
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(count > 0 ? .primary : .tertiary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 90, alignment: .bottom)
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        )
    }

    private func courseColor(for orgId: Int) -> Color {
        let colors: [Color] = [.blue, .green, .purple, .orange, .teal, .indigo, .pink, .mint]
        return colors[abs(orgId.hashValue) % colors.count]
    }

    private func gpaColor(_ gpa: Double) -> Color {
        if gpa >= 3.5 { return .green }
        if gpa >= 3.0 { return .blue }
        if gpa >= 2.0 { return .orange }
        return .red
    }

    private func gradeLetterColor(_ pct: Double) -> Color {
        if pct >= 90 { return .green }
        if pct >= 80 { return .blue }
        if pct >= 70 { return .orange }
        if pct >= 60 { return .yellow }
        return .red
    }

    private func letterBarColor(_ letter: String) -> Color {
        switch letter {
        case "A", "A-": return .green
        case "B+", "B", "B-": return .blue
        case "C+", "C", "C-": return .orange
        case "D+", "D": return .yellow
        default: return .red
        }
    }
}
