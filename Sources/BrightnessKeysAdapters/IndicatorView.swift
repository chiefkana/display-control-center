import SwiftUI

struct IndicatorView: View {
    let content: IndicatorContent

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: content.symbolName)
                    .font(.system(size: 18, weight: .medium))
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.25))
                        Capsule().fill(.white)
                            .frame(width: proxy.size.width * content.fillFraction)
                    }
                }
                .frame(height: 6)
            }
            Text(content.caption)
                .font(.system(size: 13, weight: .medium))
                .monospacedDigit()
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black.opacity(0.7), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
