import SwiftUI

struct ResourceCard: View {
    let resource: ResourceLink

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.md) {
            Image(systemName: "doc.text")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(AppColors.accent)
                .frame(width: 38, height: 38)
                .background(AppColors.accentMuted, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(resource.title)
                    .font(Typography.callout)
                    .foregroundColor(AppColors.textPrimary)
                if let sourceName = resource.sourceName, !sourceName.isEmpty {
                    Text(sourceName)
                        .font(Typography.micro)
                        .foregroundColor(AppColors.textSecondary)
                }
                if let description = resource.description, !description.isEmpty {
                    Text(description)
                        .font(Typography.caption)
                        .foregroundColor(AppColors.textSecondary)
                        .lineLimit(2)
                }
            }
            Spacer()
            Link(destination: URL(string: resource.url) ?? URL(string: "https://example.com")!) {
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(AppColors.background)
                    .frame(width: 34, height: 34)
                    .background(AppColors.accent, in: Circle())
            }
        }
        .glassPanel(cornerRadius: 18, padding: Spacing.md)
    }
}
