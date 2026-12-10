enum DDCPacket {
    private static let hostAddress: UInt8 = 0x51
    private static let displayWriteAddress: UInt8 = 0x6E
    private static let replyLength = 11
    private static let replyHeader: UInt8 = 0x88
    private static let replyOpcode: UInt8 = 0x02

    static func setVCP(_ code: UInt8, value: UInt16) -> [UInt8] {
        withChecksum([0x84, 0x03, code, UInt8(value >> 8), UInt8(value & 0xFF)], seed: displayWriteAddress ^ hostAddress)
    }

    static func getVCP(_ code: UInt8) -> [UInt8] {
        withChecksum([0x82, 0x01, code], seed: displayWriteAddress ^ hostAddress)
    }

    static func parseVCPReply(_ bytes: [UInt8], code: UInt8) -> (current: UInt16, maximum: UInt16)? {
        guard bytes.count == replyLength,
              checksum(bytes.dropLast(), seed: hostAddress ^ 0x01) == bytes[replyLength - 1],
              bytes[0] == displayWriteAddress, bytes[1] == replyHeader, bytes[2] == replyOpcode, bytes[3] == 0, bytes[4] == code else { return nil }
        return (current: word(bytes[8], bytes[9]), maximum: word(bytes[6], bytes[7]))
    }

    private static func withChecksum(_ payload: [UInt8], seed: UInt8) -> [UInt8] {
        payload + [checksum(payload, seed: seed)]
    }

    private static func checksum(_ bytes: some Sequence<UInt8>, seed: UInt8) -> UInt8 {
        bytes.reduce(seed, ^)
    }

    private static func word(_ high: UInt8, _ low: UInt8) -> UInt16 {
        UInt16(high) << 8 | UInt16(low)
    }
}
