public enum DDCProbeResult: Equatable, Sendable {
    case supported(maximum: UInt16, current: UInt16)
    case unsupported
}
