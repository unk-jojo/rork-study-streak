import SwiftUI

struct StudyAvatarView: View {
    @Bindable var petViewModel: StudyPetViewModel
    @State private var selectedSection: AvatarSection = .skin
    @State private var previewBounce: Int = 0

    private enum AvatarSection: String, CaseIterable {
        case skin = "Skin"
        case hair = "Hair"
        case eyes = "Eyes"
        case accessories = "Extras"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                avatarPreview
                sectionPicker
                sectionContent
            }
            .padding(.horizontal)
            .padding(.bottom, 32)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Edit Avatar")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var avatarPreview: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.fromName(petViewModel.avatar.backgroundColor).opacity(0.3), Color.fromName(petViewModel.avatar.backgroundColor).opacity(0.08)],
                            center: .center,
                            startRadius: 0,
                            endRadius: 70
                        )
                    )
                    .frame(width: 140, height: 140)

                AvatarDisplayView(avatar: petViewModel.avatar, size: 110)
                    .scaleEffect(1.0)
                    .symbolEffect(.bounce, value: previewBounce)
            }

            Text("Your Study Avatar")
                .font(.headline)

            Text("Customize your look")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 8)
    }

    private var sectionPicker: some View {
        HStack(spacing: 6) {
            ForEach(AvatarSection.allCases, id: \.self) { section in
                Button {
                    withAnimation(.snappy) { selectedSection = section }
                } label: {
                    Text(section.rawValue)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(selectedSection == section ? .white : .primary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(selectedSection == section ? Color.orange : Color(.tertiarySystemFill))
                        .clipShape(Capsule())
                }
            }
        }
    }

    @ViewBuilder
    private var sectionContent: some View {
        switch selectedSection {
        case .skin:
            skinSection
        case .hair:
            hairSection
        case .eyes:
            eyesSection
        case .accessories:
            accessoriesSection
        }
    }

    private var skinSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Skin Tone")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 60))], spacing: 12) {
                ForEach(StudyAvatar.AvatarSkinTone.allCases, id: \.self) { tone in
                    Button {
                        petViewModel.avatar.skinTone = tone
                        previewBounce += 1
                        petViewModel.saveAvatar()
                    } label: {
                        VStack(spacing: 6) {
                            Text(tone.emoji)
                                .font(.system(size: 32))
                            Text(tone.rawValue.capitalized)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(petViewModel.avatar.skinTone == tone ? Color.orange.opacity(0.12) : Color(.secondarySystemGroupedBackground))
                        .clipShape(.rect(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(petViewModel.avatar.skinTone == tone ? .orange : .clear, lineWidth: 2)
                        )
                    }
                }
            }

            Text("Background Color")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.top, 8)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 44))], spacing: 10) {
                ForEach(Subject.availableColors, id: \.self) { colorName in
                    Button {
                        petViewModel.avatar.backgroundColor = colorName
                        previewBounce += 1
                        petViewModel.saveAvatar()
                    } label: {
                        Circle()
                            .fill(Color.fromName(colorName).gradient)
                            .frame(width: 44, height: 44)
                            .overlay {
                                if petViewModel.avatar.backgroundColor == colorName {
                                    Image(systemName: "checkmark")
                                        .font(.caption.bold())
                                        .foregroundStyle(.white)
                                }
                            }
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    private var hairSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Hair Style")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 90))], spacing: 10) {
                    ForEach(StudyAvatar.AvatarHairStyle.allCases, id: \.self) { style in
                        Button {
                            petViewModel.avatar.hairStyle = style
                            previewBounce += 1
                            petViewModel.saveAvatar()
                        } label: {
                            Text(style.displayName)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(petViewModel.avatar.hairStyle == style ? .white : .primary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(petViewModel.avatar.hairStyle == style ? Color.orange : Color(.tertiarySystemFill))
                                .clipShape(.rect(cornerRadius: 10))
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("Hair Color")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 90))], spacing: 10) {
                    ForEach(StudyAvatar.AvatarHairColor.allCases, id: \.self) { color in
                        Button {
                            petViewModel.avatar.hairColor = color
                            previewBounce += 1
                            petViewModel.saveAvatar()
                        } label: {
                            Text(color.displayName)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(petViewModel.avatar.hairColor == color ? .white : .primary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(petViewModel.avatar.hairColor == color ? Color.orange : Color(.tertiarySystemFill))
                                .clipShape(.rect(cornerRadius: 10))
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    private var eyesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Eye Style")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 12) {
                ForEach(StudyAvatar.AvatarEyeStyle.allCases, id: \.self) { style in
                    Button {
                        petViewModel.avatar.eyeStyle = style
                        previewBounce += 1
                        petViewModel.saveAvatar()
                    } label: {
                        VStack(spacing: 6) {
                            Text(style.emoji)
                                .font(.system(size: 28))
                            Text(style.rawValue.capitalized)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(petViewModel.avatar.eyeStyle == style ? Color.orange.opacity(0.12) : Color(.secondarySystemGroupedBackground))
                        .clipShape(.rect(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(petViewModel.avatar.eyeStyle == style ? .orange : .clear, lineWidth: 2)
                        )
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    private var accessoriesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Accessories")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 12) {
                ForEach(StudyAvatar.AvatarAccessory.allCases, id: \.self) { accessory in
                    Button {
                        if petViewModel.avatar.accessory == accessory {
                            petViewModel.avatar.accessory = nil
                        } else {
                            petViewModel.avatar.accessory = accessory
                        }
                        previewBounce += 1
                        petViewModel.saveAvatar()
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: accessory.icon)
                                .font(.title2)
                                .foregroundStyle(petViewModel.avatar.accessory == accessory ? .orange : .primary)
                            Text(accessory.displayName)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(petViewModel.avatar.accessory == accessory ? Color.orange.opacity(0.12) : Color(.secondarySystemGroupedBackground))
                        .clipShape(.rect(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(petViewModel.avatar.accessory == accessory ? .orange : .clear, lineWidth: 2)
                        )
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }
}

struct AvatarDisplayView: View {
    let avatar: StudyAvatar
    let size: CGFloat

    private var bgColor: Color { Color.fromName(avatar.backgroundColor) }

    var body: some View {
        ZStack {
            Circle()
                .fill(bgColor.gradient)
                .frame(width: size, height: size)

            VStack(spacing: -2) {
                if let accessory = avatar.accessory {
                    Image(systemName: accessory.icon)
                        .font(.system(size: size * 0.15))
                        .foregroundStyle(.white.opacity(0.9))
                        .offset(y: 4)
                }

                Text(avatar.eyeStyle.emoji)
                    .font(.system(size: size * 0.4))
            }
        }
    }
}
