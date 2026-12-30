
//
//  SettingsViewController.swift
//  AltStore
//

@preconcurrency import UIKit
import SwiftUI
#if !os(tvOS)
import MessageUI
#endif
import Intents
#if !os(tvOS)
import IntentsUI
#endif

import SemanticVersion
import SideSign
import UniformTypeIdentifiers
@preconcurrency import Minimuxer
import MinimuxerCommon
import Combine

// MARK: - Quản lý Chế độ Giao diện (Tự động / Sáng / Tối)
private enum SettingsAppearanceMode: Int, CaseIterable {
    case system = 0
    case light = 1
    case dark = 2

    private static let defaultsKey = "com.sidestore.settings.appearanceMode"

    static var current: SettingsAppearanceMode {
        get {
            let raw = UserDefaults.standard.integer(forKey: defaultsKey)
            return SettingsAppearanceMode(rawValue: raw) ?? .system
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: defaultsKey)
            if Thread.isMainThread {
                MainActor.assumeIsolated {
                    applyToAllWindows(newValue, animated: true)
                }
            } else {
                Task { @MainActor in
                    applyToAllWindows(newValue, animated: true)
                }
            }
        }
    }

    var title: String {
        switch self {
        case .system: return "自动"
        case .light: return "亮色"
        case .dark: return "暗色"
        }
    }

    var badgeText: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "始终亮色"
        case .dark: return "始终暗色"
        }
    }

    var symbolName: String {
        switch self {
        case .system: return "iphone.gen3"
        case .light: return "sun.max.fill"
        case .dark: return "moon.stars.fill"
        }
    }

    var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: return .unspecified
        case .light: return .light
        case .dark: return .dark
        }
    }

    var swiftUIColorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    @MainActor
    static func applyToAllWindows(_ mode: SettingsAppearanceMode = Self.current, animated: Bool = false) {
        let style = mode.interfaceStyle
        let windows = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }

        for window in windows {
            if animated {
                UIView.transition(with: window, duration: 0.28, options: [.transitionCrossDissolve, .allowAnimatedContent]) {
                    window.overrideUserInterfaceStyle = style
                }
            } else {
                window.overrideUserInterfaceStyle = style
            }
        }
    }
}

// MARK: - Bảng màu Động thông minh (Light Sky Pastel & Dark Midnight Slate)
private struct CSSTheme {
    private static func dynamicColor(light: UIColor, dark: UIColor) -> UIColor {
        return UIColor { traits in
            traits.userInterfaceStyle == .dark ? dark : light
        }
    }

    // Màu chữ luôn trắng tinh (dùng trên nền Hero hoặc nút màu đậm)
    static let alwaysWhite = UIColor.white

    // Nền thẻ chính (Sáng: Trắng tinh | Tối: Xám xanh đêm nổi khối)
    static let white = dynamicColor(
        light: .white,
        dark: UIColor(red: 27/255, green: 31/255, blue: 48/255, alpha: 1.0)
    )

    // Chữ chính (Sáng: Đen sắc nét | Tối: Trắng ngà dịu mắt)
    static let pureBlack = dynamicColor(
        light: UIColor(red: 15/255, green: 20/255, blue: 32/255, alpha: 1.0),
        dark: UIColor(red: 243/255, green: 246/255, blue: 252/255, alpha: 1.0)
    )

    // Chữ phụ
    static let mutedText = dynamicColor(
        light: UIColor(red: 82/255, green: 92/255, blue: 112/255, alpha: 1.0),
        dark: UIColor(red: 175/255, green: 186/255, blue: 210/255, alpha: 1.0)
    )

    // Nền hàng con bên trong
    static let light = dynamicColor(
        light: UIColor(red: 245/255, green: 248/255, blue: 255/255, alpha: 1.0),
        dark: UIColor(red: 36/255, green: 42/255, blue: 62/255, alpha: 1.0)
    )

    // Viền thẻ ngoài & trong
    static let border = dynamicColor(
        light: UIColor(red: 220/255, green: 226/255, blue: 236/255, alpha: 1.0),
        dark: UIColor(white: 1.0, alpha: 0.11)
    )

    static let innerBorder = dynamicColor(
        light: UIColor(red: 222/255, green: 229/255, blue: 240/255, alpha: 1.0),
        dark: UIColor(white: 1.0, alpha: 0.09)
    )

    // Các màu nhấn được tinh chỉnh độ tươi cho cả nền Sáng và Tối
    static let blue = dynamicColor(
        light: UIColor(red: 0/255, green: 122/255, blue: 255/255, alpha: 1.0),
        dark: UIColor(red: 64/255, green: 156/255, blue: 255/255, alpha: 1.0)
    )
    static let purple = dynamicColor(
        light: UIColor(red: 111/255, green: 66/255, blue: 193/255, alpha: 1.0),
        dark: UIColor(red: 162/255, green: 120/255, blue: 248/255, alpha: 1.0)
    )
    static let indigo = dynamicColor(
        light: UIColor(red: 88/255, green: 86/255, blue: 214/255, alpha: 1.0),
        dark: UIColor(red: 130/255, green: 128/255, blue: 255/255, alpha: 1.0)
    )
    static let teal = dynamicColor(
        light: UIColor(red: 20/255, green: 155/255, blue: 178/255, alpha: 1.0),
        dark: UIColor(red: 52/255, green: 205/255, blue: 228/255, alpha: 1.0)
    )
    static let orange = dynamicColor(
        light: UIColor(red: 245/255, green: 122/255, blue: 16/255, alpha: 1.0),
        dark: UIColor(red: 255/255, green: 154/255, blue: 56/255, alpha: 1.0)
    )
    static let green = dynamicColor(
        light: UIColor(red: 36/255, green: 162/255, blue: 68/255, alpha: 1.0),
        dark: UIColor(red: 56/255, green: 212/255, blue: 96/255, alpha: 1.0)
    )
    static let red = dynamicColor(
        light: UIColor(red: 220/255, green: 53/255, blue: 69/255, alpha: 1.0),
        dark: UIColor(red: 255/255, green: 88/255, blue: 104/255, alpha: 1.0)
    )
    static let magenta = dynamicColor(
        light: UIColor(red: 228/255, green: 30/255, blue: 99/255, alpha: 1.0),
        dark: UIColor(red: 255/255, green: 82/255, blue: 142/255, alpha: 1.0)
    )
    static let dark = pureBlack

    // Nền chuyển sắc toàn trang
    static let bgGradientStartColor = dynamicColor(
        light: UIColor(red: 243/255, green: 226/255, blue: 255/255, alpha: 1.0),
        dark: UIColor(red: 17/255, green: 19/255, blue: 31/255, alpha: 1.0)
    )
    static let bgGradientEndColor = dynamicColor(
        light: UIColor(red: 224/255, green: 246/255, blue: 255/255, alpha: 1.0),
        dark: UIColor(red: 12/255, green: 23/255, blue: 38/255, alpha: 1.0)
    )

    static let heroStartColor = dynamicColor(
        light: UIColor(red: 0/255, green: 123/255, blue: 255/255, alpha: 0.95),
        dark: UIColor(red: 22/255, green: 106/255, blue: 228/255, alpha: 0.92)
    )
    static let heroEndColor = dynamicColor(
        light: UIColor(red: 111/255, green: 66/255, blue: 193/255, alpha: 0.92),
        dark: UIColor(red: 98/255, green: 54/255, blue: 184/255, alpha: 0.90)
    )

    static let cardShadowColor = dynamicColor(
        light: UIColor(red: 0/255, green: 123/255, blue: 255/255, alpha: 1.0),
        dark: UIColor.black
    )

    static func cg(_ color: UIColor, for traits: UITraitCollection) -> CGColor {
        return color.resolvedColor(with: traits).cgColor
    }

    static let cornerRadius: CGFloat = 18.0
    static let innerCornerRadius: CGFloat = 14.0

    // SwiftUI Dynamic Colors
    static let suiPrimary = SwiftUI.Color(uiColor: blue)
    static let suiSecondary = SwiftUI.Color(uiColor: purple)
    static let suiGreen = SwiftUI.Color(uiColor: green)
    static let suiRed = SwiftUI.Color(uiColor: red)
    static let suiPureBlack = SwiftUI.Color(uiColor: pureBlack)
    static let suiMutedText = SwiftUI.Color(uiColor: mutedText)
    static let suiCardBackground = SwiftUI.Color(uiColor: white)
    static let suiInnerRowBackground = SwiftUI.Color(uiColor: light)
    static let suiBorder = SwiftUI.Color(uiColor: border)
    static let suiInnerBorder = SwiftUI.Color(uiColor: innerBorder)

    static var suiPageGradient: LinearGradient {
        LinearGradient(
            colors: [
                SwiftUI.Color(uiColor: bgGradientStartColor),
                SwiftUI.Color(uiColor: bgGradientEndColor)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

private final class CSSGradientBackgroundView: UIView {
    override class var layerClass: AnyClass {
        return CAGradientLayer.self
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupGradient()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupGradient()
    }

    func refreshGradientColors() {
        guard let gradientLayer = self.layer as? CAGradientLayer else { return }
        gradientLayer.colors = [
            CSSTheme.cg(CSSTheme.bgGradientStartColor, for: traitCollection),
            CSSTheme.cg(CSSTheme.bgGradientEndColor, for: traitCollection)
        ]
    }

    private func setupGradient() {
        guard let gradientLayer = self.layer as? CAGradientLayer else { return }
        gradientLayer.startPoint = CGPoint(x: 0.0, y: 0.0)
        gradientLayer.endPoint = CGPoint(x: 1.0, y: 1.0)
        refreshGradientColors()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.hasDifferentColorAppearance(comparedTo: traitCollection) == true {
            refreshGradientColors()
        }
    }
}

// MARK: - Cell Chọn Giao Diện Hiển Thị (3 Lựa chọn: Tự động / Sáng / Tối)
private final class AppearanceSelectorTableViewCell: UITableViewCell {
    static let reuseIdentifier = "AppearanceSelectorTableViewCell"

    var onSelectMode: ((SettingsAppearanceMode) -> Void)?

    private let cardView = UIView()
    private let descriptionLabel = UILabel()
    private let buttonsStack = UIStackView()
    private var optionButtons: [SettingsAppearanceMode: UIButton] = [:]

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }

    private func setupUI() {
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear

        cardView.translatesAutoresizingMaskIntoConstraints = false
        cardView.backgroundColor = CSSTheme.white
        cardView.layer.cornerRadius = CSSTheme.cornerRadius
        cardView.layer.cornerCurve = .continuous
        cardView.layer.borderWidth = 1.1
        contentView.addSubview(cardView)

        let iconBadge = UIView()
        iconBadge.translatesAutoresizingMaskIntoConstraints = false
        iconBadge.backgroundColor = CSSTheme.indigo.withAlphaComponent(0.14)
        iconBadge.layer.cornerRadius = 8
        iconBadge.layer.borderWidth = 1.0
        iconBadge.layer.borderColor = CSSTheme.indigo.withAlphaComponent(0.28).cgColor
        iconBadge.tag = 5101

        let iconView = UIImageView()
        iconView.translatesAutoresizingMaskIntoConstraints = false
        let symCfg = UIImage.SymbolConfiguration(pointSize: 13.5, weight: .bold)
        iconView.image = UIImage(systemName: "circle.lefthalf.filled", withConfiguration: symCfg)
        iconView.tintColor = CSSTheme.indigo
        iconBadge.addSubview(iconView)

        descriptionLabel.translatesAutoresizingMaskIntoConstraints = false
        descriptionLabel.text = "应用配色模式"
        descriptionLabel.font = UIFont.systemFont(ofSize: 15, weight: .bold)
        descriptionLabel.textColor = CSSTheme.pureBlack

        let topRow = UIStackView(arrangedSubviews: [iconBadge, descriptionLabel])
        topRow.translatesAutoresizingMaskIntoConstraints = false
        topRow.axis = .horizontal
        topRow.alignment = .center
        topRow.spacing = 10

        buttonsStack.translatesAutoresizingMaskIntoConstraints = false
        buttonsStack.axis = .horizontal
        buttonsStack.distribution = .fillEqually
        buttonsStack.spacing = 8

        for mode in SettingsAppearanceMode.allCases {
            let btn = UIButton(type: .system)
            btn.tag = mode.rawValue
            btn.translatesAutoresizingMaskIntoConstraints = false
            btn.layer.cornerRadius = 12.5
            btn.layer.cornerCurve = .continuous
            btn.layer.borderWidth = 1.15
            btn.titleLabel?.font = UIFont.systemFont(ofSize: 13.5, weight: .bold)
            btn.addTarget(self, action: #selector(modeButtonTapped(_:)), for: .touchUpInside)
            optionButtons[mode] = btn
            buttonsStack.addArrangedSubview(btn)
        }

        cardView.addSubview(topRow)
        cardView.addSubview(buttonsStack)

        NSLayoutConstraint.activate([
            cardView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            cardView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            cardView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 2),
            cardView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -2),

            iconBadge.widthAnchor.constraint(equalToConstant: 28),
            iconBadge.heightAnchor.constraint(equalToConstant: 28),
            iconView.centerXAnchor.constraint(equalTo: iconBadge.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: iconBadge.centerYAnchor),

            topRow.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 12),
            topRow.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 14),
            topRow.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -14),

            buttonsStack.topAnchor.constraint(equalTo: topRow.bottomAnchor, constant: 11),
            buttonsStack.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 12),
            buttonsStack.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -12),
            buttonsStack.heightAnchor.constraint(equalToConstant: 40),
            buttonsStack.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -12)
        ])

        refreshAppearance(selected: SettingsAppearanceMode.current)
    }

    @objc private func modeButtonTapped(_ sender: UIButton) {
        guard let mode = SettingsAppearanceMode(rawValue: sender.tag) else { return }
        #if !os(tvOS)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif
        UIView.animate(withDuration: 0.16, delay: 0, options: [.curveEaseOut]) {
            sender.transform = CGAffineTransform(scaleX: 0.96, y: 0.96)
        } completion: { _ in
            UIView.animate(withDuration: 0.22, delay: 0, usingSpringWithDamping: 0.65, initialSpringVelocity: 0.5) {
                sender.transform = .identity
            }
        }
        refreshAppearance(selected: mode)
        onSelectMode?(mode)
    }

    func refreshAppearance(selected: SettingsAppearanceMode) {
        let isDark = (traitCollection.userInterfaceStyle == .dark)
        cardView.backgroundColor = CSSTheme.white
        cardView.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: traitCollection)
        cardView.layer.shadowColor = CSSTheme.cg(CSSTheme.cardShadowColor, for: traitCollection)
        cardView.layer.shadowOffset = CGSize(width: 0, height: 5)
        cardView.layer.shadowRadius = 12
        cardView.layer.shadowOpacity = isDark ? 0.28 : 0.08

        if let badge = cardView.viewWithTag(5101) {
            badge.backgroundColor = CSSTheme.indigo.withAlphaComponent(0.15)
            badge.layer.borderColor = CSSTheme.cg(CSSTheme.indigo.withAlphaComponent(0.32), for: traitCollection)
        }
        descriptionLabel.textColor = CSSTheme.pureBlack

        for (mode, btn) in optionButtons {
            let isSelected = (mode == selected)
            let symConfig = UIImage.SymbolConfiguration(pointSize: 12.5, weight: .bold)
            let image = UIImage(systemName: mode.symbolName, withConfiguration: symConfig)
            btn.setImage(image, for: .normal)
            btn.setTitle("  \(mode.title)", for: .normal)

            let activeTint: UIColor = {
                switch mode {
                case .system: return CSSTheme.blue
                case .light: return CSSTheme.orange
                case .dark: return CSSTheme.purple
                }
            }()

            if isSelected {
                btn.backgroundColor = activeTint
                btn.tintColor = CSSTheme.alwaysWhite
                btn.setTitleColor(CSSTheme.alwaysWhite, for: .normal)
                btn.layer.borderColor = CSSTheme.cg(activeTint, for: traitCollection)
                btn.layer.shadowColor = CSSTheme.cg(activeTint, for: traitCollection)
                btn.layer.shadowOffset = CGSize(width: 0, height: 3)
                btn.layer.shadowRadius = 6
                btn.layer.shadowOpacity = 0.32
            } else {
                btn.backgroundColor = CSSTheme.light
                btn.tintColor = activeTint
                btn.setTitleColor(CSSTheme.pureBlack, for: .normal)
                btn.layer.borderColor = CSSTheme.cg(CSSTheme.innerBorder, for: traitCollection)
                btn.layer.shadowOpacity = 0.0
            }
        }
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.hasDifferentColorAppearance(comparedTo: traitCollection) == true {
            refreshAppearance(selected: SettingsAppearanceMode.current)
        }
    }
}

private enum SettingsAnisetteDefaultsHelper {
    static var currentServerURL: String {
        let menuURL = UserDefaults.standard.menuAnisetteURL.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        if !menuURL.isEmpty {
            return menuURL
        }
        if let textInput = UserDefaults.standard.textInputAnisetteURL?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines),
           !textInput.isEmpty {
            return textInput
        }
        if let custom = UserDefaults.standard.customAnisetteURL?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines),
           !custom.isEmpty {
            return custom
        }
        return AppConstants.Anisette.Servers.defaultServerURL
    }

    static func selectServerFromList(_ url: String) {
        let trimmed = url.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        UserDefaults.standard.textServer = false
        UserDefaults.standard.menuAnisetteURL = trimmed
        UserDefaults.standard.textInputAnisetteURL = trimmed
        UserDefaults.standard.customAnisetteURL = trimmed
    }

    static func setCustomServerURL(_ url: String) {
        let trimmed = url.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        UserDefaults.standard.menuAnisetteURL = trimmed
        UserDefaults.standard.textInputAnisetteURL = trimmed
        UserDefaults.standard.customAnisetteURL = trimmed
    }
}

private struct SettingsBounceButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some SwiftUI.View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.26, dampingFraction: 0.68), value: configuration.isPressed)
    }
}

private struct SettingsSkySectionCard<Content: SwiftUI.View>: SwiftUI.View {
    @Environment(\.colorScheme) private var colorScheme

    let title: String
    let icon: String
    let color: SwiftUI.Color
    var statusOK: Bool? = nil
    var trailingView: AnyView? = nil
    var footerText: String? = nil
    @ViewBuilder let content: Content

    var body: some SwiftUI.View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                            .fill(color.opacity(0.16))
                            .frame(width: 22, height: 22)
                        SwiftUI.Image(systemName: icon)
                            .font(.system(size: 11.5, weight: .heavy))
                            .foregroundColor(color)
                    }

                    SwiftUI.Text(title.uppercased())
                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                        .foregroundColor(CSSTheme.suiPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)

                    if let statusOK = statusOK {
                        SwiftUI.Image(systemName: statusOK ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(statusOK ? CSSTheme.suiGreen : CSSTheme.suiRed)
                            .animation(.spring(), value: statusOK)
                    }

                    Spacer(minLength: 4)

                    if let trailingView = trailingView {
                        trailingView
                    }
                }

                RoundedRectangle(cornerRadius: 1.75)
                    .fill(
                        LinearGradient(
                            colors: [CSSTheme.suiPrimary, CSSTheme.suiSecondary],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 38, height: 3.5)
            }
            .padding(.horizontal, 4)

            VStack(alignment: .leading, spacing: 10) {
                content
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(CSSTheme.suiCardBackground)
            .clipShape(RoundedRectangle(cornerRadius: CSSTheme.cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: CSSTheme.cornerRadius, style: .continuous)
                    .stroke(CSSTheme.suiBorder, lineWidth: 1.1)
            )
            .shadow(
                color: colorScheme == .dark ? SwiftUI.Color.black.opacity(0.32) : CSSTheme.suiPrimary.opacity(0.09),
                radius: 14,
                x: 0,
                y: 6
            )

            if let footerText = footerText {
                SwiftUI.Text(footerText)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(CSSTheme.suiMutedText)
                    .padding(.horizontal, 6)
                    .padding(.top, 2)
            }
        }
    }
}

@MainActor
private final class SettingsAnisetteViewModel: ObservableObject {
    @Published var isAnisetteOK: Bool = true
    @Published var isAnisetteAutoRotationEnabled: Bool = !UserDefaults.standard.disableAnisetteRotation
    @Published var selectedAnisetteServerURL: String = SettingsAnisetteDefaultsHelper.currentServerURL
    @Published var anisetteDetail: String = ""
    @Published var servers: [AnisetteServerItem] = []
    @Published var isLoading: Bool = false

    init() {
        UserDefaults.standard.useOnDeviceAnisette = false
        updateInstantStatus()
    }

    func updateInstantStatus() {
        if UserDefaults.standard.useOnDeviceAnisette {
            UserDefaults.standard.useOnDeviceAnisette = false
        }
        isAnisetteOK = true
        isAnisetteAutoRotationEnabled = !UserDefaults.standard.disableAnisetteRotation

        let selectedURL = SettingsAnisetteDefaultsHelper.currentServerURL
        selectedAnisetteServerURL = selectedURL
        let serverHost = URL(string: selectedURL)?.host ?? selectedURL
        anisetteDetail = "稳定：\(serverHost)"
    }

    func setAnisetteAutoRotationEnabled(_ enabled: Bool) {
        UserDefaults.standard.disableAnisetteRotation = !enabled
        updateInstantStatus()
    }

    func selectAnisetteServerURL(_ urlString: String, isCustom: Bool = false) {
        if isCustom {
            SettingsAnisetteDefaultsHelper.setCustomServerURL(urlString)
        } else {
            SettingsAnisetteDefaultsHelper.selectServerFromList(urlString)
        }
        UserDefaults.standard.useOnDeviceAnisette = false
        updateInstantStatus()
    }

    func loadCachedAndSync(customPrefix: String) async {
        let local = await AnisetteServersManager.shared.loadLocalServers().filter { !$0.isHidden }
        if !local.isEmpty {
            self.servers = mergeWithCurrent(local, customPrefix: customPrefix)
        }
        await refreshFromRemote(customPrefix: customPrefix)
    }

    func refreshFromRemote(customPrefix: String) async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        if let synced = try? await AnisetteServersManager.shared.syncWithRemote() {
            let visible = synced.filter { !$0.isHidden }
            self.servers = mergeWithCurrent(visible, customPrefix: customPrefix)
        } else {
            let local = await AnisetteServersManager.shared.loadLocalServers().filter { !$0.isHidden }
            self.servers = mergeWithCurrent(local, customPrefix: customPrefix)
        }
    }

    func reloadCurrentSelection(customPrefix: String) async {
        let local = await AnisetteServersManager.shared.loadLocalServers().filter { !$0.isHidden }
        self.servers = mergeWithCurrent(local, customPrefix: customPrefix)
    }

    private func mergeWithCurrent(_ items: [AnisetteServerItem], customPrefix: String) -> [AnisetteServerItem] {
        var result = items
        if result.isEmpty {
            result = [
                AnisetteServerItem(
                    name: "SideStore (New)",
                    address: AppConstants.Anisette.Servers.defaultServerURL,
                    isHidden: false
                )
            ]
        }
        let current = SettingsAnisetteDefaultsHelper.currentServerURL.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        if !current.isEmpty,
           !result.contains(where: { $0.address.caseInsensitiveCompare(current) == .orderedSame }) {
            let host = URL(string: current)?.host ?? current
            result.insert(AnisetteServerItem(name: "\(customPrefix) (\(host))", address: current, isHidden: false), at: 0)
        }
        return result
    }
}

private struct SettingsAnisetteSheetView: SwiftUI.View {
    @StateObject private var vm = SettingsAnisetteViewModel()
    @State private var customServerInput: String = ""
    @Environment(\.dismiss) private var dismiss
    var onDismiss: (() -> Void)? = nil

    private let customServerPrefix = "自定义服务器"

    private func isRecommendedSideStoreNew(_ server: AnisetteServerItem) -> Bool {
        let lowerName = server.name.lowercased()
        return lowerName.contains("sidestore (new)")
            || (lowerName.contains("sidestore") && lowerName.contains("new"))
    }

    var body: some SwiftUI.View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(CSSTheme.suiGreen.opacity(0.16))
                                .frame(width: 48, height: 48)
                            SwiftUI.Image(systemName: "checkmark.shield.fill")
                                .font(.system(size: 23, weight: .bold))
                                .foregroundColor(CSSTheme.suiGreen)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            SwiftUI.Text("稳定的 Anisette 服务器")
                                .font(.system(size: 16.5, weight: .bold))
                                .foregroundColor(CSSTheme.suiPureBlack)
                            SwiftUI.Text(vm.anisetteDetail)
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundColor(CSSTheme.suiMutedText)
                        }
                        Spacer()
                    }
                    .padding(14)
                    .background(CSSTheme.suiCardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: CSSTheme.cornerRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: CSSTheme.cornerRadius, style: .continuous)
                            .stroke(CSSTheme.suiBorder, lineWidth: 1.1)
                    )
                    .shadow(color: CSSTheme.suiPrimary.opacity(0.08), radius: 10, x: 0, y: 5)

                    SettingsSkySectionCard(
                        title: "Anisette 认证模式",
                        icon: "slider.horizontal.3",
                        color: CSSTheme.suiPrimary
                    ) {
                        Toggle(isOn: Binding(
                            get: { vm.isAnisetteAutoRotationEnabled },
                            set: { vm.setAnisetteAutoRotationEnabled($0) }
                        )) {
                            HStack(spacing: 10) {
                                SwiftUI.Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(CSSTheme.suiSecondary)
                                    .frame(width: 28)
                                VStack(alignment: .leading, spacing: 4) {
                                    SwiftUI.Text("自动")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(CSSTheme.suiPureBlack)
                                }
                            }
                        }
                        .tint(CSSTheme.suiPrimary)
                        .padding(12)
                        .background(CSSTheme.suiInnerRowBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(CSSTheme.suiInnerBorder, lineWidth: 1)
                        )
                    }

                    SettingsSkySectionCard(
                        title: "CHỌN MÁY CHỦ ANISETTE",
                        icon: "server.rack",
                        color: CSSTheme.suiSecondary,
                        trailingView: vm.isLoading ? AnyView(ProgressView().tint(CSSTheme.suiPrimary)) : nil
                    ) {
                        VStack(spacing: 8) {
                            ForEach(vm.servers) { server in
                                let isSelected = (vm.selectedAnisetteServerURL.caseInsensitiveCompare(server.address) == .orderedSame)
                                let isRecommended = isRecommendedSideStoreNew(server)

                                SwiftUI.Button {
                                    vm.selectAnisetteServerURL(server.address, isCustom: false)
                                    Task { await vm.reloadCurrentSelection(customPrefix: customServerPrefix) }
                                } label: {
                                    HStack(spacing: 12) {
                                        SwiftUI.Image(systemName: isSelected ? "checkmark.circle.fill" : "globe")
                                            .font(.system(size: 20, weight: .semibold))
                                            .foregroundColor(isSelected ? CSSTheme.suiPrimary : CSSTheme.suiSecondary.opacity(0.8))

                                        VStack(alignment: .leading, spacing: 3) {
                                            HStack(spacing: 6) {
                                                SwiftUI.Text(server.name)
                                                    .font(.system(size: 15, weight: .bold))
                                                    .foregroundColor(CSSTheme.suiPureBlack)

                                                if isRecommended {
                                                    SwiftUI.Text("推荐")
                                                        .font(.system(size: 10.5, weight: .heavy))
                                                        .padding(.horizontal, 7)
                                                        .padding(.vertical, 2.5)
                                                        .background(CSSTheme.suiGreen.opacity(0.18))
                                                        .foregroundColor(CSSTheme.suiGreen)
                                                        .clipShape(Capsule())
                                                }
                                            }
                                            SwiftUI.Text(server.address)
                                                .font(.system(size: 12.5, weight: .medium))
                                                .foregroundColor(CSSTheme.suiMutedText)
                                                .lineLimit(1)
                                        }
                                        Spacer()
                                        if isSelected {
                                            SwiftUI.Text("当前使用")
                                                .font(.system(size: 11.5, weight: .bold))
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 4)
                                                .background(CSSTheme.suiPrimary.opacity(0.18))
                                                .foregroundColor(CSSTheme.suiPrimary)
                                                .clipShape(Capsule())
                                        }
                                    }
                                    .padding(12)
                                    .background(CSSTheme.suiInnerRowBackground)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(
                                                isSelected
                                                ? CSSTheme.suiPrimary.opacity(0.75)
                                                : (isRecommended ? CSSTheme.suiGreen.opacity(0.45) : CSSTheme.suiInnerBorder),
                                                lineWidth: isSelected ? 1.5 : 1.1
                                            )
                                    )
                                }
                                .buttonStyle(SettingsBounceButtonStyle())
                            }
                        }

                        Divider().padding(.vertical, 2)

                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 6) {
                                SwiftUI.Image(systemName: "link.badge.plus")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(CSSTheme.suiPrimary)
                                SwiftUI.Text("或输入自定义服务器地址：")
                                    .font(.system(size: 13.5, weight: .bold))
                                    .foregroundColor(CSSTheme.suiPureBlack)
                            }

                            HStack(spacing: 8) {
                                TextField(AppConstants.Anisette.Servers.defaultServerURL, text: $customServerInput)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(CSSTheme.suiPureBlack)
                                    .keyboardType(.URL)
                                    .autocapitalization(.none)
                                    .disableAutocorrection(true)
                                    .padding(10)
                                    .background(CSSTheme.suiInnerRowBackground)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .stroke(CSSTheme.suiInnerBorder, lineWidth: 1)
                                    )

                                SwiftUI.Button {
                                    let trimmed = customServerInput.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
                                    guard !trimmed.isEmpty else { return }
                                    vm.selectAnisetteServerURL(trimmed, isCustom: true)
                                    Task { await vm.reloadCurrentSelection(customPrefix: customServerPrefix) }
                                    customServerInput = ""
                                } label: {
                                    HStack(spacing: 4) {
                                        SwiftUI.Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 13.5, weight: .bold))
                                        SwiftUI.Text("保存")
                                            .font(.system(size: 14.5, weight: .bold))
                                    }
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .background(CSSTheme.suiPrimary)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .shadow(color: CSSTheme.suiPrimary.opacity(0.35), radius: 5, x: 0, y: 3)
                                }
                                .buttonStyle(SettingsBounceButtonStyle())
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(CSSTheme.suiPageGradient.ignoresSafeArea())
            .navigationTitle("Anisette 服务器")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 6) {
                        SwiftUI.Image(systemName: "server.rack")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(CSSTheme.suiPrimary)
                        SwiftUI.Text("Anisette 服务器")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(CSSTheme.suiPrimary)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    SwiftUI.Button("Xong") {
                        onDismiss?()
                        dismiss()
                    }
                    .font(.headline)
                    .foregroundColor(CSSTheme.suiPrimary)
                }
            }
            .task {
                vm.updateInstantStatus()
                await vm.loadCachedAndSync(customPrefix: customServerPrefix)
            }
        }
        .preferredColorScheme(SettingsAppearanceMode.current.swiftUIColorScheme)
        .onDisappear {
            onDismiss?()
        }
    }
}

@MainActor
private final class SettingsPairingKeepAliveManager {
    static let shared = SettingsPairingKeepAliveManager()
    private var bgTask: UIBackgroundTaskIdentifier = .invalid
    private var isKeepAliveActive: Bool = false
    private var lifecycleCancellables = Set<AnyCancellable>()

    private init() {
        NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self = self, self.isKeepAliveActive else { return }
                self.refreshBackgroundTaskToken()
            }
            .store(in: &lifecycleCancellables)

        NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self = self, self.isKeepAliveActive else { return }
                self.refreshBackgroundTaskToken()
            }
            .store(in: &lifecycleCancellables)
    }

    func setKeepAlive(_ active: Bool) {
        guard isKeepAliveActive != active else { return }
        isKeepAliveActive = active
        if active {
            refreshBackgroundTaskToken()
        } else {
            endCurrentToken()
        }
    }

    private func refreshBackgroundTaskToken() {
        let oldTask = bgTask
        bgTask = UIApplication.shared.beginBackgroundTask(withName: "com.sidestore.settings.wirelessPairing.keepAlive") { [weak self] in
            Task { @MainActor in
                self?.endCurrentToken()
            }
        }
        if oldTask != .invalid {
            UIApplication.shared.endBackgroundTask(oldTask)
        }
    }

    private func endCurrentToken() {
        guard bgTask != .invalid else { return }
        let taskToEnd = bgTask
        bgTask = .invalid
        UIApplication.shared.endBackgroundTask(taskToEnd)
    }
}

private struct SettingsGuideStepRow: SwiftUI.View {
    let num: String
    var title: String? = nil
    let text: LocalizedStringKey

    var body: some SwiftUI.View {
        HStack(alignment: .top, spacing: 11) {
            SwiftUI.Text(num)
                .font(.system(size: 13, weight: .heavy))
                .foregroundColor(.white)
                .frame(width: 26, height: 26)
                .background(
                    Circle().fill(
                        LinearGradient(
                            colors: [CSSTheme.suiPrimary, CSSTheme.suiSecondary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                )
                .shadow(color: CSSTheme.suiPrimary.opacity(0.25), radius: 3, x: 0, y: 2)
                .padding(.top, 1)

            VStack(alignment: .leading, spacing: 4) {
                if let title = title {
                    SwiftUI.Text(title)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(CSSTheme.suiPureBlack)
                }
                SwiftUI.Text(text)
                    .font(.system(size: 13.8, weight: .regular))
                    .foregroundColor(CSSTheme.suiPureBlack)
                    .lineSpacing(2.5)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(11)
        .background(CSSTheme.suiInnerRowBackground)
        .clipShape(RoundedRectangle(cornerRadius: CSSTheme.innerCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: CSSTheme.innerCornerRadius, style: .continuous)
                .stroke(CSSTheme.suiInnerBorder, lineWidth: 1)
        )
    }
}

private struct SettingsPairingSheetView: SwiftUI.View {
    @StateObject private var wirelessVM = WirelessPairViewModel()
    @StateObject private var pairingMgmtVM = PairingFileManagementViewModel()

    @State private var statusBannerMessage: String? = nil
    @State private var isStatusBannerSuccess: Bool = false
    @State private var isExportSheetPresented = false
    @State private var exportFileURL: URL? = nil
    @State private var didPressInstallPairing = false
    @State private var showDeleteConfirmAlert = false

    @Environment(\.dismiss) private var dismiss
    var onDismiss: (() -> Void)? = nil

    private var installedPairingURLForExport: URL? {
        if let url = wirelessVM.shareSheetURL, FileManager.default.fileExists(atPath: url.path) {
            return url
        }
        return nil
    }

    var body: some SwiftUI.View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    if let banner = statusBannerMessage {
                        HStack(spacing: 10) {
                            SwiftUI.Image(systemName: isStatusBannerSuccess ? "checkmark.seal.fill" : "info.circle.fill")
                                .foregroundColor(isStatusBannerSuccess ? CSSTheme.suiGreen : CSSTheme.suiPrimary)
                            SwiftUI.Text(banner)
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundColor(CSSTheme.suiPureBlack)
                            Spacer()
                        }
                        .padding(12)
                        .background((isStatusBannerSuccess ? CSSTheme.suiGreen : CSSTheme.suiPrimary).opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: CSSTheme.innerCornerRadius, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: CSSTheme.innerCornerRadius, style: .continuous)
                                .stroke(CSSTheme.suiBorder, lineWidth: 1)
                        )
                    }

                    ios27DirectPairingCard
                    pcPairingGuideCard
                }
                .padding(16)
            }
            .background(CSSTheme.suiPageGradient.ignoresSafeArea())
            .navigationTitle("配对与已配对设备")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 6) {
                        SwiftUI.Image(systemName: "iphone.radiowaves.left.and.right")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(CSSTheme.suiPrimary)
                        SwiftUI.Text("配对与已配对设备")
                            .font(.system(size: 16.5, weight: .bold))
                            .foregroundColor(CSSTheme.suiPrimary)
                            .lineLimit(1)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    SwiftUI.Button("Xong") {
                        if wirelessVM.isAdvertising {
                            wirelessVM.togglePairing()
                        }
                        SettingsPairingKeepAliveManager.shared.setKeepAlive(false)
                        onDismiss?()
                        dismiss()
                    }
                    .font(.headline)
                    .foregroundColor(CSSTheme.suiPrimary)
                }
            }
            .onDisappear {
                if wirelessVM.isAdvertising {
                    wirelessVM.togglePairing()
                }
                SettingsPairingKeepAliveManager.shared.setKeepAlive(false)
                onDismiss?()
            }
            .alert("删除配对文件？", isPresented: $showDeleteConfirmAlert) {
                SwiftUI.Button("删除", role: .destructive) {
                    PairingFileManager.shared.resetAllPairingFiles()
                    isStatusBannerSuccess = false
                    statusBannerMessage = "已从应用中删除全部配对文件。"
                }
                SwiftUI.Button("取消", role: .cancel) {}
            } message: {
                SwiftUI.Text("当前配对文件将从应用中彻底删除。你需要重新配对或导入新文件，才能安装和续期应用。")
            }
            #if !os(tvOS)
            .fileImporter(
                isPresented: $pairingMgmtVM.showFileImporter,
                allowedContentTypes: pairingMgmtVM.allowedPairingTypes
            ) { result in
                pairingMgmtVM.handleImportResult(result)
                Task { @MainActor in
                    let proto = PairingFileManager.shared.persistedActiveProtocol
                        ?? PairingFileManager.shared.preferredProtocol
                        ?? .rppairing
                    try? await minimuxerSwitchPairingProtocol(to: proto)
                    if case .success = result {
                        isStatusBannerSuccess = true
                        statusBannerMessage = "配对文件已导入并激活成功！"
                    }
                }
            }
            #endif
            .sheet(isPresented: Binding(
                get: { wirelessVM.pinCode != nil && !isExportSheetPresented },
                set: { if !$0 { wirelessVM.pinCode = nil } }
            )) {
                if let pin = wirelessVM.pinCode {
                    if #available(iOS 16.0, tvOS 16.0, *) {
                        WirelessPairPinDialog(pin: pin) { wirelessVM.pinCode = nil }
                            .presentationDetents([.fraction(0.45), .medium])
                            .presentationDragIndicator(.visible)
                    } else {
                        WirelessPairPinDialog(pin: pin) { wirelessVM.pinCode = nil }
                    }
                }
            }
            .sheet(isPresented: $isExportSheetPresented) {
                if let fileURL = exportFileURL {
                    ActivityViewController(activityItems: [fileURL])
                }
            }
            .onChange(of: wirelessVM.isAdvertising) { advertising in
                SettingsPairingKeepAliveManager.shared.setKeepAlive(advertising)
            }
            .onChange(of: wirelessVM.pairedDevice != nil) { isPaired in
                if isPaired, let pairedURL = wirelessVM.shareSheetURL {
                    wirelessVM.pinCode = nil
                    wirelessVM.isShareSheetPresented = false
                    SettingsPairingKeepAliveManager.shared.setKeepAlive(false)

                    PairingFileManager.shared.resetAllPairingFiles()
                    try? PairingFileManager.shared.importPairingFile(from: pairedURL, preferred: .rppairing)
                    Task { @MainActor in
                        try? await minimuxerSwitchPairingProtocol(to: .rppairing)
                        isStatusBannerSuccess = true
                        statusBannerMessage = "配对成功，配对文件已激活！"
                    }
                }
            }
        }
        .preferredColorScheme(SettingsAppearanceMode.current.swiftUIColorScheme)
    }

    private var ios27DirectPairingCard: some SwiftUI.View {
        SettingsSkySectionCard(
            title: "第 1 部分：iOS 27 上直接配对",
            icon: "iphone.radiowaves.left.and.right",
            color: CSSTheme.suiPrimary
        ) {
            VStack(alignment: .leading, spacing: 10) {
                SettingsGuideStepRow(
                    num: "1",
                    title: "开始发送配对信号",
                    text: LocalizedStringKey("点击下方 **\"在 iPhone 上开始配对\"** 按钮，应用将发送配对信号。")
                )

                SettingsGuideStepRow(
                    num: "2",
                    title: "在设置中开启开发者模式",
                    text: LocalizedStringKey("回到主屏幕（不要上滑关闭应用），打开 **设置（Settings）** ➔ **隐私与安全性** ➔ 拉到最底部选择 **开发者模式（Developer Mode）**。")
                )

                SettingsGuideStepRow(
                    num: "3",
                    title: "输入 6 位 PIN 码（自动导入并激活）",
                    text: LocalizedStringKey("在开发者模式中，删除旧配对设备（如有），然后点击 **Pair with SideStore** 并输入锁屏密码。查看本应用显示的 **6 位码**，填入设置后点击 **配对**。应用将**自动导入并立即激活配对**！")
                )

                SettingsGuideStepRow(
                    num: "4",
                    title: "导出备份配对文件（推荐）",
                    text: LocalizedStringKey("配对完成后，点击绿色 **“导出配对文件（备份）”** 按钮 ➔ 选择 **存储到文件（Save to Files）**，以便重装应用时备份留存。")
                )
            }

            Divider().padding(.vertical, 2)

            VStack(spacing: 10) {
                if let pin = wirelessVM.pinCode {
                    VStack(spacing: 6) {
                        SwiftUI.Text("MÃ PIN GHÉP NỐI 6 CHỮ SỐ")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(CSSTheme.suiPrimary)
                        SwiftUI.Text(pin)
                            .font(.system(size: 30, weight: .heavy, design: .monospaced))
                            .tracking(6)
                            .foregroundColor(CSSTheme.suiPureBlack)
                            .padding(.vertical, 6)
                            .padding(.horizontal, 18)
                            .background(RoundedRectangle(cornerRadius: 10).fill(CSSTheme.suiPrimary.opacity(0.15)))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 4)
                }

                if let errorMsg = wirelessVM.errorMessage {
                    SwiftUI.Text(errorMsg)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(CSSTheme.suiRed)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                SwiftUI.Button {
                    didPressInstallPairing = true
                    wirelessVM.togglePairing()
                    SettingsPairingKeepAliveManager.shared.setKeepAlive(wirelessVM.isAdvertising)
                } label: {
                    HStack(spacing: 8) {
                        SwiftUI.Image(systemName: wirelessVM.isAdvertising ? "stop.circle.fill" : "antenna.radiowaves.left.and.right")
                            .font(.system(size: 17, weight: .bold))
                        SwiftUI.Text(wirelessVM.isAdvertising
                                     ? "停止配对"
                                     : "在 iPhone 上开始配对")
                            .font(.system(size: 15.5, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(wirelessVM.isAdvertising ? CSSTheme.suiRed : CSSTheme.suiPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .shadow(color: (wirelessVM.isAdvertising ? CSSTheme.suiRed : CSSTheme.suiPrimary).opacity(0.35), radius: 6, x: 0, y: 4)
                }
                .buttonStyle(SettingsBounceButtonStyle())

                if didPressInstallPairing || installedPairingURLForExport != nil {
                    SwiftUI.Button {
                        if let pairedURL = installedPairingURLForExport {
                            wirelessVM.pinCode = nil
                            exportFileURL = pairedURL
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                                isExportSheetPresented = true
                            }
                        } else {
                            isStatusBannerSuccess = false
                            statusBannerMessage = "导出备份文件前，请先完成第 2、3 步（在设置 ➔ 开发者模式中输入 6 位码）。"
                        }
                    } label: {
                        HStack(spacing: 8) {
                            SwiftUI.Image(systemName: "square.and.arrow.up.fill")
                                .font(.system(size: 17, weight: .bold))
                            SwiftUI.Text("导出配对文件（备份）")
                                .font(.system(size: 15.5, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(installedPairingURLForExport != nil ? CSSTheme.suiGreen : CSSTheme.suiGreen.opacity(0.65))
                        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        .shadow(color: CSSTheme.suiGreen.opacity(0.35), radius: 6, x: 0, y: 4)
                    }
                    .buttonStyle(SettingsBounceButtonStyle())
                    .transition(.scale.combined(with: .opacity))
                }

                SwiftUI.Button {
                    pairingMgmtVM.promptImport(for: .rppairing)
                } label: {
                    HStack(spacing: 8) {
                        SwiftUI.Image(systemName: "square.and.arrow.down.fill")
                            .font(.system(size: 17, weight: .bold))
                        SwiftUI.Text("导入已有配对文件（来自文件）")
                            .font(.system(size: 15.5, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(CSSTheme.suiSecondary)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .shadow(color: CSSTheme.suiSecondary.opacity(0.35), radius: 6, x: 0, y: 4)
                }
                .buttonStyle(SettingsBounceButtonStyle())

                SwiftUI.Button {
                    showDeleteConfirmAlert = true
                } label: {
                    HStack(spacing: 8) {
                        SwiftUI.Image(systemName: "trash.fill")
                            .font(.system(size: 17, weight: .bold))
                        SwiftUI.Text("删除当前配对文件")
                            .font(.system(size: 15.5, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(CSSTheme.suiRed)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .shadow(color: CSSTheme.suiRed.opacity(0.35), radius: 6, x: 0, y: 4)
                }
                .buttonStyle(SettingsBounceButtonStyle())
            }
            .padding(12)
            .background(CSSTheme.suiInnerRowBackground)
            .clipShape(RoundedRectangle(cornerRadius: CSSTheme.innerCornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: CSSTheme.innerCornerRadius, style: .continuous)
                    .stroke(CSSTheme.suiInnerBorder, lineWidth: 1)
            )
        }
    }

    private var pcPairingGuideCard: some SwiftUI.View {
        SettingsSkySectionCard(
            title: "第 2 部分：iOS 27 下通过电脑配对",
            icon: "laptopcomputer.and.iphone",
            color: CSSTheme.suiSecondary
        ) {
            HStack(alignment: .top, spacing: 8) {
                SwiftUI.Image(systemName: "info.circle.fill")
                    .foregroundColor(CSSTheme.suiPrimary)
                    .font(.system(size: 16, weight: .bold))
                    .padding(.top, 1)
                SwiftUI.Text(LocalizedStringKey("**必备准备：**\n• **Windows：** 安装从 Apple 官网直接下载的 **iTunes** 和 **iCloud**（**不要**用 Microsoft Store 版本）。\n• **数据线连接：** 将 iPhone 数据线插入电脑，**保持 iPhone 屏幕解锁**，点击**信任（Trust）**并在提示时输入锁屏密码。\n• **重要提示：** 每次更改锁屏密码或重置设置后，旧配对文件都会失效，需要重新生成。"))
                    .font(.system(size: 13.5, weight: .regular))
                    .foregroundColor(CSSTheme.suiPureBlack)
                    .lineSpacing(2)
            }
            .padding(12)
            .background(CSSTheme.suiPrimary.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(CSSTheme.suiPrimary.opacity(0.30), lineWidth: 1)
            )

            VStack(alignment: .leading, spacing: 10) {
                SettingsGuideStepRow(
                    num: "1",
                    title: "方法 1：使用 idevice_pair（官方推荐）",
                    text: LocalizedStringKey("• 下载并打开 **idevice_pair**（Windows / macOS / Linux），在顶部菜单选择你的 iPhone。\n• 保持 iPhone 解锁停留在主屏幕 ➔ 点击 **Generate** 生成文件。\n• **自动导入：** 在下方 **App Management** 中，点击 **SideStore**（或 **LiveContainer**）旁的 **Install** 按钮，直接把配对文件复制到应用。\n• **备份文件：** 点击 **Export** 将 `.mobiledevicepairing` 文件保存到电脑，传到 iPhone（通过 AirDrop / Zalo / iCloud Drive）➔ **存储到文件** ➔ 点击下方 **“导入配对文件”** 按钮。")
                )

                SettingsGuideStepRow(
                    num: "2",
                    title: "方法 2：使用 iloader（自动安装并导入配对）",
                    text: LocalizedStringKey("• 在电脑上下载并打开 **iloader**，用数据线连接已点击**信任（Trust）**的 iPhone。\n• 在 **iloader** 界面选择 **Manage / Install Pairing File**，工具会自动生成配对文件并直接复制到 **SideStore / LiveContainer** 目录，无需手动操作。")
                )

                SettingsGuideStepRow(
                    num: "3",
                    title: "方法 3：使用 jitterbugpair（命令行工具）",
                    text: LocalizedStringKey("• 下载并解压 **jitterbugpair**（Windows / macOS / Linux）。\n• 解锁 iPhone 屏幕 ➔ 运行 **`jitterbugpair.exe`**（Windows）或在终端运行 **`./jitterbugpair`**（macOS/Linux）。\n• 工具会在同一目录生成 **`<UDID>.mobiledevicepairing`** 文件。将该文件传到 iPhone ➔ 选择 **存储到文件（Save to Files）** ➔ 点击下方 **“导入配对文件”** 按钮。")
                )
            }

            VStack(spacing: 10) {
                SwiftUI.Button {
                    pairingMgmtVM.promptImport(for: .rppairing)
                } label: {
                    HStack(spacing: 8) {
                        SwiftUI.Image(systemName: "folder.fill.badge.plus")
                            .font(.system(size: 17, weight: .bold))
                        SwiftUI.Text("导入配对文件")
                            .font(.system(size: 15, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(CSSTheme.suiPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .shadow(color: CSSTheme.suiPrimary.opacity(0.35), radius: 6, x: 0, y: 4)
                }
                .buttonStyle(SettingsBounceButtonStyle())

                SwiftUI.Button {
                    showDeleteConfirmAlert = true
                } label: {
                    HStack(spacing: 8) {
                        SwiftUI.Image(systemName: "trash.fill")
                            .font(.system(size: 17, weight: .bold))
                        SwiftUI.Text("删除当前配对文件")
                            .font(.system(size: 15, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(CSSTheme.suiRed)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .shadow(color: CSSTheme.suiRed.opacity(0.35), radius: 6, x: 0, y: 4)
                }
                .buttonStyle(SettingsBounceButtonStyle())
            }
            .padding(.top, 4)
        }
    }
}

extension SettingsViewController
{
    fileprivate enum Section: Int, CaseIterable
    {
        case signIn
        case account
        case patreon
        case display
        case appRefresh
        case instructions
        case techyThings
        case credits
        case betaTesting
        case advancedSettings
        case diagnostics
    }

    fileprivate enum AppRefreshRow: Int, CaseIterable
    {
        case backgroundRefresh
        case noIdleTimeout
        case addToSiri
        case disableAppLimit

        static var allCases: [AppRefreshRow] {
            return []
        }
    }

    fileprivate enum CreditsRow: Int, CaseIterable
    {
        case developer
        case operations
        case designer
        case softwareLicenses
    }

    fileprivate enum TechyThingsRow: Int, CaseIterable
    {
        case healthCheck
        case errorLog
        case storageExplorer
        case clearCache

        static var allCases: [TechyThingsRow] {
            return [.errorLog, .clearCache]
        }
    }

    fileprivate enum AdvancedSettingsRow: Int, CaseIterable
    {
        case sendFeedback
        case refreshAttempts
        case refreshSideJITServer
        case pairingFileManagement
        case anisetteServers
        case connectionConfig
        case networkDiscovery
        case developerServices
        case profileManagement
        case certificateManagement
        case backupAndRestore
        case userCustomizations

        static var allCases: [AdvancedSettingsRow] {
            return [
                .anisetteServers,
                .pairingFileManagement,
                .refreshAttempts,
                .refreshSideJITServer,
                .certificateManagement,
                .userCustomizations
            ]
        }
    }

    fileprivate enum BetaTestingRow: Int, CaseIterable {
        case betaUpdates
        case betaTrack

        static var allCases: [BetaTestingRow] {
            return []
        }
    }

    fileprivate enum DiagnosticsRow: Int, CaseIterable
    {
        case developerOptions
        case experimentalFeatures

        static var allCases: [DiagnosticsRow] {
            return []
        }
    }

    fileprivate enum UnifiedSettingsItem: CaseIterable
    {
        case anisetteServers
        case pairingAndDevices
        case refreshAttempts
        case refreshSideJITServer
        case certificateManagement
        case userCustomizations
        case errorLog
        case clearCache

        static var activeItems: [UnifiedSettingsItem] {
            return [
                .anisetteServers,
                .pairingAndDevices,
                .refreshAttempts,
                .refreshSideJITServer,
                .certificateManagement,
                .userCustomizations,
                .errorLog,
                .clearCache
            ]
        }

        var iconSpec: (symbol: String, color: UIColor, showChevron: Bool) {
            switch self {
            case .anisetteServers:
                return ("server.rack", CSSTheme.blue, true)
            case .pairingAndDevices:
                return ("iphone.radiowaves.left.and.right", CSSTheme.purple, true)
            case .refreshAttempts:
                return ("clock.arrow.circlepath", CSSTheme.green, true)
            case .refreshSideJITServer:
                return ("bolt.horizontal.circle.fill", CSSTheme.orange, true)
            case .certificateManagement:
                return ("checkmark.shield.fill", CSSTheme.purple, true)
            case .userCustomizations:
                return ("paintbrush.pointed.fill", CSSTheme.indigo, true)
            case .errorLog:
                return ("doc.text.magnifyingglass", CSSTheme.teal, true)
            case .clearCache:
                return ("trash.fill", CSSTheme.magenta, false)
            }
        }

        var originalIndexPath: IndexPath {
            switch self {
            case .anisetteServers:
                return IndexPath(row: AdvancedSettingsRow.anisetteServers.rawValue, section: Section.advancedSettings.rawValue)
            case .pairingAndDevices:
                return IndexPath(row: AdvancedSettingsRow.pairingFileManagement.rawValue, section: Section.advancedSettings.rawValue)
            case .refreshAttempts:
                return IndexPath(row: AdvancedSettingsRow.refreshAttempts.rawValue, section: Section.advancedSettings.rawValue)
            case .refreshSideJITServer:
                return IndexPath(row: AdvancedSettingsRow.refreshSideJITServer.rawValue, section: Section.advancedSettings.rawValue)
            case .certificateManagement:
                return IndexPath(row: AdvancedSettingsRow.certificateManagement.rawValue, section: Section.advancedSettings.rawValue)
            case .userCustomizations:
                return IndexPath(row: AdvancedSettingsRow.userCustomizations.rawValue, section: Section.advancedSettings.rawValue)
            case .errorLog:
                return IndexPath(row: TechyThingsRow.errorLog.rawValue, section: Section.techyThings.rawValue)
            case .clearCache:
                return IndexPath(row: TechyThingsRow.clearCache.rawValue, section: Section.techyThings.rawValue)
            }
        }
    }
}

final class SettingsViewController: UITableViewController
{
    private var activeTeam: ALTTeam?
    private var accountStatus: AccountVerificationRow.Status = .completed
    private var accountVerificationTask: Task<Void, Never>?

    private var isAccountDetailsExpanded: Bool = false

    private var prototypeHeaderFooterView: SettingsHeaderFooterView!
    private var heroGradientLayer: CAGradientLayer?
    private weak var footerThanksCard: UIView?

    private var floatingBackButton: UIButton?

    private static var inlineBadgeImageCache: [String: UIImage] = [:]

    @IBOutlet private var betaTrackLabel: UILabel!
    @IBOutlet private var betaTrackPopupButton: UIButton!

    private var debugGestureCounter = 0
    private weak var debugGestureTimer: Timer?

    @IBOutlet private var accountNameLabel: UILabel!
    @IBOutlet private var accountEmailLabel: UILabel!
    @IBOutlet private var accountTypeLabel: UILabel!

    @IBOutlet private var backgroundRefreshSwitch: UISwitch!
    @IBOutlet private var noIdleTimeoutSwitch: UISwitch!
    @IBOutlet private var disableAppLimitSwitch: UISwitch!
    @IBOutlet private var betaUpdatesSwitch: UISwitch!
    @IBOutlet private var verboseOperationsLoggingSwitch: UISwitch!
    @IBOutlet private var altSignVerboseLoggingSwitch: UISwitch!
    @IBOutlet private var minimuxerVerboseLoggingSwitch: UISwitch!
    @IBOutlet private var rotateLogsOnStartupSwitch: UISwitch!
    @IBOutlet private var disableResponseCachingSwitch: UISwitch!

    @IBOutlet private var mastodonButton: UIButton!
    @IBOutlet private var threadsButton: UIButton!
    @IBOutlet private var twitterButton: UIButton!
    @IBOutlet private var githubButton: UIButton!

    @IBOutlet private var versionLabel: UILabel!
    @IBOutlet private var recreateDatabaseSwitch: UISwitch!

    #if !os(tvOS)
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return self.traitCollection.userInterfaceStyle == .dark ? .lightContent : .darkContent
    }
    #endif

    private static var exportDBInProgress = false
    private static var deleteDBInProgress = false

    required init?(coder aDecoder: NSCoder)
    {
        super.init(coder: aDecoder)
        NotificationCenter.default.addObserver(self, selector: #selector(SettingsViewController.openPatreonSettings(_:)), name: AppDelegate.openPatreonSettingsDeepLinkNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(SettingsViewController.openErrorLog(_:)), name: ToastView.openErrorLogNotification, object: nil)
    }

    deinit
    {
        NotificationCenter.default.removeObserver(self)
    }

    private func forceDisableRemovedSettings() {
        UserDefaults.standard.useOnDeviceAnisette = false
        UserDefaults.standard.isBackgroundRefreshEnabled = false
        UserDefaults.standard.isIdleTimeoutDisableEnabled = false
        UserDefaults.standard.isAppLimitDisabled = false
        UserDefaults.standard.isBetaUpdatesEnabled = false
        UserDefaults.standard.isDebugModeEnabled = false

        self.backgroundRefreshSwitch?.isOn = false
        self.noIdleTimeoutSwitch?.isOn = false
        self.disableAppLimitSwitch?.isOn = false
        self.betaUpdatesSwitch?.isOn = false
    }

    override func viewDidLoad()
    {
        super.viewDidLoad()

        let nib = UINib(nibName: "SettingsHeaderFooterView", bundle: nil)
        self.prototypeHeaderFooterView = nib.instantiate(withOwner: nil, options: nil)[0] as? SettingsHeaderFooterView
        self.tableView.register(nib, forHeaderFooterViewReuseIdentifier: "HeaderFooterView")
        self.tableView.register(AppearanceSelectorTableViewCell.self, forCellReuseIdentifier: AppearanceSelectorTableViewCell.reuseIdentifier)

        SettingsAppearanceMode.applyToAllWindows(SettingsAppearanceMode.current, animated: false)
        self.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle
        self.tableView.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle

        self.forceDisableRemovedSettings()

        self.title = nil
        self.navigationItem.title = nil
        self.navigationController?.delegate = self
        self.navigationController?.setNavigationBarHidden(true, animated: false)
        #if !os(tvOS)
        self.navigationItem.largeTitleDisplayMode = .never
        self.navigationController?.interactivePopGestureRecognizer?.delegate = self
        self.navigationController?.interactivePopGestureRecognizer?.isEnabled = true
        #endif

        self.versionLabel.attributedText = getVersionAttributedString()
        self.versionLabel.isUserInteractionEnabled = true
        self.versionLabel.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(copyVersionLabelTapped)))
        self.versionLabel.numberOfLines = 0
        self.versionLabel.lineBreakMode = .byWordWrapping
        self.versionLabel.setNeedsUpdateConstraints()

        self.tableView.contentInset.top = 0
        self.tableView.contentInset.bottom = 50
        if #available(iOS 15.0, tvOS 15.0, *) {
            self.tableView.sectionHeaderTopPadding = 0
        }

        self.applySmartWebCSSTheme()

        self.update()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if let heroHeader = self.tableView.tableHeaderView,
           let heroCard = heroHeader.subviews.first {
            self.heroGradientLayer?.frame = heroCard.bounds
        }
        self.enforceUniformCardBackgroundOnAccountRows()
    }

    override func viewWillAppear(_ animated: Bool)
    {
        super.viewWillAppear(animated)
        SettingsAppearanceMode.applyToAllWindows(SettingsAppearanceMode.current, animated: false)
        self.navigationController?.setNavigationBarHidden(true, animated: animated)
        self.forceDisableRemovedSettings()
        self.update()
        self.restoreVisibleCellsCardBackground()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        SettingsAppearanceMode.applyToAllWindows(SettingsAppearanceMode.current, animated: false)
        self.restoreVisibleCellsCardBackground()
    }

    override func viewWillDisappear(_ animated: Bool)
    {
        super.viewWillDisappear(animated)
        self.accountVerificationTask?.cancel()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.hasDifferentColorAppearance(comparedTo: traitCollection) == true {
            Self.inlineBadgeImageCache.removeAll()
            self.refreshDynamicCGColorsAndReload()
        }
    }

    override func shouldPerformSegue(withIdentifier identifier: String, sender: Any?) -> Bool {
        if identifier == "anisetteServers" || identifier == "pairingFileManagement" {
            return false
        }
        return super.shouldPerformSegue(withIdentifier: identifier, sender: sender)
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        let controller = segue.destination
        controller.title = nil
        controller.navigationItem.title = nil
        #if !os(tvOS)
        controller.navigationItem.largeTitleDisplayMode = .never
        #endif

        if segue.identifier == "anisetteServers" || segue.identifier == "developerServices" || segue.identifier == "profileManagement" || segue.identifier == "certificateManagement" || segue.identifier == "diagnostics" {
            self.show(controller, sender: nil)
        } else {
            super.prepare(for: segue, sender: sender)
        }
    }
}

extension SettingsViewController: UINavigationControllerDelegate {
    func navigationController(_ navigationController: UINavigationController, willShow viewController: UIViewController, animated: Bool) {
        navigationController.setNavigationBarHidden(true, animated: false)
        viewController.title = nil
        viewController.navigationItem.title = nil
        #if !os(tvOS)
        viewController.navigationItem.largeTitleDisplayMode = .never
        #endif

        let isRoot = (viewController === navigationController.viewControllers.first)
        updateFloatingBackButton(in: navigationController, show: !isRoot)
    }

    private func updateFloatingBackButton(in nav: UINavigationController, show: Bool) {
        if !show && self.floatingBackButton == nil {
            return
        }

        if self.floatingBackButton == nil {
            let btn = UIButton(type: .system)
            btn.translatesAutoresizingMaskIntoConstraints = false

            let config = UIImage.SymbolConfiguration(pointSize: 15, weight: .bold)
            btn.setImage(UIImage(systemName: "chevron.left", withConfiguration: config), for: .normal)
            btn.tintColor = CSSTheme.blue
            btn.backgroundColor = CSSTheme.white.withAlphaComponent(0.95)

            btn.layer.cornerRadius = 17
            btn.layer.borderWidth = 1.1
            btn.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: traitCollection)
            btn.layer.shadowColor = UIColor.black.cgColor
            btn.layer.shadowOffset = CGSize(width: 0, height: 2)
            btn.layer.shadowRadius = 6
            btn.layer.shadowOpacity = 0.18

            btn.addTarget(self, action: #selector(handleFloatingBackTap), for: .touchUpInside)
            nav.view.addSubview(btn)

            NSLayoutConstraint.activate([
                btn.leadingAnchor.constraint(equalTo: nav.view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
                btn.topAnchor.constraint(equalTo: nav.view.safeAreaLayoutGuide.topAnchor, constant: 6),
                btn.widthAnchor.constraint(equalToConstant: 34),
                btn.heightAnchor.constraint(equalToConstant: 34)
            ])

            self.floatingBackButton = btn
        }

        guard let btn = self.floatingBackButton else { return }
        btn.backgroundColor = CSSTheme.white.withAlphaComponent(0.95)
        btn.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: traitCollection)
        nav.view.bringSubviewToFront(btn)

        UIView.animate(withDuration: 0.2) {
            btn.alpha = show ? 1.0 : 0.0
            btn.isHidden = !show
        }
    }

    @objc private func handleFloatingBackTap() {
        self.navigationController?.popViewController(animated: true)
    }
}

private extension SettingsViewController {

    private func applyAppearanceModeSelection(_ mode: SettingsAppearanceMode) {
        SettingsAppearanceMode.current = mode
        let style = mode.interfaceStyle
        self.overrideUserInterfaceStyle = style
        self.tableView.overrideUserInterfaceStyle = style
        self.navigationController?.overrideUserInterfaceStyle = style
        self.tabBarController?.overrideUserInterfaceStyle = style

        Self.inlineBadgeImageCache.removeAll()
        #if !os(tvOS)
        self.setNeedsStatusBarAppearanceUpdate()
        #endif
        self.refreshDynamicCGColorsAndReload()
    }

    private func refreshDynamicCGColorsAndReload() {
        guard self.isViewLoaded, self.prototypeHeaderFooterView != nil else { return }
        (self.tableView.backgroundView as? CSSGradientBackgroundView)?.refreshGradientColors()

        self.heroGradientLayer?.colors = [
            CSSTheme.cg(CSSTheme.heroStartColor, for: traitCollection),
            CSSTheme.cg(CSSTheme.heroEndColor, for: traitCollection)
        ]

        if let thanksCard = self.footerThanksCard {
            let isDark = (traitCollection.userInterfaceStyle == .dark)
            thanksCard.backgroundColor = CSSTheme.white
            thanksCard.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: traitCollection)
            thanksCard.layer.shadowColor = CSSTheme.cg(CSSTheme.cardShadowColor, for: traitCollection)
            thanksCard.layer.shadowOpacity = isDark ? 0.30 : 0.08
            for case let btn as UIButton in (thanksCard.subviews.compactMap { $0 as? UIStackView }.first?.arrangedSubviews ?? []) {
                if let c = btn.tintColor {
                    btn.backgroundColor = c.withAlphaComponent(0.12)
                    btn.layer.borderColor = CSSTheme.cg(c.withAlphaComponent(0.30), for: traitCollection)
                }
            }
        }

        if let footerLabel = self.tableView.tableFooterView?.viewWithTag(7771) as? UILabel {
            footerLabel.attributedText = getVersionAttributedString()
        }
        self.versionLabel?.attributedText = getVersionAttributedString()

        if let backBtn = self.floatingBackButton {
            backBtn.backgroundColor = CSSTheme.white.withAlphaComponent(0.95)
            backBtn.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: traitCollection)
        }

        self.tableView.reloadData()
        self.restoreVisibleCellsCardBackground()
    }

    private func applySmartWebCSSTheme() {
        let bgView = CSSGradientBackgroundView(frame: UIScreen.main.bounds)
        bgView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        self.tableView.backgroundView = bgView
        self.tableView.backgroundColor = .clear
        self.tableView.separatorStyle = .none

        setupCSSHeroBanner()

        setupVersionTableFooterView()

        #if !os(tvOS)
        if let tabAppearance = self.tabBarController?.tabBar.standardAppearance {
            tabAppearance.stackedLayoutAppearance.normal.badgeBackgroundColor = CSSTheme.blue
            self.navigationController?.tabBarItem.scrollEdgeAppearance = tabAppearance
        }
        #endif

        let switches = [
            self.backgroundRefreshSwitch, self.noIdleTimeoutSwitch, self.disableAppLimitSwitch,
            self.betaUpdatesSwitch, self.verboseOperationsLoggingSwitch, self.altSignVerboseLoggingSwitch,
            self.minimuxerVerboseLoggingSwitch, self.rotateLogsOnStartupSwitch,
            self.disableResponseCachingSwitch, self.recreateDatabaseSwitch
        ]

        for sw in switches {
            guard let sw = sw else { continue }
            sw.onTintColor = CSSTheme.blue
            sw.thumbTintColor = CSSTheme.alwaysWhite
            sw.layer.shadowColor = CSSTheme.cg(CSSTheme.blue, for: traitCollection)
            sw.layer.shadowOffset = CGSize(width: 0, height: 3)
            sw.layer.shadowRadius = 6
            sw.layer.shadowOpacity = 0.28
        }
    }

    private func loadSideStoreAppIcon() -> UIImage? {
        if let icons = Bundle.main.infoDictionary?["CFBundleIcons"] as? [String: Any],
           let primary = icons["CFBundlePrimaryIcon"] as? [String: Any],
           let files = primary["CFBundleIconFiles"] as? [String],
           let lastIcon = files.last,
           let image = UIImage(named: lastIcon) {
            return image
        }
        if let image = UIImage(named: "AppIcon60x60") ?? UIImage(named: "AppIcon") {
            return image
        }
        return nil
    }

    private func setupCSSHeroBanner() {
        let headerContainer = UIView(frame: CGRect(x: 0, y: 0, width: self.tableView.bounds.width, height: 112))
        headerContainer.backgroundColor = .clear

        let heroCard = UIView()
        heroCard.translatesAutoresizingMaskIntoConstraints = false
        heroCard.layer.cornerRadius = CSSTheme.cornerRadius
        heroCard.layer.masksToBounds = false
        heroCard.layer.shadowColor = CSSTheme.cg(CSSTheme.blue, for: traitCollection)
        heroCard.layer.shadowOffset = CGSize(width: 0, height: 7)
        heroCard.layer.shadowRadius = 16
        heroCard.layer.shadowOpacity = 0.28

        let gradient = CAGradientLayer()
        gradient.colors = [
            CSSTheme.cg(CSSTheme.heroStartColor, for: traitCollection),
            CSSTheme.cg(CSSTheme.heroEndColor, for: traitCollection)
        ]
        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
        gradient.cornerRadius = CSSTheme.cornerRadius
        gradient.borderWidth = 1.2
        gradient.borderColor = UIColor.white.withAlphaComponent(0.30).cgColor
        heroCard.layer.insertSublayer(gradient, at: 0)
        self.heroGradientLayer = gradient

        let iconBadge = UIView()
        iconBadge.translatesAutoresizingMaskIntoConstraints = false
        iconBadge.backgroundColor = UIColor.white.withAlphaComponent(0.20)
        iconBadge.layer.cornerRadius = 11
        iconBadge.layer.borderWidth = 1.0
        iconBadge.layer.borderColor = UIColor.white.withAlphaComponent(0.45).cgColor

        let iconImageView = UIImageView()
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        iconImageView.contentMode = .scaleAspectFit
        if let appIcon = loadSideStoreAppIcon() {
            iconImageView.image = appIcon
            iconImageView.layer.cornerRadius = 8
            iconImageView.clipsToBounds = true
        } else {
            let symConfig = UIImage.SymbolConfiguration(pointSize: 18, weight: .bold)
            iconImageView.image = UIImage(systemName: "cube.box.fill", withConfiguration: symConfig)
            iconImageView.tintColor = .white
        }
        iconBadge.addSubview(iconImageView)

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "设置"
        titleLabel.font = UIFont.systemFont(ofSize: 25, weight: .heavy)
        titleLabel.textColor = CSSTheme.alwaysWhite
        titleLabel.layer.shadowColor = UIColor.black.cgColor
        titleLabel.layer.shadowOffset = CGSize(width: 0, height: 2)
        titleLabel.layer.shadowRadius = 4
        titleLabel.layer.shadowOpacity = 0.28

        let verifiedIcon = UIImageView()
        verifiedIcon.translatesAutoresizingMaskIntoConstraints = false
        let verifiedConfig = UIImage.SymbolConfiguration(pointSize: 16, weight: .bold)
        verifiedIcon.image = UIImage(systemName: "checkmark.seal.fill", withConfiguration: verifiedConfig)
        verifiedIcon.tintColor = UIColor(red: 140/255, green: 255/255, blue: 195/255, alpha: 1.0)

        let titleStack = UIStackView(arrangedSubviews: [iconBadge, titleLabel, verifiedIcon])
        titleStack.translatesAutoresizingMaskIntoConstraints = false
        titleStack.axis = .horizontal
        titleStack.alignment = .center
        titleStack.spacing = 9

        let subLabel = UILabel()
        subLabel.translatesAutoresizingMaskIntoConstraints = false
        subLabel.text = "✨ 自定义并管理你的应用安装体验"
        subLabel.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
        subLabel.textColor = CSSTheme.alwaysWhite.withAlphaComponent(0.95)
        subLabel.textAlignment = .center
        subLabel.numberOfLines = 2

        heroCard.addSubview(titleStack)
        heroCard.addSubview(subLabel)
        headerContainer.addSubview(heroCard)

        NSLayoutConstraint.activate([
            heroCard.leadingAnchor.constraint(equalTo: headerContainer.leadingAnchor, constant: 16),
            heroCard.trailingAnchor.constraint(equalTo: headerContainer.trailingAnchor, constant: -16),
            heroCard.topAnchor.constraint(equalTo: headerContainer.topAnchor, constant: 4),
            heroCard.bottomAnchor.constraint(equalTo: headerContainer.bottomAnchor, constant: -8),

            iconBadge.widthAnchor.constraint(equalToConstant: 34),
            iconBadge.heightAnchor.constraint(equalToConstant: 34),

            iconImageView.centerXAnchor.constraint(equalTo: iconBadge.centerXAnchor),
            iconImageView.centerYAnchor.constraint(equalTo: iconBadge.centerYAnchor),
            iconImageView.widthAnchor.constraint(equalToConstant: 26),
            iconImageView.heightAnchor.constraint(equalToConstant: 26),

            titleStack.centerXAnchor.constraint(equalTo: heroCard.centerXAnchor),
            titleStack.topAnchor.constraint(equalTo: heroCard.topAnchor, constant: 14),

            subLabel.topAnchor.constraint(equalTo: titleStack.bottomAnchor, constant: 6),
            subLabel.leadingAnchor.constraint(equalTo: heroCard.leadingAnchor, constant: 14),
            subLabel.trailingAnchor.constraint(equalTo: heroCard.trailingAnchor, constant: -14)
        ])

        heroCard.alpha = 0
        heroCard.transform = CGAffineTransform(translationX: 0, y: -10)
        UIView.animate(withDuration: 0.5, delay: 0.05, usingSpringWithDamping: 0.85, initialSpringVelocity: 0.5, options: .curveEaseOut) {
            heroCard.alpha = 1
            heroCard.transform = .identity
        }

        self.tableView.tableHeaderView = headerContainer
    }

    private func createCompactCreditChip(title: String, iconName: String, color: UIColor, action: Selector) -> UIButton {
        let btn = UIButton(type: .system)
        btn.translatesAutoresizingMaskIntoConstraints = false

        let config = UIImage.SymbolConfiguration(pointSize: 10.5, weight: .bold)
        let icon = UIImage(systemName: iconName, withConfiguration: config)
        btn.setImage(icon, for: .normal)
        btn.setTitle("  \(title)  ", for: .normal)
        btn.tintColor = color
        btn.setTitleColor(color, for: .normal)
        btn.titleLabel?.font = UIFont.systemFont(ofSize: 11.5, weight: .bold)
        btn.backgroundColor = color.withAlphaComponent(0.12)
        btn.layer.cornerRadius = 12
        btn.layer.borderWidth = 1.0
        btn.layer.borderColor = CSSTheme.cg(color.withAlphaComponent(0.30), for: traitCollection)
        btn.addTarget(self, action: action, for: .touchUpInside)
        NSLayoutConstraint.activate([
            btn.heightAnchor.constraint(equalToConstant: 25)
        ])
        return btn
    }

    private func setupVersionTableFooterView() {
        let footerContainer = UIView(frame: CGRect(x: 0, y: 0, width: self.tableView.bounds.width, height: 196))
        footerContainer.backgroundColor = .clear

        let thanksCard = UIView()
        thanksCard.translatesAutoresizingMaskIntoConstraints = false
        thanksCard.backgroundColor = CSSTheme.white
        thanksCard.layer.cornerRadius = CSSTheme.cornerRadius
        thanksCard.layer.borderWidth = 1.1
        thanksCard.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: traitCollection)
        thanksCard.layer.shadowColor = CSSTheme.cg(CSSTheme.cardShadowColor, for: traitCollection)
        thanksCard.layer.shadowOffset = CGSize(width: 0, height: 4)
        thanksCard.layer.shadowRadius = 10
        thanksCard.layer.shadowOpacity = (traitCollection.userInterfaceStyle == .dark) ? 0.30 : 0.08
        self.footerThanksCard = thanksCard

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "❤️ 致谢"
        titleLabel.font = UIFont.systemFont(ofSize: 12.5, weight: .heavy)
        titleLabel.textColor = CSSTheme.blue
        titleLabel.textAlignment = .center

        let bodyLabel = UILabel()
        bodyLabel.translatesAutoresizingMaskIntoConstraints = false
        bodyLabel.numberOfLines = 0
        bodyLabel.textAlignment = .center

        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.lineSpacing = 3.5

        let bodyText = """
        Tri ân đội ngũ phát triển & cộng đồng mã nguồn mở:
        SideStore Team (@sidestoreio) • Giao diện: @lit_ritt
        Nền tảng AltStore: Riley Testut & Cộng đồng
        """
        bodyLabel.attributedText = NSAttributedString(
            string: bodyText,
            attributes: [
                .font: UIFont.systemFont(ofSize: 11.5, weight: .semibold),
                .foregroundColor: CSSTheme.pureBlack,
                .paragraphStyle: paragraph
            ]
        )

        let btnSideStore = createCompactCreditChip(title: "@sidestoreio", iconName: "sparkles", color: CSSTheme.blue, action: #selector(openSideStoreTwitterChip))
        let btnLitRitt = createCompactCreditChip(title: "@lit_ritt", iconName: "paintbrush.fill", color: CSSTheme.purple, action: #selector(openLitRittTwitterChip))
        let btnGitHub = createCompactCreditChip(title: "GitHub", iconName: "chevron.left.forwardslash.chevron.right", color: CSSTheme.pureBlack, action: #selector(followAltStoreGitHub))

        let chipStack = UIStackView(arrangedSubviews: [btnSideStore, btnLitRitt, btnGitHub])
        chipStack.translatesAutoresizingMaskIntoConstraints = false
        chipStack.axis = .horizontal
        chipStack.spacing = 8
        chipStack.alignment = .center
        chipStack.distribution = .equalSpacing

        thanksCard.addSubview(titleLabel)
        thanksCard.addSubview(bodyLabel)
        thanksCard.addSubview(chipStack)

        let vLabel = UILabel()
        vLabel.tag = 7771
        vLabel.translatesAutoresizingMaskIntoConstraints = false
        vLabel.attributedText = getVersionAttributedString()
        vLabel.numberOfLines = 0
        vLabel.textAlignment = .center
        vLabel.isUserInteractionEnabled = true
        vLabel.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(copyVersionLabelTapped)))

        footerContainer.addSubview(thanksCard)
        footerContainer.addSubview(vLabel)

        NSLayoutConstraint.activate([
            thanksCard.topAnchor.constraint(equalTo: footerContainer.topAnchor, constant: 6),
            thanksCard.leadingAnchor.constraint(equalTo: footerContainer.leadingAnchor, constant: 16),
            thanksCard.trailingAnchor.constraint(equalTo: footerContainer.trailingAnchor, constant: -16),

            titleLabel.topAnchor.constraint(equalTo: thanksCard.topAnchor, constant: 11),
            titleLabel.leadingAnchor.constraint(equalTo: thanksCard.leadingAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(equalTo: thanksCard.trailingAnchor, constant: -12),

            bodyLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),
            bodyLabel.leadingAnchor.constraint(equalTo: thanksCard.leadingAnchor, constant: 12),
            bodyLabel.trailingAnchor.constraint(equalTo: thanksCard.trailingAnchor, constant: -12),

            chipStack.topAnchor.constraint(equalTo: bodyLabel.bottomAnchor, constant: 9),
            chipStack.centerXAnchor.constraint(equalTo: thanksCard.centerXAnchor),
            chipStack.bottomAnchor.constraint(equalTo: thanksCard.bottomAnchor, constant: -11),

            vLabel.topAnchor.constraint(equalTo: thanksCard.bottomAnchor, constant: 12),
            vLabel.leadingAnchor.constraint(equalTo: footerContainer.leadingAnchor, constant: 16),
            vLabel.trailingAnchor.constraint(equalTo: footerContainer.trailingAnchor, constant: -16)
        ])

        self.tableView.tableFooterView = footerContainer
    }

    @objc private func openSideStoreTwitterChip() {
        self.openTwitter(username: "sidestoreio")
    }

    @objc private func openLitRittTwitterChip() {
        self.openTwitter(username: "lit_ritt")
    }

    private func iconSpecForRow(section: Section, row: Int) -> (symbol: String, color: UIColor, showChevron: Bool)? {
        switch section {
        case .signIn:
            return ("applelogo", CSSTheme.blue, true)
        case .account:
            switch row {
            case 0: return ("person.fill", CSSTheme.blue, false)
            case 1: return ("envelope.fill", CSSTheme.purple, false)
            case 2: return ("checkmark.seal.fill", CSSTheme.green, false)
            default: return nil
            }
        case .advancedSettings:
            let items = UnifiedSettingsItem.activeItems
            guard items.indices.contains(row) else { return nil }
            return items[row].iconSpec
        default:
            return nil
        }
    }

    private func renderInlineBadgeImage(symbol: String, color: UIColor) -> UIImage {
        let resolvedColor = color.resolvedColor(with: traitCollection)
        let styleTag = (traitCollection.userInterfaceStyle == .dark) ? "dark" : "light"
        let key = "\(symbol)_\(styleTag)_\(resolvedColor.description)"
        if let cached = Self.inlineBadgeImageCache[key] {
            return cached
        }
        let size = CGSize(width: 28, height: 28)
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let image = renderer.image { _ in
            let rect = CGRect(origin: .zero, size: size)
            let bgPath = UIBezierPath(roundedRect: rect, cornerRadius: 7.5)
            resolvedColor.withAlphaComponent(0.16).setFill()
            bgPath.fill()

            let borderPath = UIBezierPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), cornerRadius: 7.5)
            resolvedColor.withAlphaComponent(0.32).setStroke()
            borderPath.lineWidth = 1.0
            borderPath.stroke()

            let config = UIImage.SymbolConfiguration(pointSize: 13.5, weight: .bold)
            if let symImg = UIImage(systemName: symbol, withConfiguration: config)?.withTintColor(resolvedColor, renderingMode: .alwaysOriginal) {
                let symOrigin = CGPoint(
                    x: (size.width - symImg.size.width) / 2.0,
                    y: (size.height - symImg.size.height) / 2.0
                )
                symImg.draw(at: symOrigin)
            }
        }
        Self.inlineBadgeImageCache[key] = image
        return image
    }

    private func attachChevronInsideCard(cell: UITableViewCell, targetCardView: UIView, section: Section, row: Int) {
        let badgeTag = 8889
        let chevronTag = 8890
        cell.contentView.viewWithTag(badgeTag)?.removeFromSuperview()
        cell.contentView.viewWithTag(chevronTag)?.removeFromSuperview()
        targetCardView.viewWithTag(chevronTag)?.removeFromSuperview()

        cell.accessoryType = .none
        cell.accessoryView = nil

        guard let spec = iconSpecForRow(section: section, row: row), spec.showChevron else { return }

        let chevronView = UIImageView()
        chevronView.tag = chevronTag
        chevronView.translatesAutoresizingMaskIntoConstraints = false
        let chevConfig = UIImage.SymbolConfiguration(pointSize: 13, weight: .bold)
        chevronView.image = UIImage(systemName: "chevron.right", withConfiguration: chevConfig)
        chevronView.tintColor = spec.color.withAlphaComponent(0.82)
        cell.contentView.addSubview(chevronView)

        NSLayoutConstraint.activate([
            chevronView.trailingAnchor.constraint(equalTo: targetCardView.trailingAnchor, constant: -18),
            chevronView.centerYAnchor.constraint(equalTo: cell.contentView.centerYAnchor)
        ])
    }

    private func resolveTargetCardView(for cell: UITableViewCell) -> UIView {
        if let cardView = cell.subviews.first(where: {
            $0 !== cell.contentView &&
            $0 !== cell.selectedBackgroundView &&
            $0 !== cell.backgroundView &&
            !($0 is UIControl)
        }) {
            return cardView
        }
        return cell.contentView
    }

    private func clearIntermediateBackgrounds(in view: UIView, keeping targetCardView: UIView) {
        for sub in view.subviews {
            if sub === targetCardView || sub is UIButton || sub is UISwitch || sub.tag == 8888 || sub.tag == 8889 || sub.tag == 8890 {
                continue
            }
            sub.backgroundColor = .clear
            clearIntermediateBackgrounds(in: sub, keeping: targetCardView)
        }
    }

    private func enforceUniformCardBackgroundOnAccountRows() {
        guard self.isViewLoaded else { return }
        let modeStyle = SettingsAppearanceMode.current.interfaceStyle
        for row in 0..<3 {
            let indexPath = IndexPath(row: row, section: Section.account.rawValue)
            guard let cell = self.tableView.cellForRow(at: indexPath) else { continue }
            cell.overrideUserInterfaceStyle = modeStyle
            cell.backgroundColor = .clear
            cell.contentView.backgroundColor = .clear
            cell.backgroundView = nil
            if #available(iOS 14.0, tvOS 14.0, *) {
                var bgConfig = UIBackgroundConfiguration.clear()
                bgConfig.backgroundColor = .clear
                cell.backgroundConfiguration = bgConfig
            }
            let targetCardView = resolveTargetCardView(for: cell)
            targetCardView.overrideUserInterfaceStyle = modeStyle
            targetCardView.backgroundColor = CSSTheme.white
            targetCardView.layer.backgroundColor = CSSTheme.cg(CSSTheme.white, for: traitCollection)
            clearIntermediateBackgrounds(in: cell.contentView, keeping: targetCardView)
        }
    }

    private func styleInnerCardOfCell(_ cell: UITableViewCell, at indexPath: IndexPath, totalRows: Int) {
        if let appearanceCell = cell as? AppearanceSelectorTableViewCell {
            appearanceCell.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle
            appearanceCell.refreshAppearance(selected: SettingsAppearanceMode.current)
            return
        }

        let modeStyle = SettingsAppearanceMode.current.interfaceStyle
        cell.overrideUserInterfaceStyle = modeStyle
        cell.selectionStyle = .none
        cell.backgroundView = nil
        cell.selectedBackgroundView = UIView()
        cell.selectedBackgroundView?.backgroundColor = .clear
        if #available(iOS 14.0, tvOS 14.0, *) {
            var bgConfig = UIBackgroundConfiguration.clear()
            bgConfig.backgroundColor = .clear
            cell.backgroundConfiguration = bgConfig
        }

        cell.backgroundColor = .clear
        cell.contentView.backgroundColor = .clear

        let targetCardView = resolveTargetCardView(for: cell)
        targetCardView.overrideUserInterfaceStyle = modeStyle
        targetCardView.backgroundColor = CSSTheme.white
        targetCardView.layer.backgroundColor = CSSTheme.cg(CSSTheme.white, for: traitCollection)

        clearIntermediateBackgrounds(in: cell.contentView, keeping: targetCardView)

        let section = Section.allCases[indexPath.section]

        let effectiveTotalRows = (section == .account) ? 3 : totalRows

        var corners: CACornerMask = []
        if effectiveTotalRows == 1 {
            corners = [.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        } else if indexPath.row == 0 {
            corners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        } else if indexPath.row == effectiveTotalRows - 1 {
            corners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        }

        targetCardView.layer.cornerRadius = corners.isEmpty ? 0 : CSSTheme.cornerRadius
        targetCardView.layer.maskedCorners = corners
        targetCardView.layer.masksToBounds = true

        cell.layer.masksToBounds = (section == .account && indexPath.row < 3)
        if effectiveTotalRows > 1 {
            cell.layer.shadowOpacity = 0.0
        } else {
            let isDark = (traitCollection.userInterfaceStyle == .dark)
            cell.layer.shadowColor = CSSTheme.cg(CSSTheme.cardShadowColor, for: traitCollection)
            cell.layer.shadowOffset = CGSize(width: 0, height: 5)
            cell.layer.shadowRadius = 10
            cell.layer.shadowOpacity = isDark ? 0.28 : 0.07
        }

        self.attachChevronInsideCard(cell: cell, targetCardView: targetCardView, section: section, row: indexPath.row)

        let sepTag = 8888
        cell.contentView.viewWithTag(sepTag)?.removeFromSuperview()
        if indexPath.row < effectiveTotalRows - 1 {
            let sep = UIView()
            sep.tag = sepTag
            sep.backgroundColor = CSSTheme.border
            sep.translatesAutoresizingMaskIntoConstraints = false
            cell.contentView.addSubview(sep)
            NSLayoutConstraint.activate([
                sep.leadingAnchor.constraint(equalTo: targetCardView.leadingAnchor, constant: 52),
                sep.trailingAnchor.constraint(equalTo: targetCardView.trailingAnchor, constant: -16),
                sep.bottomAnchor.constraint(equalTo: cell.contentView.bottomAnchor),
                sep.heightAnchor.constraint(equalToConstant: 1.0)
            ])
        }

        translateAndStyleLabelsInside(view: cell.contentView, section: section, row: indexPath.row)
    }

    private func restoreVisibleCellsCardBackground() {
        for cell in self.tableView.visibleCells {
            guard let indexPath = self.tableView.indexPath(for: cell) else { continue }
            let section = Section.allCases[indexPath.section]
            if section == .account && indexPath.row == 3 { continue }
            let totalRows = self.tableView(self.tableView, numberOfRowsInSection: indexPath.section)
            cell.setHighlighted(false, animated: false)
            cell.setSelected(false, animated: false)
            self.styleInnerCardOfCell(cell, at: indexPath, totalRows: totalRows)
        }
        self.enforceUniformCardBackgroundOnAccountRows()
    }

    private func translateStaticText(_ text: String) -> String {
        let cleaned = text
            .replacingOccurrences(of: "\u{FFFC}", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let dictionary: [String: String] = [
            "Sign in with Apple ID": "使用 Apple ID 登录",
            "Sign In with Apple ID": "使用 Apple ID 登录",
            "Sign In": "登录",
            "Name": "姓名",
            "Email": "Email",
            "Type": "账户类型",
            "Account Type": "账户类型",
            "Free Developer Account": "免费开发者",
            "免费开发者账户": "免费开发者",
            "Regular Account": "免费账户",
            "Developer Account": "开发者",
            "Paid Developer Account": "付费开发者",
            "付费开发者账户": "付费开发者",
            "Individual": "个人",
            "Organization": "组织",
            "Unknown": "未知",

            "Error Log": "系统错误日志",
            "View Error Log": "查看系统错误日志",
            "Clear Cache": "清除缓存（Cache）",

            "Anisette Servers": "Anisette 服务器",
            "Anisette Server": "Anisette 服务器",
            "Pairing File Management": "配对与已配对设备",
            "Manage Pairing File": "配对与已配对设备",
            "Reset Pairing File": "配对与已配对设备",
            "Pairing File": "配对与已配对设备",
            "配对与已配对设备": "配对与已配对设备",
            "View Refresh Attempts": "应用刷新历史",
            "Refresh Attempts": "应用刷新历史",
            "Refresh SideJITServer": "SideJITServer 服务器配置",
            "SideJITServer": "SideJITServer 服务器配置",
            "Certificate Management": "证书管理（Certificate）",
            "Certificates Management": "证书管理（Certificate）",
            "User Customizations": "界面与用户自定义"
        ]

        return dictionary[cleaned] ?? cleaned
    }

    private func translateAndStyleLabelsInside(view: UIView, section: Section, row: Int) {
        let activeItems = UnifiedSettingsItem.activeItems
        let isClearCacheRow = (section == .advancedSettings && activeItems.indices.contains(row) && activeItems[row] == .clearCache)
        let isPairingRow = (section == .advancedSettings && activeItems.indices.contains(row) && activeItems[row] == .pairingAndDevices)
        let rowIconSpec = iconSpecForRow(section: section, row: row)

        for subview in view.subviews {
            if let label = subview as? UILabel {
                if subview.superview is UIButton {
                    continue
                }
                label.backgroundColor = .clear

                if label == self.accountNameLabel || label == self.accountEmailLabel || label == self.accountTypeLabel {
                    if label == self.accountTypeLabel, let typeText = label.text {
                        label.text = translateStaticText(typeText)
                    }
                    label.textColor = (label == self.accountNameLabel) ? CSSTheme.blue : CSSTheme.purple
                    label.font = UIFont.systemFont(ofSize: 14.5, weight: .bold)
                    label.textAlignment = .right
                    label.adjustsFontSizeToFitWidth = true
                    label.minimumScaleFactor = 0.8
                } else {
                    let rawText = label.attributedText?.string ?? label.text ?? ""
                    let cleanText = isPairingRow ? "配对与已配对设备" : translateStaticText(rawText)
                    guard !cleanText.isEmpty else { continue }

                    let font: UIFont
                    let textColor: UIColor

                    if section == .signIn {
                        textColor = CSSTheme.blue
                        font = UIFont.systemFont(ofSize: 16, weight: .bold)
                    } else if isClearCacheRow {
                        textColor = CSSTheme.magenta
                        font = UIFont.systemFont(ofSize: 15.5, weight: .bold)
                    } else if label.textColor == .systemRed && !isPairingRow {
                        textColor = CSSTheme.magenta
                        font = UIFont.systemFont(ofSize: 15.5, weight: .semibold)
                    } else {
                        textColor = CSSTheme.pureBlack
                        font = UIFont.systemFont(ofSize: 15.5, weight: .bold)
                    }

                    label.textAlignment = .left

                    if let spec = rowIconSpec {
                        let badgeImg = renderInlineBadgeImage(symbol: spec.symbol, color: spec.color)
                        let attachment = NSTextAttachment()
                        attachment.image = badgeImg
                        let yOffset = (font.capHeight - 28.0) / 2.0
                        attachment.bounds = CGRect(x: 0, y: yOffset, width: 28, height: 28)

                        let fullAttr = NSMutableAttributedString(attachment: attachment)
                        fullAttr.append(NSAttributedString(
                            string: "   " + cleanText,
                            attributes: [
                                .font: font,
                                .foregroundColor: textColor
                            ]
                        ))
                        label.attributedText = fullAttr
                    } else {
                        label.text = cleanText
                        label.font = font
                        label.textColor = textColor
                    }
                }
            }
            translateAndStyleLabelsInside(view: subview, section: section, row: row)
        }
    }

    @objc private func toggleAccountDetailsVisibility(_ sender: UIButton) {
        self.isAccountDetailsExpanded.toggle()

        UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.85, initialSpringVelocity: 0.5, options: .curveEaseInOut) {
            self.tableView.beginUpdates()
            self.tableView.endUpdates()

            if let headerView = self.tableView.headerView(forSection: Section.account.rawValue) as? SettingsHeaderFooterView {
                self.prepare(headerView, for: .account, isHeader: true)
            }

            for row in 0..<3 {
                let idx = IndexPath(row: row, section: Section.account.rawValue)
                if let cell = self.tableView.cellForRow(at: idx) {
                    cell.alpha = self.isAccountDetailsExpanded ? 1.0 : 0.0
                    cell.isHidden = !self.isAccountDetailsExpanded
                    self.styleInnerCardOfCell(cell, at: idx, totalRows: 3)
                }
            }
            self.enforceUniformCardBackgroundOnAccountRows()
        } completion: { [weak self] _ in
            self?.restoreVisibleCellsCardBackground()
        }
    }
}

private extension SettingsViewController
{
    private func getVersionAttributedString() -> NSAttributedString {
        var appVersion = Bundle.Info.activeBundleVersion
        appVersion = appVersion.replacingOccurrences(of: "Version ", with: "版本 ")
        let iosVersion = "iOS \(UIDevice.current.systemVersion)（构建号 \(ProcessInfo.processInfo.operatingSystemBuild)）"

        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center
        paragraphStyle.lineSpacing = 4

        let fullString = NSMutableAttributedString()

        let appVersionAttr = NSAttributedString(
            string: "📦 " + appVersion,
            attributes: [
                .font: UIFont.systemFont(ofSize: 13.5, weight: .bold),
                .foregroundColor: CSSTheme.blue,
                .paragraphStyle: paragraphStyle
            ]
        )

        let iosVersionAttr = NSAttributedString(
            string: "\n" + iosVersion,
            attributes: [
                .font: UIFont.systemFont(ofSize: 11.5, weight: .semibold),
                .foregroundColor: CSSTheme.purple,
                .paragraphStyle: paragraphStyle
            ]
        )

        fullString.append(appVersionAttr)
        fullString.append(iosVersionAttr)
        return fullString
    }

    @objc private func copyVersionLabelTapped() {
        let appVersion = Bundle.Info.activeBundleVersion
        let iosVersion = "iOS \(UIDevice.current.systemVersion) (\(ProcessInfo.processInfo.operatingSystemBuild))"
        let fullText = "\(appVersion)\n\(iosVersion)"
        #if !os(tvOS)
        UIPasteboard.general.string = fullText.hasPrefix("Version ") ? String(fullText.dropFirst("Version ".count)) : fullText
        #endif

        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center
        let attributed = NSMutableAttributedString(
            string: "版本号已复制！",
            attributes: [
                .font: UIFont.systemFont(ofSize: 14, weight: .bold),
                .foregroundColor: CSSTheme.blue,
                .paragraphStyle: paragraphStyle
            ]
        )
        attributed.append(NSAttributedString(string: "✓", attributes: [
            .font: UIFont.systemFont(ofSize: 14, weight: .bold),
            .foregroundColor: CSSTheme.green
        ]))

        self.versionLabel?.attributedText = attributed
        if let footerLabel = self.tableView.tableFooterView?.viewWithTag(7771) as? UILabel {
            footerLabel.attributedText = attributed
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self = self else { return }
            let normalAttr = self.getVersionAttributedString()
            self.versionLabel?.attributedText = normalAttr
            if let footerLabel = self.tableView.tableFooterView?.viewWithTag(7771) as? UILabel {
                footerLabel.attributedText = normalAttr
            }
        }
    }

    private func update()
    {
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            let currentActiveTeam = try? await AuthManager.shared.getAuthenticatedTeam()
            let appleID = AuthManager.shared.currentAppleID
            verboseLog("[SettingsVC] update() called. activeTeam: \(currentActiveTeam?.identifier ?? "nil"), account: \(appleID ?? "nil")")

            if let team = currentActiveTeam, AuthManager.shared.isAuthenticated
            {
                self.accountNameLabel.text = team.name
                self.accountEmailLabel.text = appleID
                self.accountTypeLabel.text = self.translateStaticText(team.type.localizedDescription)

                self.activeTeam = team
                self.startAccountVerification(for: team)
            }
            else
            {
                self.activeTeam = nil
                self.accountVerificationTask?.cancel()
                self.accountVerificationTask = nil
                self.accountStatus = .completed
                self.updateAccountCardRowStyles()
            }
            self.tableView.reloadData()
            self.restoreVisibleCellsCardBackground()
        }

        self.forceDisableRemovedSettings()

        self.disableResponseCachingSwitch?.isOn = UserDefaults.standard.responseCachingDisabled
        self.verboseOperationsLoggingSwitch?.isOn = UserDefaults.standard.isVerboseOperationsLoggingEnabled
        self.altSignVerboseLoggingSwitch?.isOn = UserDefaults.standard.isAltSignVerboseLoggingEnabled
        self.minimuxerVerboseLoggingSwitch?.isOn = UserDefaults.standard.isMinimuxerVerboseLoggingEnabled
        self.rotateLogsOnStartupSwitch?.isOn = UserDefaults.standard.isRotateLogsOnStartupEnabled
        self.recreateDatabaseSwitch?.isOn = UserDefaults.standard.recreateDatabaseOnNextStart

        if self.isViewLoaded
        {
            self.tableView.reloadData()
            self.restoreVisibleCellsCardBackground()
        }
    }

    private func startAccountVerification(for team: ALTTeam)
    {
        self.accountVerificationTask?.cancel()
        self.accountVerificationTask = Task { @MainActor [weak self] in
            guard let self = self else { return }
            if !UserDefaults.standard.isDeviceRegistered {
                self.accountStatus = .checking
                self.tableView.reloadData()
                self.updateAccountCardRowStyles()
            }
            let status = await AccountVerificationRow.verifyStatus(for: team)
            if !Task.isCancelled {
                self.accountStatus = status
                self.tableView.reloadData()
                self.updateAccountCardRowStyles()
            }
        }
    }

    private func updateAccountCardRowStyles()
    {
        guard self.isViewLoaded else { return }
        for row in 0..<3 {
            let indexPath = IndexPath(row: row, section: Section.account.rawValue)
            if let cell = self.tableView.cellForRow(at: indexPath) as? InsetGroupTableViewCell {
                if row == 0 {
                    cell.style = .top
                } else if row == 1 {
                    cell.style = .middle
                } else if row == 2 {
                    cell.style = .bottom
                }
                self.styleInnerCardOfCell(cell, at: indexPath, totalRows: 3)
            }
        }
        self.enforceUniformCardBackgroundOnAccountRows()
    }

    private func resolvePendingAccountActions()
    {
        guard let team = self.activeTeam else { return }
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            await AccountVerificationRow.resolvePendingActions(for: self.accountStatus, team: team, presentingViewController: self)
            self.startAccountVerification(for: team)
        }
    }

    private func setSectionHeaderTitle(_ label: UILabel, iconName: String, title: String) {
        let attachment = NSTextAttachment()
        let config = UIImage.SymbolConfiguration(pointSize: 13.5, weight: .heavy)
        let resolvedBlue = CSSTheme.blue.resolvedColor(with: traitCollection)
        attachment.image = UIImage(systemName: iconName, withConfiguration: config)?.withTintColor(resolvedBlue, renderingMode: .alwaysOriginal)

        let attr = NSMutableAttributedString(attachment: attachment)
        attr.append(NSAttributedString(
            string: "  " + title,
            attributes: [
                .font: UIFont.systemFont(ofSize: 14.5, weight: .heavy),
                .foregroundColor: CSSTheme.blue
            ]
        ))
        label.attributedText = attr
    }

    private func prepare(_ settingsHeaderFooterView: SettingsHeaderFooterView, for section: Section, isHeader: Bool)
    {
        settingsHeaderFooterView.primaryLabel.isHidden = !isHeader
        settingsHeaderFooterView.secondaryLabel.isHidden = isHeader
        settingsHeaderFooterView.button.isHidden = true

        settingsHeaderFooterView.primaryLabel.textColor = CSSTheme.blue
        settingsHeaderFooterView.primaryLabel.font = UIFont.systemFont(ofSize: 14.5, weight: .heavy)
        settingsHeaderFooterView.secondaryLabel.textColor = CSSTheme.mutedText
        settingsHeaderFooterView.secondaryLabel.font = UIFont.systemFont(ofSize: 13, weight: .medium)

        let toggleAccountTag = 9992
        let modeBadgeTag = 9993
        settingsHeaderFooterView.contentView.viewWithTag(toggleAccountTag)?.removeFromSuperview()
        settingsHeaderFooterView.contentView.viewWithTag(modeBadgeTag)?.removeFromSuperview()

        let underlineTag = 9991
        settingsHeaderFooterView.contentView.viewWithTag(underlineTag)?.removeFromSuperview()
        if isHeader {
            let underline = UIView()
            underline.tag = underlineTag
            underline.backgroundColor = CSSTheme.blue
            underline.layer.cornerRadius = 1.75
            underline.translatesAutoresizingMaskIntoConstraints = false
            settingsHeaderFooterView.contentView.addSubview(underline)
            NSLayoutConstraint.activate([
                underline.leadingAnchor.constraint(equalTo: settingsHeaderFooterView.primaryLabel.leadingAnchor),
                underline.topAnchor.constraint(equalTo: settingsHeaderFooterView.primaryLabel.bottomAnchor, constant: 2),
                underline.widthAnchor.constraint(equalToConstant: 38),
                underline.heightAnchor.constraint(equalToConstant: 3.5)
            ])
        }

        settingsHeaderFooterView.layoutMargins.bottom = isHeader ? 6 : 8

        switch section
        {
        case .signIn:
            if isHeader {
                setSectionHeaderTitle(settingsHeaderFooterView.primaryLabel, iconName: "person.crop.circle.fill", title: "APPLE ID 账户")
            } else {
                settingsHeaderFooterView.secondaryLabel.text = "使用 Apple ID 登录，以便从 SideStore 下载和刷新应用。"
            }

        case .account:
            setSectionHeaderTitle(settingsHeaderFooterView.primaryLabel, iconName: "person.text.rectangle.fill", title: "账户")

            let toggleBtn = UIButton(type: .system)
            toggleBtn.tag = toggleAccountTag
            toggleBtn.translatesAutoresizingMaskIntoConstraints = false
            let eyeSymbol = self.isAccountDetailsExpanded ? "eye.slash.fill" : "eye.fill"
            let eyeConfig = UIImage.SymbolConfiguration(pointSize: 10.5, weight: .bold)
            toggleBtn.setImage(UIImage(systemName: eyeSymbol, withConfiguration: eyeConfig), for: .normal)
            let toggleTitle = self.isAccountDetailsExpanded ? "  隐藏 ▲  " : "  显示 ▼  "
            toggleBtn.setTitle(toggleTitle, for: .normal)
            toggleBtn.tintColor = CSSTheme.alwaysWhite
            toggleBtn.setTitleColor(CSSTheme.alwaysWhite, for: .normal)
            toggleBtn.titleLabel?.font = UIFont.systemFont(ofSize: 11.5, weight: .bold)
            toggleBtn.backgroundColor = self.isAccountDetailsExpanded ? CSSTheme.purple : CSSTheme.blue
            toggleBtn.layer.cornerRadius = 12
            toggleBtn.layer.shadowColor = CSSTheme.cg(CSSTheme.blue, for: traitCollection)
            toggleBtn.layer.shadowOffset = CGSize(width: 0, height: 2)
            toggleBtn.layer.shadowRadius = 4
            toggleBtn.layer.shadowOpacity = 0.25
            toggleBtn.addTarget(self, action: #selector(toggleAccountDetailsVisibility(_:)), for: .touchUpInside)

            settingsHeaderFooterView.contentView.addSubview(toggleBtn)

            let signOutBtn = settingsHeaderFooterView.button!
            signOutBtn.removeTarget(nil, action: nil, for: .allEvents)
            signOutBtn.setTitle("  退出登录  ", for: .normal)
            signOutBtn.setTitleColor(CSSTheme.alwaysWhite, for: .normal)
            signOutBtn.titleLabel?.font = UIFont.systemFont(ofSize: 11, weight: .bold)
            signOutBtn.backgroundColor = CSSTheme.magenta
            signOutBtn.layer.cornerRadius = 12
            signOutBtn.layer.shadowColor = CSSTheme.cg(CSSTheme.magenta, for: traitCollection)
            signOutBtn.layer.shadowOffset = CGSize(width: 0, height: 2)
            signOutBtn.layer.shadowRadius = 5
            signOutBtn.layer.shadowOpacity = 0.3
            signOutBtn.addTarget(self, action: #selector(SettingsViewController.signOut(_:)), for: .primaryActionTriggered)
            signOutBtn.isHidden = false

            NSLayoutConstraint.activate([
                toggleBtn.leadingAnchor.constraint(equalTo: settingsHeaderFooterView.primaryLabel.trailingAnchor, constant: 10),
                toggleBtn.centerYAnchor.constraint(equalTo: settingsHeaderFooterView.primaryLabel.centerYAnchor),
                toggleBtn.heightAnchor.constraint(equalToConstant: 24)
            ])

        case .display:
            if isHeader {
                setSectionHeaderTitle(settingsHeaderFooterView.primaryLabel, iconName: "paintbrush.pointed.fill", title: "显示界面")

                let modePill = UILabel()
                modePill.tag = modeBadgeTag
                modePill.translatesAutoresizingMaskIntoConstraints = false
                modePill.text = "  \(SettingsAppearanceMode.current.badgeText)  "
                modePill.font = UIFont.systemFont(ofSize: 11, weight: .bold)
                modePill.textColor = CSSTheme.purple
                modePill.backgroundColor = CSSTheme.purple.withAlphaComponent(0.14)
                modePill.layer.cornerRadius = 10
                modePill.layer.borderWidth = 1.0
                modePill.layer.borderColor = CSSTheme.cg(CSSTheme.purple.withAlphaComponent(0.30), for: traitCollection)
                modePill.clipsToBounds = true
                settingsHeaderFooterView.contentView.addSubview(modePill)

                NSLayoutConstraint.activate([
                    modePill.trailingAnchor.constraint(equalTo: settingsHeaderFooterView.contentView.trailingAnchor, constant: -20),
                    modePill.centerYAnchor.constraint(equalTo: settingsHeaderFooterView.primaryLabel.centerYAnchor),
                    modePill.heightAnchor.constraint(equalToConstant: 21)
                ])
            } else {
                settingsHeaderFooterView.secondaryLabel.text = ""
            }

        case .advancedSettings:
            if isHeader {
                setSectionHeaderTitle(settingsHeaderFooterView.primaryLabel, iconName: "slider.horizontal.below.square.filled.and.square", title: "设置与系统中心")
            } else {
                settingsHeaderFooterView.secondaryLabel.text = ""
            }

        case .patreon, .appRefresh, .instructions, .techyThings, .credits, .betaTesting, .diagnostics:
            break
        }
    }

    private func preferredHeight(for settingsHeaderFooterView: SettingsHeaderFooterView, in section: Section, isHeader: Bool) -> CGFloat
    {
        let widthConstraint = settingsHeaderFooterView.contentView.widthAnchor.constraint(equalToConstant: tableView.bounds.width)
        NSLayoutConstraint.activate([widthConstraint])
        defer { NSLayoutConstraint.deactivate([widthConstraint]) }

        self.prepare(settingsHeaderFooterView, for: section, isHeader: isHeader)

        let size = settingsHeaderFooterView.contentView.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
        if (section == .account || section == .display) && isHeader {
            return max(34, size.height)
        }
        return size.height + (isHeader ? 4 : 0)
    }

    private func isSectionHidden(_ section: Section) -> Bool
    {
        switch section {
        case .signIn, .account, .display, .advancedSettings:
            return false
        case .patreon, .appRefresh, .instructions, .techyThings, .credits, .betaTesting, .diagnostics:
            return true
        }
    }
}

private extension SettingsViewController
{
    private func signIn()
    {
        debugLog("[SettingsVC] signIn() invoked by user action")
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            do {
                let result = try await AuthManager.shared.signIn(presentingViewController: self)
                debugLog("[SettingsVC] signIn() authentication succeeded for team: \(result.team.name) (\(result.team.identifier))")
            } catch is CancellationError {
                debugLog("[SettingsVC] signIn() authentication cancelled by user")
            } catch {
                debugLog("[SettingsVC] signIn() authentication failed with error: \(error)")
                let toastView = ToastView(error: error)
                toastView.show(in: self.view)
            }

            debugLog("[SettingsVC] signIn() calling update()...")
            self.update()
        }
    }

    @objc private func signOut(_ sender: UIBarButtonItem)
    {
        debugLog("[SettingsVC] signOut() invoked by user action")
        let contentVC = SignOutAlertViewController()

        let alertController = UIAlertController(
            title: "退出账户",
            message: "确定要退出登录吗？退出后将无法安装或刷新应用。",
            preferredStyle: .alert
        )

        alertController.setValue(contentVC, forKey: "contentViewController")

        let cancelAction = UIAlertAction(title: "取消", style: .cancel, handler: nil)

        let signOutAction = UIAlertAction(title: "退出登录", style: .destructive) { [weak self] _ in
            let keepCert = contentVC.isChecked
            let keepAnisette = contentVC.isKeepAnisetteChecked
            let keepAnisetteHeaders = contentVC.isKeepAnisetteHeadersChecked
            let keepSideSignHeaders = contentVC.isKeepSideSignHeadersChecked
            Task { @MainActor [weak self] in
                await AuthManager.shared.signOut(
                    keepCertificate: keepCert,
                    keepAnisetteData: keepAnisette,
                    keepAnisetteHeaders: keepAnisetteHeaders,
                    keepSideSignHeaders: keepSideSignHeaders
                )
                self?.update()
            }
        }

        alertController.addAction(cancelAction)
        alertController.addAction(signOutAction)

        self.present(alertController, animated: true, completion: nil)
    }

    @IBAction private func toggleDisableAppLimit(_ sender: UISwitch) {
        sender.setOn(false, animated: false)
        UserDefaults.standard.isAppLimitDisabled = false
    }

    @IBAction private func toggleIsBackgroundRefreshEnabled(_ sender: UISwitch) {
        sender.setOn(false, animated: false)
        UserDefaults.standard.isBackgroundRefreshEnabled = false
    }

    @IBAction private func toggleNoIdleTimeoutEnabled(_ sender: UISwitch) {
        sender.setOn(false, animated: false)
        UserDefaults.standard.isIdleTimeoutDisableEnabled = false
    }

    @IBAction private func toggleVerboseOperationsLogging(_ sender: UISwitch) {
        UserDefaults.standard.isVerboseOperationsLoggingEnabled = sender.isOn
    }

    @IBAction private func toggleAltSignVerboseLogging(_ sender: UISwitch) {
        UserDefaults.standard.isAltSignVerboseLoggingEnabled = sender.isOn
        AltSign.setLogging(sender.isOn)
    }

    @IBAction private func toggleMinimuxerVerboseLogging(_ sender: UISwitch) {
        UserDefaults.standard.isMinimuxerVerboseLoggingEnabled = sender.isOn
        minimuxerSetLogging(sender.isOn)
    }

    @IBAction private func toggleRotateLogsOnStartup(_ sender: UISwitch) {
        UserDefaults.standard.isRotateLogsOnStartupEnabled = sender.isOn
        let suffixFormat: SuffixFormat = sender.isOn ? .timestamp : .none
        let appDelegate = UIApplication.shared.delegate as! AppDelegate
        appDelegate.consoleLog.updateConfiguration(baseName: "console", suffixFormat: suffixFormat, policy: .immediate)
    }

    @IBAction private func toggleRecreateDatabaseSwitch(_ sender: UISwitch) {
        UserDefaults.standard.recreateDatabaseOnNextStart = sender.isOn
        guard sender.isOn else { return }

        DispatchQueue.global().async {
            for time in (1...3).reversed() {
                DispatchQueue.main.async {
                    guard UserDefaults.standard.recreateDatabaseOnNextStart else { return }
                    let toast = ToastView(text: "已安排在下次打开时清除数据库", detailText: "应用将在 \(time) 秒后关闭…")
                    toast.tintColor = CSSTheme.purple
                    toast.preferredDuration = 1
                    toast.show(in: self)
                }
                sleep(1)
            }

            DispatchQueue.main.async {
                guard UserDefaults.standard.recreateDatabaseOnNextStart else { return }
                exit(0)
            }
        }
    }

    @IBAction private func toggleEnableBetaUpdates(_ sender: UISwitch) {
        sender.setOn(false, animated: false)
        UserDefaults.standard.isBetaUpdatesEnabled = false
    }

    @IBAction private func toggleDisableResponseCaching(_ sender: UISwitch) {
        UserDefaults.standard.responseCachingDisabled = sender.isOn
    }

    private func clearCache()
    {
        let makeCacheTitle: (String) -> String = { sizeString in
            String(format: "缓存大小：%@", sizeString)
        }
        let alertController = UIAlertController(title: makeCacheTitle("计算中…"),
                                                message: "此操作将清除全部临时文件以及已卸载应用的备份。",
                                                preferredStyle: .actionSheet)
        alertController.addAction(UIAlertAction(title: "取消", style: .cancel) { [weak self] _ in
            self?.tableView.indexPathForSelectedRow.map { self?.tableView.deselectRow(at: $0, animated: true) }
            self?.restoreVisibleCellsCardBackground()
        })
        alertController.addAction(UIAlertAction(title: "清除缓存", style: .destructive) { [weak self] _ in
            AppManager.shared.clearAppCache { result in
                DispatchQueue.main.async {
                    self?.tableView.indexPathForSelectedRow.map { self?.tableView.deselectRow(at: $0, animated: true) }
                    self?.restoreVisibleCellsCardBackground()
                    switch result {
                    case .success: break
                    case .failure(let error):
                        let alertController = UIAlertController(title: "无法清除缓存", message: error.localizedDescription, preferredStyle: .alert)
                        alertController.addAction(.ok)
                        self?.present(alertController, animated: true)
                    }
                }
            }
        })

        if let popoverController = alertController.popoverPresentationController {
            popoverController.sourceView = self.view
            popoverController.sourceRect = CGRect(x: self.view.bounds.midX, y: self.view.bounds.midY, width: 0, height: 0)
        }

        self.present(alertController, animated: true)

        CacheManager.shared.formattedCacheSize { [weak alertController] sizeString in
            DispatchQueue.main.async {
                alertController?.title = makeCacheTitle(sizeString)
            }
        }
    }

    @IBAction private func handleDebugModeGesture(_ gestureRecognizer: UISwipeGestureRecognizer)
    {
        UserDefaults.standard.isDebugModeEnabled = false
    }

    private func openTwitter(username: String)
    {
        let twitterAppURL = URL(string: "twitter://user?screen_name=" + username)!
        UIApplication.shared.open(twitterAppURL, options: [:]) { (success) in
            if success {
                if let selectedIndexPath = self.tableView.indexPathForSelectedRow {
                    self.tableView.deselectRow(at: selectedIndexPath, animated: true)
                }
            } else {
                let safariURL = URL(string: "https://twitter.com/" + username)!
                self.openWebURL(safariURL, preferredTintColor: CSSTheme.blue)
            }
        }
    }

    private func openMastodon(username: String)
    {
        let components = username.split(separator: "@")
        guard components.count == 2 else { return }
        let server = String(components[1])
        let username = "@" + String(components[0])
        guard let serverURL = URL(string: "https://" + server) else { return }
        let mastodonURL = serverURL.appendingPathComponent(username)
        UIApplication.shared.open(mastodonURL, options: [:])
    }

    private func openThreads(username: String)
    {
        let safariURL = URL(string: "https://www.threads.net/@" + username)!
        UIApplication.shared.open(safariURL, options: [:])
    }

    @IBAction private func followAltStoreMastodon() { self.openMastodon(username: "@sidestoreio@fosstodon.org") }
    @IBAction private func followAltStoreThreads() { self.openThreads(username: "sidestore.io") }
    @IBAction private func followAltStoreTwitter() { self.openTwitter(username: "sidestoreio") }
    @objc @IBAction private func followAltStoreGitHub() { UIApplication.shared.open(AppConstants.URLs.sideStoreGitHub, options: [:]) }

    private func presentAnisetteSheet() {
        let sheetView = SettingsAnisetteSheetView(onDismiss: { [weak self] in
            DispatchQueue.main.async {
                self?.restoreVisibleCellsCardBackground()
            }
        })
        let hostingController = UIHostingController(rootView: sheetView)
        hostingController.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle
        hostingController.presentationController?.delegate = self
        self.present(hostingController, animated: true) { [weak self] in
            self?.restoreVisibleCellsCardBackground()
        }
    }

    private func presentPairingSheet() {
        let sheetView = SettingsPairingSheetView(onDismiss: { [weak self] in
            DispatchQueue.main.async {
                self?.restoreVisibleCellsCardBackground()
            }
        })
        let hostingController = UIHostingController(rootView: sheetView)
        hostingController.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle
        hostingController.presentationController?.delegate = self
        self.present(hostingController, animated: true) { [weak self] in
            self?.restoreVisibleCellsCardBackground()
        }
    }
}

extension SettingsViewController: UIAdaptivePresentationControllerDelegate {
    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        self.restoreVisibleCellsCardBackground()
    }
}

private extension SettingsViewController
{
    @objc private func openPatreonSettings(_ notification: Notification)
    {
    }

    @objc private func openErrorLog(_: Notification) {
        guard self.presentedViewController == nil else { return }
        self.navigationController?.popViewController(animated: false)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.performSegue(withIdentifier: "showErrorLog", sender: nil)
        }
    }
}

extension SettingsViewController
{
    override func numberOfSections(in tableView: UITableView) -> Int
    {
        return Section.allCases.count
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String?
    {
        return nil
    }

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String?
    {
        return nil
    }

    override func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool
    {
        return false
    }

    override func tableView(_ tableView: UITableView, canMoveRowAt indexPath: IndexPath) -> Bool
    {
        return false
    }

    override func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat
    {
        let section = Section.allCases[indexPath.section]
        if isSectionHidden(section) {
            return 0.0
        }

        if section == .display {
            return 107.0
        }

        if section == .account {
            if indexPath.row < 3 && !self.isAccountDetailsExpanded {
                return 0.0
            }
            if indexPath.row < 3 {
                return 48.0
            }
            if indexPath.row == 3 {
                return AccountVerificationRow.preferredHeight
            }
        }

        if section == .advancedSettings {
            let activeItems = UnifiedSettingsItem.activeItems
            guard activeItems.indices.contains(indexPath.row) else { return 0.0 }
            let baseHeight = super.tableView(tableView, heightForRowAt: activeItems[indexPath.row].originalIndexPath)
            return max(baseHeight, 50.0)
        }

        return max(super.tableView(tableView, heightForRowAt: indexPath), 50.0)
    }

    override func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath)
    {
        let section = Section.allCases[indexPath.section]

        if section == .display {
            if let appearanceCell = cell as? AppearanceSelectorTableViewCell {
                appearanceCell.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle
                appearanceCell.refreshAppearance(selected: SettingsAppearanceMode.current)
            }
            return
        }

        let totalRows = self.tableView(tableView, numberOfRowsInSection: indexPath.section)

        if section == .account {
            if indexPath.row < 3 {
                cell.clipsToBounds = true
                cell.isHidden = !self.isAccountDetailsExpanded
                cell.alpha = self.isAccountDetailsExpanded ? 1.0 : 0.0
            }

            if let insetCell = cell as? InsetGroupTableViewCell {
                if indexPath.row == 0 {
                    insetCell.style = .top
                } else if indexPath.row == 1 {
                    insetCell.style = .middle
                } else if indexPath.row == 2 {
                    insetCell.style = .bottom
                }
            } else if indexPath.row == 3, let actionCell = cell as? AccountVerificationRow {
                actionCell.style = .single
                actionCell.backgroundColor = .clear
                actionCell.contentView.backgroundColor = .clear
                if #available(iOS 14.0, tvOS 14.0, *) {
                    actionCell.backgroundConfiguration = .clear()
                }
                return
            }
        }

        self.styleInnerCardOfCell(cell, at: indexPath, totalRows: totalRows)

        if section == .account && indexPath.row < 3 {
            DispatchQueue.main.async { [weak self, weak cell] in
                guard let self = self, let cell = cell else { return }
                self.styleInnerCardOfCell(cell, at: indexPath, totalRows: 3)
            }
        }
    }

    override func tableView(_ tableView: UITableView, indentationLevelForRowAt indexPath: IndexPath) -> Int
    {
        let section = Section.allCases[indexPath.section]
        if section == .display || (section == .account && indexPath.row == 3) {
            return 0
        }
        if section == .advancedSettings {
            let activeItems = UnifiedSettingsItem.activeItems
            guard activeItems.indices.contains(indexPath.row) else { return 0 }
            return super.tableView(tableView, indentationLevelForRowAt: activeItems[indexPath.row].originalIndexPath)
        }
        return super.tableView(tableView, indentationLevelForRowAt: indexPath)
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int
    {
        let section = Section.allCases[section]
        switch section
        {
        case _ where isSectionHidden(section): return 0
        case .signIn: return (self.activeTeam == nil) ? 1 : 0
        case .account: return (self.activeTeam == nil) ? 0 : (self.accountStatus == .completed ? 3 : 4)
        case .display: return 1
        case .advancedSettings: return UnifiedSettingsItem.activeItems.count
        default: return 0
        }
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell
    {
        let section = Section.allCases[indexPath.section]

        if section == .display {
            let cell = tableView.dequeueReusableCell(withIdentifier: AppearanceSelectorTableViewCell.reuseIdentifier) as? AppearanceSelectorTableViewCell
                ?? AppearanceSelectorTableViewCell(style: .default, reuseIdentifier: AppearanceSelectorTableViewCell.reuseIdentifier)
            cell.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle
            cell.refreshAppearance(selected: SettingsAppearanceMode.current)
            cell.onSelectMode = { [weak self] mode in
                self?.applyAppearanceModeSelection(mode)
            }
            return cell
        }

        if section == .account && indexPath.row == 3 {
            let cell = tableView.dequeueReusableCell(withIdentifier: AccountVerificationRow.reuseIdentifier) as? AccountVerificationRow
                ?? AccountVerificationRow()
            cell.configure(with: self.accountStatus)
            cell.style = .single
            return cell
        }

        let effectiveIndexPath: IndexPath
        if section == .advancedSettings {
            let activeItems = UnifiedSettingsItem.activeItems
            effectiveIndexPath = activeItems[indexPath.row].originalIndexPath
        } else {
            effectiveIndexPath = indexPath
        }

        let cell = super.tableView(tableView, cellForRowAt: effectiveIndexPath)
        cell.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle
        cell.selectionStyle = .none

        if section == .account, let insetCell = cell as? InsetGroupTableViewCell {
            if indexPath.row == 0 {
                insetCell.style = .top
            } else if indexPath.row == 1 {
                insetCell.style = .middle
            } else if indexPath.row == 2 {
                insetCell.style = .bottom
            }
            let targetCardView = self.resolveTargetCardView(for: insetCell)
            targetCardView.backgroundColor = CSSTheme.white
        }

        if section == .advancedSettings,
           let insetCell = cell as? InsetGroupTableViewCell {
            let total = self.tableView(tableView, numberOfRowsInSection: indexPath.section)
            if total == 1 {
                insetCell.style = .single
            } else if indexPath.row == 0 {
                insetCell.style = .top
            } else if indexPath.row == total - 1 {
                insetCell.style = .bottom
            } else {
                insetCell.style = .middle
            }
            let targetCardView = self.resolveTargetCardView(for: insetCell)
            targetCardView.backgroundColor = CSSTheme.white
        }

        return cell
    }

    override func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView?
    {
        let section = Section.allCases[section]
        switch section
        {
        case _ where isSectionHidden(section): return nil
        case .signIn where self.activeTeam != nil: return nil
        case .account where self.activeTeam == nil: return nil
        case .signIn, .account, .display, .advancedSettings:
            let headerView = tableView.dequeueReusableHeaderFooterView(withIdentifier: "HeaderFooterView") as! SettingsHeaderFooterView
            self.prepare(headerView, for: section, isHeader: true)
            return headerView

        case .patreon, .appRefresh, .instructions, .techyThings, .credits, .betaTesting, .diagnostics:
            return nil
        }
    }

    override func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView?
    {
        let section = Section.allCases[section]
        switch section
        {
        case _ where isSectionHidden(section): return nil
        case .signIn where self.activeTeam != nil: return nil
        case .signIn, .display, .advancedSettings:
            let footerView = tableView.dequeueReusableHeaderFooterView(withIdentifier: "HeaderFooterView") as! SettingsHeaderFooterView
            self.prepare(footerView, for: section, isHeader: false)
            return footerView

        case .account, .patreon, .appRefresh, .credits, .techyThings, .instructions, .betaTesting, .diagnostics:
            return nil
        }
    }

    override func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat
    {
        let section = Section.allCases[section]
        switch section
        {
        case _ where isSectionHidden(section): return 0.01
        case .signIn where self.activeTeam != nil: return 0.01
        case .account where self.activeTeam == nil: return 0.01
        case .signIn, .account, .display, .advancedSettings:
            return self.preferredHeight(for: self.prototypeHeaderFooterView, in: section, isHeader: true)
        case .patreon, .appRefresh, .instructions, .techyThings, .credits, .betaTesting, .diagnostics:
            return 0.01
        }
    }

    override func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat
    {
        let section = Section.allCases[section]
        switch section
        {
        case _ where isSectionHidden(section): return 0.01
        case .signIn where self.activeTeam != nil: return 0.01
        case .display: return 12.0
        case .signIn, .advancedSettings:
            return self.preferredHeight(for: self.prototypeHeaderFooterView, in: section, isHeader: false)
        case .account, .patreon, .appRefresh, .credits, .techyThings, .instructions, .betaTesting, .diagnostics:
            return 0.01
        }
    }
}

extension SettingsViewController
{
    override func tableView(_ tableView: UITableView, didHighlightRowAt indexPath: IndexPath)
    {
        let section = Section.allCases[indexPath.section]
        guard section != .display else { return }

        if let cell = tableView.cellForRow(at: indexPath) {
            if !(section == .account && indexPath.row == 3) {
                let totalRows = self.tableView(tableView, numberOfRowsInSection: indexPath.section)
                self.styleInnerCardOfCell(cell, at: indexPath, totalRows: totalRows)
            }
        }
    }

    override func tableView(_ tableView: UITableView, didUnhighlightRowAt indexPath: IndexPath)
    {
        let section = Section.allCases[indexPath.section]
        guard section != .display else { return }

        if let cell = tableView.cellForRow(at: indexPath) {
            if !(section == .account && indexPath.row == 3) {
                let totalRows = self.tableView(tableView, numberOfRowsInSection: indexPath.section)
                DispatchQueue.main.async { [weak self] in
                    self?.styleInnerCardOfCell(cell, at: indexPath, totalRows: totalRows)
                }
            }
        }
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath)
    {
        tableView.deselectRow(at: indexPath, animated: false)
        let section = Section.allCases[indexPath.section]
        if section == .display {
            return
        }

        self.restoreVisibleCellsCardBackground()

        if let cell = tableView.cellForRow(at: indexPath) {
            UIView.animate(withDuration: 0.12, animations: {
                cell.transform = CGAffineTransform(translationX: 5, y: -2).scaledBy(x: 0.98, y: 0.98)
            }) { [weak self] _ in
                self?.restoreVisibleCellsCardBackground()
                UIView.animate(withDuration: 0.35, delay: 0, usingSpringWithDamping: 0.5, initialSpringVelocity: 0.5, options: .curveEaseOut, animations: {
                    cell.transform = .identity
                }, completion: { [weak self] _ in
                    self?.restoreVisibleCellsCardBackground()
                })
            }
        }

        verboseLog("[SettingsVC] didSelectRowAt: section \(section) (index \(indexPath.section)), row \(indexPath.row)")
        switch section
        {
        case .signIn:
            self.signIn()

        case .account:
            if indexPath.row == 3 {
                self.resolvePendingAccountActions()
            }

        case .display:
            break

        case .advancedSettings:
            let activeItems = UnifiedSettingsItem.activeItems
            guard activeItems.indices.contains(indexPath.row) else { break }
            let item = activeItems[indexPath.row]

            switch item {
            case .anisetteServers:
                self.presentAnisetteSheet()

            case .pairingAndDevices:
                self.presentPairingSheet()

            case .refreshAttempts, .errorLog:
                break

            case .refreshSideJITServer:
                let vc = UIHostingController(rootView: SideJITServerConfigView())
                vc.title = nil
                vc.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle
                self.navigationController?.pushViewController(vc, animated: true)

            case .certificateManagement:
                let vc = UIHostingController(rootView: CertificatesView(presentingViewController: self))
                vc.title = nil
                vc.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle
                self.prepare(for: UIStoryboardSegue(identifier: "certificateManagement", source: self, destination: vc), sender: nil)

            case .userCustomizations:
                let vc = UIHostingController(rootView: UserCustomizationsView())
                vc.title = nil
                vc.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle
                self.prepare(for: UIStoryboardSegue(identifier: "diagnostics", source: self, destination: vc), sender: nil)

            case .clearCache:
                self.clearCache()
            }

        case .patreon, .appRefresh, .instructions, .techyThings, .credits, .betaTesting, .diagnostics:
            break
        }
    }
}

#if !os(tvOS)
extension SettingsViewController: MFMailComposeViewControllerDelegate
{
    func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?)
    {
        if let error = error {
            let toastView = ToastView(error: error)
            toastView.show(in: self)
        }
        controller.dismiss(animated: true, completion: nil)
    }
}
#endif

extension SettingsViewController: UIGestureRecognizerDelegate
{
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        #if !os(tvOS)
        if gestureRecognizer === self.navigationController?.interactivePopGestureRecognizer {
            return (self.navigationController?.viewControllers.count ?? 0) > 1
        }
        #endif
        return true
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool
    {
        return true
    }
}

#if !os(tvOS)
extension SettingsViewController: INUIAddVoiceShortcutViewControllerDelegate
{
    func addVoiceShortcutViewController(_ controller: INUIAddVoiceShortcutViewController, didFinishWith voiceShortcut: INVoiceShortcut?, error: Error?)
    {
        if let indexPath = self.tableView.indexPathForSelectedRow {
            self.tableView.deselectRow(at: indexPath, animated: true)
        }
        controller.dismiss(animated: true, completion: nil)
        guard let error = error else { return }
        let toastView = ToastView(error: error)
        toastView.show(in: self)
    }

    func addVoiceShortcutViewControllerDidCancel(_ controller: INUIAddVoiceShortcutViewController)
    {
        if let indexPath = self.tableView.indexPathForSelectedRow {
            self.tableView.deselectRow(at: indexPath, animated: true)
        }
        controller.dismiss(animated: true, completion: nil)
    }
}
#endif
