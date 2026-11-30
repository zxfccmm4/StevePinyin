//
//  AboutView.swift
//  StevePinyin
//
//  Created by Steve Zhou on 10/31/24.
//

import AppIntents
import ConfettiSwiftUI
import SwiftUI
import UIKit

struct AboutView: View {
    var onShowWhatsNew: (() -> Void)? = nil

    @Environment(\.openURL) private var openURL
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("avatarIntelligenceMode") private var intelligenceModeRawValue: String = AvatarIntelligenceMode.system.rawValue
    @State private var confettiCounter = 0
    @State private var isShowWhatsNewFallback = false
    @State private var isShowPrivacyPolicy = false
    @State private var isShowT9ProblemSolving = false
    @State private var isShowAvatarPackSubmission = false

    private let intelligenceService = AvatarIntelligenceService()

    private var intelligenceMode: Binding<AvatarIntelligenceMode> {
        Binding(
            get: { AvatarIntelligenceMode(rawValue: intelligenceModeRawValue) ?? .system },
            set: { intelligenceModeRawValue = $0.rawValue }
        )
    }

    private var appDisplayName: String {
        Bundle.main.infoDictionary?["CFBundleDisplayName"] as? String ?? "StevePinyin"
    }

    private var versionText: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "3.0"
        return String(format: String(localized: "Version %@"), version)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                luminousAppHeroCard
                intelligenceSection
                shortcutsSection
                quickActionsSection
                connectSection
                thanksSection
                footerButton
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 32)
        }
        .systemCanvasScrollStyle()
        .navigationTitle(String(localized: "About"))
        .navigationBarTitleDisplayMode(.large)
        .confettiCannon(
            counter: $confettiCounter,
            colors: [.red, .orange, .yellow, .green, .blue, .purple, .pink],
            confettiSize: 12,
            radius: 500
        )
        .sheet(isPresented: $isShowWhatsNewFallback) {
            WhatsNewView(presentationMode: .manual)
        }
        .sheet(isPresented: $isShowPrivacyPolicy) {
            PrivacyPolicyView { isShowPrivacyPolicy = false }
        }
        .sheet(isPresented: $isShowT9ProblemSolving) {
            T9ProblemSolvingView()
        }
        .sheet(isPresented: $isShowAvatarPackSubmission) {
            AvatarSubmissionSheet()
        }
    }

    /// Pearlescent sunlit hero harmonizing naturally with the glossy sky-blue AppLogo.
    private var luminousAppHeroCard: some View {
        LuminousHeroCard(cornerRadius: 28, padding: 18, accent: .blue) {
            HStack(alignment: .center, spacing: 16) {
                Button {
                    confettiCounter += 1
                    HapticManager.medium()
                } label: {
                    Image("AppLogo")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 64, height: 64)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .shadow(color: Color.blue.opacity(colorScheme == .dark ? 0.35 : 0.20), radius: 10, x: 0, y: 4)
                }
                .buttonStyle(TactileSurfaceButtonStyle())

                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .center, spacing: 8) {
                        Text(appDisplayName)
                            .font(.title3.weight(.bold))
                            .foregroundStyle(.primary)

                        Text(versionText)
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(.blue)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(Color.blue.opacity(0.12), in: Capsule())
                    }

                    Text(String(localized: "about_app_tagline"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }
        }
    }

    /// Signature iOS 26/27 Apple Intelligence iridescent hairline glow card.
    private var intelligenceSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitleHeader(String(localized: "about_intelligence_section_title"))

            let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "apple.intelligence")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(StudioPalette.appleIntelligenceBorder)

                    Text(String(localized: "about_intelligence_on_device"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                }

                Picker(String(localized: "about_intelligence_mode_picker"), selection: intelligenceMode) {
                    ForEach(AvatarIntelligenceMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                Text(intelligenceService.availabilitySummary(mode: intelligenceMode.wrappedValue))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                shape
                    .fill(StudioPalette.surface)
                    .overlay {
                        shape.strokeBorder(
                            StudioPalette.appleIntelligenceBorder,
                            lineWidth: colorScheme == .dark ? 1.1 : 1.0
                        )
                        .opacity(colorScheme == .dark ? 0.55 : 0.45)
                    }
            }
            .clipShape(shape)
            .shadow(
                color: colorScheme == .dark ? .clear : Color.purple.opacity(0.06),
                radius: 10,
                x: 0,
                y: 4
            )
        }
    }

    private var shortcutsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitleHeader(String(localized: "about_shortcuts_section_title"))

            GlassSectionCard(cornerRadius: 24, padding: 16, tint: .indigo) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(String(localized: "about_shortcuts_description"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    ShortcutsLink()
                        .shortcutsLinkStyle(.automaticOutline)
                }
            }
        }
    }

    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitleHeader(String(localized: "Quick Actions"))

            GlassSectionCard(cornerRadius: 24, padding: 14) {
                VStack(spacing: 4) {
                    GlassRowButton(
                        title: String(localized: "What's New"),
                        subtitle: String(localized: "Discover what's new in this update"),
                        systemImage: "sparkles",
                        tint: .indigo
                    ) {
                        if let onShowWhatsNew {
                            onShowWhatsNew()
                        } else {
                            isShowWhatsNewFallback = true
                        }
                    }

                    InsetRowDivider()

                    GlassRowButton(
                        title: String(localized: "T9 Help"),
                        subtitle: String(localized: "Troubleshoot number-keyboard searching and dialing."),
                        systemImage: "keyboard.fill",
                        tint: .mint
                    ) {
                        isShowT9ProblemSolving = true
                    }

                    InsetRowDivider()

                    NavigationLink {
                        PerformanceDiagnosticsView()
                    } label: {
                        HStack(spacing: 14) {
                            SystemIconBadge(
                                systemImage: "gauge.with.dots.needle.67percent",
                                tint: .cyan,
                                size: 36,
                                cornerRadius: 10,
                                style: .filled
                            )

                            VStack(alignment: .leading, spacing: 2) {
                                Text(String(localized: "about_perf_diagnostics_title"))
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)

                                Text(String(localized: "about_perf_diagnostics_subtitle"))
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                                    .fixedSize(horizontal: false, vertical: true)
                            }

                            Spacer(minLength: 8)

                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 6)
                        .contentShape(.rect)
                    }
                    .buttonStyle(TactileRowButtonStyle())

                    InsetRowDivider()

                    GlassRowButton(
                        title: String(localized: "Avatar Pack Submission"),
                        subtitle: String(localized: "Share your own pack with the community."),
                        systemImage: "person.crop.circle.badge.plus",
                        tint: .pink
                    ) {
                        isShowAvatarPackSubmission = true
                    }

                    InsetRowDivider()

                    GlassRowButton(
                        title: String(localized: "Privacy Policy"),
                        subtitle: String(localized: "Review how StevePinyin handles your data and permissions."),
                        systemImage: "lock.shield.fill",
                        tint: .blue
                    ) {
                        isShowPrivacyPolicy = true
                    }
                }
            }
        }
    }

    private var connectSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitleHeader(String(localized: "Connect"))

            GlassSectionCard(cornerRadius: 24, padding: 14) {
                VStack(spacing: 4) {
                    GlassRowButton(
                        title: String(localized: "Follow on Twitter"),
                        subtitle: String(localized: "Product updates, experiments, and direct contact."),
                        systemImage: "at",
                        tint: .blue,
                        trailingSystemImage: "arrow.up.forward"
                    ) {
                        if let url = URL(string: "https://twitter.com/st7evechou") {
                            openURL(url)
                        }
                    }

                    InsetRowDivider()

                    GlassRowButton(
                        title: String(localized: "Join Telegram Group"),
                        subtitle: String(localized: "Talk with other users and share suggestions."),
                        systemImage: "paperplane.fill",
                        tint: .cyan,
                        trailingSystemImage: "arrow.up.forward"
                    ) {
                        if let url = URL(string: "https://t.me/st7evee") {
                            openURL(url)
                        }
                    }

                    InsetRowDivider()

                    GlassRowButton(
                        title: String(localized: "Feedback"),
                        subtitle: String(localized: "Send bug reports, ideas, or general feedback by email."),
                        systemImage: "envelope.fill",
                        tint: .orange,
                        trailingSystemImage: "arrow.up.forward"
                    ) {
                        if let url = URL(string: "mailto:stevepinyin@hotmail.com?subject=Feedback%20for%20StevePinyin") {
                            openURL(url)
                        }
                    }
                }
            }
        }
    }

    private var thanksSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitleHeader(String(localized: "Special Thanks"))

            GlassSectionCard(cornerRadius: 24, padding: 14) {
                VStack(spacing: 4) {
                    GlassRowButton(
                        title: "ConfettiSwiftUI",
                        subtitle: String(localized: "Add beautiful confetti effects"),
                        systemImage: "sparkles",
                        tint: .purple,
                        trailingSystemImage: "arrow.up.forward"
                    ) {
                        if let url = URL(string: "https://github.com/simibac/ConfettiSwiftUI") {
                            openURL(url)
                        }
                    }

                    InsetRowDivider()

                    GlassRowButton(
                        title: "vCards CN",
                        subtitle: String(localized: "Import common Chinese contact avatars to enhance iOS calling and messaging experience"),
                        systemImage: "person.text.rectangle.fill",
                        tint: .indigo,
                        trailingSystemImage: "arrow.up.forward"
                    ) {
                        if let url = URL(string: "https://github.com/metowolf/vCards") {
                            openURL(url)
                        }
                    }
                }
            }
        }
    }

    private var footerButton: some View {
        HStack {
            Spacer(minLength: 0)
            Button {
                confettiCounter += 1
                HapticManager.medium()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "heart.fill")
                        .foregroundStyle(.pink)
                    Text(String(localized: "Made with love by Steve"))
                        .foregroundStyle(.secondary)
                }
                .font(.footnote.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.capsule)
            Spacer(minLength: 0)
        }
        .padding(.top, 4)
    }
}

#Preview {
    NavigationStack {
        AboutView()
    }
}
