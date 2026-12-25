import XCTest

final class SonyWireTests: XCTestCase {
    private let initialize: [UInt8] = [0x3e, 0x0c, 0x00, 0x00, 0x00, 0x00, 0x02, 0x00, 0x00, 0x0e, 0x3c]
    private let acknowledge: [UInt8] = [0x3e, 0x01, 0x01, 0x00, 0x00, 0x00, 0x00, 0x02, 0x3c]
    private let initializeFrame = SonyFrame(kind: .primary, sequence: 0, payload: [0x00, 0x00])
    private let acknowledgeFrame = SonyFrame(kind: .ack, sequence: 1, payload: [])
    private let escapedPayload: [UInt8] = [
        0x3e, 0x0c, 0x00, 0x00, 0x00, 0x00, 0x05, 0x58, 0x00, 0xa0, 0x01, 0x3d, 0x2c, 0x46, 0x3c
    ]

    private func check(_ frame: SonyFrame, wire: [UInt8], file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(frame.encoded(), wire, file: file, line: line)
        var parser = SonyFrameParser()
        XCTAssertEqual(parser.consume(wire), [.success(frame)], file: file, line: line)
    }

    private func checkInvalid(_ frame: [UInt8], error: SonyFrameError,
                              file: StaticString = #filePath, line: UInt = #line) {
        var parser = SonyFrameParser()
        XCTAssertEqual(parser.consume(frame + initialize), [.failure(error), .success(initializeFrame)],
                       file: file, line: line)
    }

    func testInitializationVector() {
        check(initializeFrame, wire: initialize)
    }

    func testAcknowledgementOneVector() {
        check(acknowledgeFrame, wire: acknowledge)
    }

    func testAcknowledgementZeroVector() {
        check(SonyFrame(kind: .ack, sequence: 0, payload: []),
              wire: [0x3e, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x01, 0x3c])
    }

    func testAmbientWriteVector() {
        check(SonyFrame(kind: .primary, sequence: 0, payload: [0x68, 0x17, 0x01, 0x01, 0x01, 0x00, 0x14]),
              wire: [0x3e, 0x0c, 0x00, 0x00, 0x00, 0x00, 0x07, 0x68, 0x17, 0x01, 0x01, 0x01, 0x00, 0x14, 0xa9, 0x3c])
    }

    func testSecondaryListRequestVector() {
        check(SonyFrame(kind: .secondary, sequence: 1, payload: [0x36, 0x02]),
              wire: [0x3e, 0x0e, 0x01, 0x00, 0x00, 0x00, 0x02, 0x36, 0x02, 0x49, 0x3c])
    }

    func testEscapedPayloadVector() {
        check(SonyFrame(kind: .primary, sequence: 0, payload: [0x58, 0x00, 0xa0, 0x01, 0x3c]),
              wire: escapedPayload)
    }

    func testEscapedChecksumVector() {
        check(SonyFrame(kind: .primary, sequence: 1, payload: [0x58, 0x00, 0xa0, 0x01, 0x31]),
              wire: [0x3e, 0x0c, 0x01, 0x00, 0x00, 0x00, 0x05, 0x58, 0x00, 0xa0, 0x01, 0x31, 0x3d, 0x2c, 0x3c])
    }

    func testEveryReservedByteIsEscaped() {
        check(SonyFrame(kind: .secondary, sequence: 0, payload: [0x3c, 0x3d, 0x3e]),
              wire: [0x3e, 0x0e, 0x00, 0x00, 0x00, 0x00, 0x03, 0x3d, 0x2c, 0x3d, 0x2d, 0x3d, 0x2e, 0xc8, 0x3c])
    }

    func testRejectsWrongChecksum() {
        var damaged = initialize
        damaged[damaged.count - 2] ^= 0x01
        checkInvalid(damaged, error: .invalidChecksum)
    }

    func testRejectsWrongLengthWithValidChecksum() {
        checkInvalid([0x3e, 0x0c, 0x00, 0x00, 0x00, 0x00, 0x03, 0x00, 0x00, 0x0f, 0x3c],
                     error: .invalidLength)
    }

    func testRejectsUnknownKindWithValidChecksum() {
        checkInvalid([0x3e, 0x7f, 0x00, 0x00, 0x00, 0x00, 0x00, 0x7f, 0x3c], error: .unknownKind)
    }

    func testRejectsFrameBelowSevenLogicalBytes() {
        checkInvalid([0x3e, 0x0c, 0x00, 0x00, 0x00, 0x00, 0x0c, 0x3c], error: .tooShort)
    }

    func testReadsFrameFromOneChunk() {
        var parser = SonyFrameParser()
        XCTAssertEqual(parser.consume(initialize), [.success(initializeFrame)])
    }

    func testReadsFrameAtEveryTwoChunkSplit() {
        for split in 1..<initialize.count {
            var parser = SonyFrameParser()
            XCTAssertTrue(parser.consume(Array(initialize[..<split])).isEmpty)
            XCTAssertEqual(parser.consume(Array(initialize[split...])), [.success(initializeFrame)])
        }
    }

    func testReadsThreeChunksSplitInsideEscape() {
        var parser = SonyFrameParser()
        XCTAssertTrue(parser.consume(Array(escapedPayload[..<5])).isEmpty)
        XCTAssertTrue(parser.consume(Array(escapedPayload[5..<12])).isEmpty)
        let frame = SonyFrame(kind: .primary, sequence: 0, payload: [0x58, 0x00, 0xa0, 0x01, 0x3c])
        XCTAssertEqual(parser.consume(Array(escapedPayload[12...])), [.success(frame)])
    }

    func testReadsTwoFramesInOneChunkInOrder() {
        var parser = SonyFrameParser()
        XCTAssertEqual(parser.consume(initialize + acknowledge), [.success(initializeFrame), .success(acknowledgeFrame)])
    }

    func testDiscardsGarbageBeforeAndBetweenFrames() {
        var parser = SonyFrameParser()
        XCTAssertTrue(parser.consume([0xff, 0x3d, 0x3c, 0x08]).isEmpty)
        XCTAssertEqual(parser.consume([0x3d, 0x20] + acknowledge + [0x00, 0x3c] + initialize),
                       [.success(acknowledgeFrame), .success(initializeFrame)])
    }

    func testEnforcesMaximumEscapedWireLength() throws {
        let payload = Array(repeating: UInt8(0), count: 2039)
        let frame = SonyFrame(kind: .primary, sequence: 0, payload: payload)
        let boundary = try XCTUnwrap(frame.encoded())
        XCTAssertEqual(boundary.count, 2048)
        XCTAssertEqual(Array(boundary[3..<7]), [0x00, 0x00, 0x07, 0xf7])
        check(frame, wire: boundary)
        XCTAssertNil(SonyFrame(kind: .primary, sequence: 0, payload: payload + [0]).encoded())
        XCTAssertNil(SonyFrame(kind: .primary, sequence: 0, payload: [0x3e] + payload.dropLast()).encoded())
    }

    func testOversizedStreamFrameDoesNotPoisonLaterFrames() {
        var parser = SonyFrameParser()
        XCTAssertTrue(parser.consume([0x3e] + Array(repeating: 0, count: 2046)).isEmpty)
        XCTAssertEqual(parser.consume([0x00]), [.failure(.tooLong)])
        XCTAssertEqual(parser.consume([0x11, 0x3c] + initialize), [.success(initializeFrame)])
    }

    func testRejectsMalformedEscapeAndInvalidSequence() {
        checkInvalid([0x3e, 0x3d, 0x3c], error: .invalidEscape)
        checkInvalid([0x3e, 0x3d, 0x29, 0x3c], error: .invalidEscape)
        checkInvalid([0x3e, 0x3e, 0x3c], error: .unescapedStart)
        checkInvalid([0x3e, 0x0c, 0x02, 0x00, 0x00, 0x00, 0x00, 0x0e, 0x3c],
                     error: .invalidSequence)
        XCTAssertNil(SonyFrame(kind: .primary, sequence: 2, payload: []).encoded())
    }
}
