import CoreGraphics

public enum IndicatorPlacement {
    private static let bottomInset: CGFloat = 80

    public static func frame(size: CGSize, in displayFrame: CGRect) -> CGRect {
        let width = min(size.width, displayFrame.width)
        let height = min(size.height, displayFrame.height)
        let x = displayFrame.minX + (displayFrame.width - width) / 2
        let y = min(displayFrame.minY + bottomInset, displayFrame.maxY - height)
        return CGRect(x: x, y: y, width: width, height: height)
    }
}
