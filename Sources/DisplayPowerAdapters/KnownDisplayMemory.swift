public protocol KnownDisplayMemory {
    func records() -> [KnownDisplay]
    func remember(_ display: KnownDisplay)
}
