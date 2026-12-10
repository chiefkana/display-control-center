import CoreGraphics
import DisplayKernel
import Testing
@testable import BrightnessKeysAdapters

private let main = DisplayID(1)
private let dell = DisplayID(2)
private let lg = DisplayID(3)

private let sideBySide: [(id: DisplayID, frame: CGRect)] = [
    (main, CGRect(x: 0, y: 0, width: 1920, height: 1080)),
    (dell, CGRect(x: 1920, y: 0, width: 2560, height: 1440)),
]

@Test func pointInsideADisplayReturnsThatDisplay() {
    #expect(CursorDisplayLookup.displayID(at: CGPoint(x: 100, y: 100), in: sideBySide) == main)
}

@Test func pointInTheSecondDisplayReturnsIt() {
    #expect(CursorDisplayLookup.displayID(at: CGPoint(x: 3000, y: 700), in: sideBySide) == dell)
}

@Test func pointOutsideEveryDisplayReturnsNilWhileAPointInsideReturnsItsDisplay() {
    #expect(CursorDisplayLookup.displayID(at: CGPoint(x: 6000, y: 100), in: sideBySide) == nil)
    #expect(CursorDisplayLookup.displayID(at: CGPoint(x: 4479, y: 1439), in: sideBySide) == dell)
}

@Test func noDisplaysReturnsNilWhileAFrameContainingThePointReturnsIt() {
    let single: [(id: DisplayID, frame: CGRect)] = [(main, CGRect(x: 0, y: 0, width: 10, height: 10))]

    #expect(CursorDisplayLookup.displayID(at: CGPoint(x: 0, y: 0), in: []) == nil)
    #expect(CursorDisplayLookup.displayID(at: CGPoint(x: 0, y: 0), in: single) == main)
}

@Test func sharedVerticalEdgeBelongsToTheDisplayOnTheRight() {
    #expect(CursorDisplayLookup.displayID(at: CGPoint(x: 1920, y: 500), in: sideBySide) == dell)
}

@Test func leftEdgeOfTheRightmostDisplayCountsAsInside() {
    #expect(CursorDisplayLookup.displayID(at: CGPoint(x: 0, y: 0), in: sideBySide) == main)
}

@Test func maxXOfTheOnlyDisplayIsOutsideWhileTheLastInsidePixelIsInside() {
    let single: [(id: DisplayID, frame: CGRect)] = [(main, CGRect(x: 0, y: 0, width: 1920, height: 1080))]

    #expect(CursorDisplayLookup.displayID(at: CGPoint(x: 1919, y: 500), in: single) == main)
    #expect(CursorDisplayLookup.displayID(at: CGPoint(x: 1920, y: 500), in: single) == nil)
}

@Test func maxYOfTheDisplayAboveIsOutside() {
    let stacked: [(id: DisplayID, frame: CGRect)] = [
        (main, CGRect(x: 0, y: 0, width: 1920, height: 1080)),
        (lg, CGRect(x: 0, y: 1080, width: 1920, height: 1080)),
    ]

    #expect(CursorDisplayLookup.displayID(at: CGPoint(x: 500, y: 1080), in: stacked) == lg)
}

@Test func displayToTheLeftWithNegativeOriginIsFound() {
    let layout: [(id: DisplayID, frame: CGRect)] = [
        (main, CGRect(x: 0, y: 0, width: 1920, height: 1080)),
        (lg, CGRect(x: -2560, y: 0, width: 2560, height: 1440)),
    ]

    #expect(CursorDisplayLookup.displayID(at: CGPoint(x: -1, y: 500), in: layout) == lg)
    #expect(CursorDisplayLookup.displayID(at: CGPoint(x: -2560, y: 500), in: layout) == lg)
}

@Test func displayAboveWithNegativeOriginIsFound() {
    let layout: [(id: DisplayID, frame: CGRect)] = [
        (main, CGRect(x: 0, y: 0, width: 1920, height: 1080)),
        (lg, CGRect(x: 0, y: -1440, width: 2560, height: 1440)),
    ]

    #expect(CursorDisplayLookup.displayID(at: CGPoint(x: 100, y: -1), in: layout) == lg)
    #expect(CursorDisplayLookup.displayID(at: CGPoint(x: 100, y: 0), in: layout) == main)
}

@Test func overlappingMirroredDisplaysReturnTheFirst() {
    let mirrored: [(id: DisplayID, frame: CGRect)] = [
        (main, CGRect(x: 0, y: 0, width: 1920, height: 1080)),
        (dell, CGRect(x: 0, y: 0, width: 1920, height: 1080)),
    ]

    #expect(CursorDisplayLookup.displayID(at: CGPoint(x: 10, y: 10), in: mirrored) == main)
}
