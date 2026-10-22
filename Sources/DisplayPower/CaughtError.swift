func caughtError(from action: () throws -> Void) -> Error? {
    do { try action() } catch { return error }
    return nil
}
