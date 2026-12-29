import SwiftUI

struct AppTheme {
    static func backgroundGradient() -> LinearGradient {
        LinearGradient(
            colors: [
                AppColors.background.opacity(0.98),
                Color(hex: "#2B1A1B"),
                Color.black.opacity(0.96)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var cardCornerRadius: CGFloat { 22 }
    static var shadow: some View { Color.clear.shadow(color: AppColors.shadow, radius: 12, x: 0, y: 10) }

    static func glassBackground(cornerRadius: CGFloat = cardCornerRadius) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(AppColors.card)
            .overlay(
                LinearGradient(
                    colors: [
                        AppColors.textPrimary.opacity(0.12),
                        AppColors.textPrimary.opacity(0.02),
                        Color.black.opacity(0.08)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(AppColors.border, lineWidth: 1)
            )
            .shadow(color: AppColors.shadow, radius: 24, x: 0, y: 16)
    }
}

struct GlassPanelModifier: ViewModifier {
    var cornerRadius: CGFloat = AppTheme.cardCornerRadius
    var padding: CGFloat = Spacing.lg

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(AppTheme.glassBackground(cornerRadius: cornerRadius))
    }
}

struct ConsoleTextFieldModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(Typography.callout)
            .foregroundColor(AppColors.textPrimary)
            .tint(AppColors.accent)
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(AppColors.cardSubtle)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(AppColors.border, lineWidth: 1)
                    )
            )
    }
}

struct ConsolePrimaryButtonStyle: ButtonStyle {
    var compact = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typography.callout)
            .frame(maxWidth: .infinity)
            .padding(.vertical, compact ? Spacing.sm : Spacing.md)
            .padding(.horizontal, Spacing.lg)
            .foregroundColor(AppColors.background)
            .background(
                RoundedRectangle(cornerRadius: compact ? 14 : 18, style: .continuous)
                    .fill(AppColors.accent)
                    .shadow(color: AppColors.accent.opacity(configuration.isPressed ? 0.12 : 0.22), radius: 18, x: 0, y: 10)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.8), value: configuration.isPressed)
    }
}

struct ConsoleSecondaryButtonStyle: ButtonStyle {
    var compact = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typography.callout)
            .padding(.vertical, compact ? Spacing.sm : Spacing.md)
            .padding(.horizontal, Spacing.lg)
            .foregroundColor(AppColors.textPrimary)
            .background(
                RoundedRectangle(cornerRadius: compact ? 14 : 18, style: .continuous)
                    .fill(AppColors.cardSubtle)
                    .overlay(
                        RoundedRectangle(cornerRadius: compact ? 14 : 18, style: .continuous)
                            .stroke(AppColors.border, lineWidth: 1)
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.82), value: configuration.isPressed)
    }
}

struct ConsoleIconButtonStyle: ButtonStyle {
    var size: CGFloat = 44

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold, design: .rounded))
            .foregroundColor(AppColors.textPrimary)
            .frame(width: size, height: size)
            .background(
                Circle()
                    .fill(AppColors.cardSubtle)
                    .overlay(Circle().stroke(AppColors.border, lineWidth: 1))
            )
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.8), value: configuration.isPressed)
    }
}

extension View {
    func glassPanel(cornerRadius: CGFloat = AppTheme.cardCornerRadius, padding: CGFloat = Spacing.lg) -> some View {
        modifier(GlassPanelModifier(cornerRadius: cornerRadius, padding: padding))
    }

    func consoleTextField() -> some View {
        modifier(ConsoleTextFieldModifier())
    }
}

struct ConsoleChip: View {
    let title: String
    var isSelected = false
    var systemImage: String?
    var compact = false

    var body: some View {
        HStack(spacing: Spacing.xs) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 10, weight: .semibold))
            }
            Text(title)
        }
        .font(Typography.caption)
        .foregroundColor(isSelected ? AppColors.background : AppColors.textSecondary)
        .padding(.horizontal, compact ? Spacing.sm : Spacing.md)
        .padding(.vertical, Spacing.sm)
        .background(
            Capsule()
                .fill(isSelected ? AppColors.accent : AppColors.cardSubtle)
                .overlay(Capsule().stroke(isSelected ? AppColors.accent.opacity(0.45) : AppColors.border, lineWidth: 1))
        )
    }
}

struct ConsoleSectionHeader: View {
    let title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(title)
                .font(Typography.titleM)
                .foregroundColor(AppColors.textPrimary)
            if let subtitle {
                Text(subtitle)
                    .font(Typography.caption)
                    .foregroundColor(AppColors.textSecondary)
            }
        }
    }
}
