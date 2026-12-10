import Testing
@testable import BrightnessAdapters

// Checksums below are computed by hand from the DDC/CI rule: 0x6E ^ 0x51 ^ every payload byte before the checksum.
@Suite struct DDCPacketTests {
    @Test func settingLuminanceToZeroBuildsTheWritePayload() {
        // 0x3F ^ 84 ^ 03 ^ 10 ^ 00 ^ 00 = A8
        #expect(DDCPacket.setVCP(0x10, value: 0) == [0x84, 0x03, 0x10, 0x00, 0x00, 0xA8])
    }

    @Test func settingLuminanceToFiftyBuildsTheWritePayload() {
        // 0x3F ^ 84 ^ 03 ^ 10 ^ 00 ^ 32 = 9A
        #expect(DDCPacket.setVCP(0x10, value: 50) == [0x84, 0x03, 0x10, 0x00, 0x32, 0x9A])
    }

    @Test func settingLuminanceToOneHundredBuildsTheWritePayload() {
        // 0x3F ^ 84 ^ 03 ^ 10 ^ 00 ^ 64 = CC
        #expect(DDCPacket.setVCP(0x10, value: 100) == [0x84, 0x03, 0x10, 0x00, 0x64, 0xCC])
    }

    @Test func aValueAbove255SplitsIntoHighAndLowBytes() {
        // 0x3F ^ 84 ^ 03 ^ 10 ^ 03 ^ E8 = 43
        #expect(DDCPacket.setVCP(0x10, value: 1000) == [0x84, 0x03, 0x10, 0x03, 0xE8, 0x43])
    }

    @Test func theCodeByteIsPartOfThePayloadAndTheChecksum() {
        // 0x3F ^ 84 ^ 03 ^ 12 ^ 12 ^ 34 = 8C
        #expect(DDCPacket.setVCP(0x12, value: 0x1234) == [0x84, 0x03, 0x12, 0x12, 0x34, 0x8C])
    }

    @Test func gettingLuminanceBuildsTheReadRequest() {
        // 0x3F ^ 82 ^ 01 ^ 10 = AC
        #expect(DDCPacket.getVCP(0x10) == [0x82, 0x01, 0x10, 0xAC])
    }

    @Test func gettingAnotherCodeChangesTheChecksum() {
        // 0x3F ^ 82 ^ 01 ^ 12 = AE
        #expect(DDCPacket.getVCP(0x12) == [0x82, 0x01, 0x12, 0xAE])
    }

    @Test func aGoodReplyYieldsTheCurrentAndMaximumValues() {
        let reply = DDCPacket.parseVCPReply(DDCSample.reply100of50, code: 0x10)

        #expect(reply?.current == 50)
        #expect(reply?.maximum == 100)
    }

    @Test func aTwoByteReplyYieldsTheHighAndLowBytesTogether() {
        // 0x50 ^ 6E ^ 88 ^ 02 ^ 00 ^ 10 ^ 00 ^ 03 ^ E8 ^ 01 ^ F4 = BA
        let bytes: [UInt8] = [0x6E, 0x88, 0x02, 0x00, 0x10, 0x00, 0x03, 0xE8, 0x01, 0xF4, 0xBA]
        let reply = DDCPacket.parseVCPReply(bytes, code: 0x10)

        #expect(reply?.maximum == 1000)
        #expect(reply?.current == 500)
    }

    @Test func aReplyForAnotherCodeIsRejected() {
        #expect(DDCPacket.parseVCPReply(DDCSample.reply100of50, code: 0x12) == nil)
    }

    @Test func aReplyWithABadChecksumIsRejected() {
        var bytes = DDCSample.reply100of50
        bytes[bytes.count - 1] = 0xF3

        #expect(DDCPacket.parseVCPReply(bytes, code: 0x10) == nil)
    }

    @Test func aReplyWithANonZeroResultCodeIsRejected() {
        // 0x50 ^ 6E ^ 88 ^ 02 ^ 01 ^ 10 ^ 00 ^ 00 ^ 64 ^ 00 ^ 32 = F3, valid checksum
        let bytes: [UInt8] = [0x6E, 0x88, 0x02, 0x01, 0x10, 0x00, 0x00, 0x64, 0x00, 0x32, 0xF3]

        #expect(DDCPacket.parseVCPReply(bytes, code: 0x10) == nil)
    }

    @Test func aReplyWithAnotherDestinationByteIsRejectedEvenWithAValidChecksum() {
        // 0x50 ^ 6F ^ 88 ^ 02 ^ 00 ^ 10 ^ 00 ^ 00 ^ 64 ^ 00 ^ 32 = F3
        let bytes: [UInt8] = [0x6F, 0x88, 0x02, 0x00, 0x10, 0x00, 0x00, 0x64, 0x00, 0x32, 0xF3]

        #expect(DDCPacket.parseVCPReply(bytes, code: 0x10) == nil)
    }

    @Test func aReplyWithAnotherLengthByteIsRejectedEvenWithAValidChecksum() {
        // 0x50 ^ 6E ^ 87 ^ 02 ^ 00 ^ 10 ^ 00 ^ 00 ^ 64 ^ 00 ^ 32 = FD
        let bytes: [UInt8] = [0x6E, 0x87, 0x02, 0x00, 0x10, 0x00, 0x00, 0x64, 0x00, 0x32, 0xFD]

        #expect(DDCPacket.parseVCPReply(bytes, code: 0x10) == nil)
    }

    @Test func aReplyWithAnotherOpcodeIsRejectedEvenWithAValidChecksum() {
        // 0x50 ^ 6E ^ 88 ^ 03 ^ 00 ^ 10 ^ 00 ^ 00 ^ 64 ^ 00 ^ 32 = F3
        let bytes: [UInt8] = [0x6E, 0x88, 0x03, 0x00, 0x10, 0x00, 0x00, 0x64, 0x00, 0x32, 0xF3]

        #expect(DDCPacket.parseVCPReply(bytes, code: 0x10) == nil)
    }

    @Test func aShortReplyIsRejected() {
        #expect(DDCPacket.parseVCPReply(Array(DDCSample.reply100of50.dropLast()), code: 0x10) == nil)
    }

    @Test func anEmptyReplyIsRejected() {
        #expect(DDCPacket.parseVCPReply([], code: 0x10) == nil)
    }
}
