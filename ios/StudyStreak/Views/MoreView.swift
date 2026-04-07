import SwiftUI

struct MoreView: View {
    @Bindable var viewModel: StudyViewModel
    let authService: AuthenticationService
    @State private var petViewModel = StudyPetViewModel()
    @Environment(LocalizationManager.self) private var localization
    @State private var appeared: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    profileHeader
                    quickStatsStrip
                    petBanner
                    toolsSection
                    socialSection
                    planningSection
                    notificationSection
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(localization.localized("tab.more"))
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                    appeared = true
                }
            }
        }
    }

    // MARK: - Profile Header

    private var profileHeader: some View {
        NavigationLink {
            ProfileView(viewModel: viewModel, authService: authService)
        } label: {
            HStack(spacing: 14) {
                profileAvatar

                VStack(alignment: .leading, spacing: 3) {
                    Text(authService.currentUser?.displayName ?? localization.localized("common.student"))
                        .font(.title3.bold())
                        .foregroundStyle(.primary)
                    if let email = authService.currentUser?.email {
                        Text(email)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .padding(8)
                    .background(Color(.tertiarySystemFill))
                    .clipShape(Circle())
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 20))
        }
    }

    private var profileAvatar: some View {
        Group {
            if let photoURL = authService.currentUser?.photoURL,
               let url = URL(string: photoURL) {
                Color(.tertiarySystemFill)
                    .frame(width: 52, height: 52)
                    .overlay {
                        AsyncImage(url: url) { phase in
                            if let image = phase.image {
                                image.resizable().aspectRatio(contentMode: .fill)
                            } else {
                                avatarFallback
                            }
                        }
                        .allowsHitTesting(false)
                    }
                    .clipShape(Circle())
            } else {
                avatarFallback
            }
        }
    }

    private var avatarFallback: some View {
        Circle()
            .fill(
                LinearGradient(
                    colors: [.orange, .pink],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: 52, height: 52)
            .overlay {
                Text(initials)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
    }

    private var initials: String {
        let name = authService.currentUser?.displayName ?? "S"
        let parts = name.split(separator: " ")
        if parts.count >= 2 {
            return "\(parts[0].prefix(1))\(parts[1].prefix(1))".uppercased()
        }
        return String(name.prefix(2)).uppercased()
    }

    // MARK: - Quick Stats

    private var quickStatsStrip: some View {
        HStack(spacing: 0) {
            QuickStatItem(
                icon: "flame.fill",
                value: "\(viewModel.currentStreak)",
                label: "Streak",
                color: .orange
            )

            QuickStatDivider()

            QuickStatItem(
                icon: "clock.fill",
                value: String(format: "%.0f", viewModel.todayTotalMinutes),
                label: "Min Today",
                color: .blue
            )

            QuickStatDivider()

            QuickStatItem(
                icon: "star.fill",
                value: "\(Int(viewModel.focusScore.totalScore))",
                label: "Focus",
                color: .purple
            )

            QuickStatDivider()

            QuickStatItem(
                icon: "book.closed.fill",
                value: "\(viewModel.totalSessions)",
                label: "Sessions",
                color: .green
            )
        }
        .padding(.vertical, 14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    // MARK: - Pet Banner

    private var petBanner: some View {
        NavigationLink {
            StudyPetView(petViewModel: petViewModel, studyViewModel: viewModel)
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.orange.opacity(0.2), .pink.opacity(0.15)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 56, height: 56)

                    if petViewModel.hasPet {
                        Text(petViewModel.pet.species.emoji)
                            .font(.system(size: 28))
                    } else {
                        Image(systemName: "pawprint.fill")
                            .font(.title2)
                            .foregroundStyle(.orange)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    if petViewModel.hasPet {
                        HStack(spacing: 6) {
                            Text(petViewModel.pet.name)
                                .font(.headline)
                                .foregroundStyle(.primary)
                            Text(petViewModel.pet.mood.emoji)
                                .font(.subheadline)
                        }

                        HStack(spacing: 8) {
                            Text("Lvl \(petViewModel.pet.level)")
                                .font(.caption.bold())
                                .foregroundStyle(.orange)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.orange.opacity(0.12))
                                .clipShape(Capsule())

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Color(.tertiarySystemFill))
                                        .frame(height: 6)
                                    Capsule()
                                        .fill(Color.orange)
                                        .frame(width: geo.size.width * petViewModel.pet.levelProgress, height: 6)
                                }
                            }
                            .frame(height: 6)
                        }
                    } else {
                        Text("Study Pet")
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text("Adopt a companion to study with!")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
    }

    // MARK: - Tools

    private var toolsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            MoreSectionHeader(title: localization.localized("more.studyTools"), icon: "sparkles", color: .purple)

            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    NavigationLink {
                        StudyCoachView(viewModel: viewModel)
                    } label: {
                        MoreToolCard(
                            icon: "brain.head.profile.fill",
                            title: localization.localized("more.aiCoach"),
                            subtitle: localization.localized("more.smartHelp"),
                            gradient: [.purple, .indigo]
                        )
                    }

                    NavigationLink {
                        FlashcardsView()
                    } label: {
                        MoreToolCard(
                            icon: "rectangle.on.rectangle.angled",
                            title: localization.localized("more.flashcards"),
                            subtitle: localization.localized("more.studyReview"),
                            gradient: [.blue, .cyan]
                        )
                    }
                }

                HStack(spacing: 10) {
                    NavigationLink {
                        ScanToFlashcardsView()
                    } label: {
                        MoreToolCard(
                            icon: "doc.text.magnifyingglass",
                            title: "Scan → Cards",
                            subtitle: "Notes to flashcards",
                            gradient: [.orange, .red]
                        )
                    }

                    NavigationLink {
                        HomeworkScannerView()
                    } label: {
                        MoreToolCard(
                            icon: "doc.viewfinder",
                            title: localization.localized("more.scanner"),
                            subtitle: localization.localized("more.scanHomework"),
                            gradient: [.teal, .green]
                        )
                    }
                }

                HStack(spacing: 10) {
                    NavigationLink {
                        MusicView()
                    } label: {
                        MoreCompactCard(
                            icon: "music.note",
                            title: localization.localized("more.music"),
                            color: .pink
                        )
                    }

                    NavigationLink {
                        DistractionTrackerView(viewModel: viewModel)
                    } label: {
                        MoreCompactCard(
                            icon: "eye.circle.fill",
                            title: localization.localized("more.focus"),
                            color: .teal
                        )
                    }

                    NavigationLink {
                        BreakActivitiesView(isLongBreak: false, onDismiss: {})
                    } label: {
                        MoreCompactCard(
                            icon: "cup.and.saucer.fill",
                            title: localization.localized("more.breaks"),
                            color: .mint
                        )
                    }

                    NavigationLink {
                        AppBlockerView()
                    } label: {
                        MoreCompactCard(
                            icon: "shield.checkered",
                            title: "Block",
                            color: .red
                        )
                    }
                }
            }

            NavigationLink {
                StudyAvatarView(petViewModel: petViewModel)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "face.smiling")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.pink)
                        .frame(width: 34, height: 34)
                        .background(Color.pink.opacity(0.12))
                        .clipShape(.rect(cornerRadius: 8))

                    Text("Customize Avatar")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(12)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 12))
            }
        }
    }

    // MARK: - Social

    private var socialSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            MoreSectionHeader(title: localization.localized("more.social"), icon: "person.2.fill", color: .blue)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                NavigationLink {
                    StudyWithFriendsView()
                } label: {
                    MoreFeatureCard(
                        icon: "person.2.fill",
                        title: localization.localized("more.friends"),
                        subtitle: localization.localized("more.studyTogether"),
                        color: .blue
                    )
                }

                NavigationLink {
                    StudyGroupsView()
                } label: {
                    MoreFeatureCard(
                        icon: "person.3.fill",
                        title: localization.localized("more.groups"),
                        subtitle: localization.localized("more.joinGroups"),
                        color: .indigo
                    )
                }

                NavigationLink {
                    AccountabilityPartnerView()
                } label: {
                    MoreFeatureCard(
                        icon: "person.2.circle.fill",
                        title: localization.localized("more.partners"),
                        subtitle: localization.localized("more.stayAccountable"),
                        color: .cyan
                    )
                }

                NavigationLink {
                    ShareStreakWrapper()
                } label: {
                    MoreFeatureCard(
                        icon: "square.and.arrow.up",
                        title: localization.localized("more.shareStreak"),
                        subtitle: localization.localized("more.showProgress"),
                        color: .orange
                    )
                }
            }
        }
    }

    // MARK: - Planning

    private var planningSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            MoreSectionHeader(title: localization.localized("more.planning"), icon: "calendar.badge.clock", color: .green)

            VStack(spacing: 0) {
                MoreListNavLink(icon: "calendar.badge.clock", title: "Exam Countdown", subtitle: "Track exams & preparation", color: .red) {
                    ExamCountdownView()
                }

                MoreListDivider()

                MoreListNavLink(icon: "text.book.closed.fill", title: localization.localized("more.homework"), subtitle: localization.localized("more.trackAssignments"), color: .orange) {
                    HomeworkPlannerView()
                }

                MoreListDivider()

                MoreListNavLink(icon: "calendar", title: localization.localized("more.calendar"), subtitle: localization.localized("more.studyCalendar"), color: .red) {
                    CalendarView(viewModel: viewModel)
                }

                MoreListDivider()

                MoreListNavLink(icon: "clock.fill", title: localization.localized("more.schedule"), subtitle: localization.localized("more.classTimetable"), color: .green) {
                    ClassScheduleView()
                }

                MoreListDivider()

                MoreListNavLink(icon: "list.bullet.clipboard.fill", title: localization.localized("more.weeklyPlan"), subtitle: localization.localized("more.organizeWeek"), color: .purple) {
                    WeeklyStudyPlanView()
                }

                MoreListDivider()

                MoreListNavLink(icon: "building.columns.fill", title: localization.localized("more.classroom"), subtitle: localization.localized("more.googleClassroom"), color: .blue) {
                    GoogleClassroomView()
                }

                MoreListDivider()

                MoreListNavLink(icon: "graduationcap.fill", title: "Brightspace", subtitle: "D2L college LMS", color: .orange) {
                    BrightspaceView()
                }
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
    }

    // MARK: - Notifications

    private var notificationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            MoreSectionHeader(title: "Notifications", icon: "bell.badge.fill", color: .red)

            VStack(spacing: 0) {
                MoreListNavLink(icon: "bell.badge.fill", title: "Notification Settings", subtitle: "Study, exams, classes & more", color: .red) {
                    NotificationSettingsView()
                }
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
    }
}

// MARK: - Supporting Components

private struct QuickStatItem: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
            Text(value)
                .font(.system(.headline, design: .rounded).bold())
                .foregroundStyle(.primary)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct QuickStatDivider: View {
    var body: some View {
        Rectangle()
            .fill(Color(.separator).opacity(0.3))
            .frame(width: 1, height: 36)
    }
}

private struct MoreSectionHeader: View {
    let title: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(color)
            Text(title)
                .font(.title3.bold())
        }
        .padding(.top, 4)
    }
}

private struct MoreToolCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let gradient: [Color]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)

            Spacer(minLength: 0)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 90)
        .padding(14)
        .background(
            LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(.rect(cornerRadius: 16))
    }
}

private struct MoreCompactCard: View {
    let icon: String
    let title: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(color)
                .frame(width: 36, height: 36)
                .background(color.opacity(0.12))
                .clipShape(.rect(cornerRadius: 10))

            Text(title)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .padding(.horizontal, 4)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

private struct MoreFeatureCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(color)
                .frame(width: 38, height: 38)
                .background(color.opacity(0.12))
                .clipShape(.rect(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

private struct MoreListNavLink<Destination: View>: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    @ViewBuilder let destination: () -> Destination

    var body: some View {
        NavigationLink {
            destination()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(color.gradient)
                    .clipShape(.rect(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
        }
    }
}

private struct MoreListDivider: View {
    var body: some View {
        Divider().padding(.leading, 60)
    }
}

private struct ShareStreakWrapper: View {
    @State private var friendsVM = FriendsViewModel()

    var body: some View {
        ShareStreakView(viewModel: friendsVM)
    }
}
