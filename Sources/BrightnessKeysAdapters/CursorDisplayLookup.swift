import CoreGraphics
import DisplayKernel

public enum CursorDisplayLookup {
    public static func displayID(at point: CGPoint, in displays: [(id: DisplayID, frame: CGRect)]) -> DisplayID? {
        displays.first { display in
            display.frame.minX <= point.x && point.x < display.frame.maxX
                && display.frame.minY <= point.y && point.y < display.frame.maxY
        }?.id
    }
}
