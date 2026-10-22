public enum PowerSwitchError: Error, Equatable {
    public enum Step: Equatable, Sendable {
        case begin
        case configure
        case complete
    }

    case symbolUnavailable
    case configurationFailed(step: Step, code: Int32)
}
