public enum BrightnessError: Error, Equatable {
    case symbolUnavailable
    case notControllable
    case setFailed(code: Int32)
    case ddcWriteFailed
    case dimmingFailed(code: Int32)
}
