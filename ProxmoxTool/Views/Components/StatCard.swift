import SwiftUI

struct StatCard: View {
    let title: String
    let value: String
    let color: Color
    var systemImage: String? = nil

    var body: some View {
        VStack(spacing: 6) {
            if let icon = systemImage {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(color)
            }
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(color)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}
