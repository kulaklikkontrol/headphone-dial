enum SonyFrameError: Error, Equatable {
    case tooShort
    case tooLong
    case invalidEscape
    case unescapedStart
    case invalidChecksum
    case invalidLength
    case unknownKind
    case invalidSequence
}

struct SonyFrame: Equatable {
    enum Kind: UInt8 {
        case ack = 0x01
        case primary = 0x0c
        case secondary = 0x0e
    }

    static let maximumWireSize = 2048
    fileprivate static let start: UInt8 = 0x3e
    fileprivate static let end: UInt8 = 0x3c
    fileprivate static let escape: UInt8 = 0x3d

    let kind: Kind
    let sequence: UInt8
    let payload: [UInt8]

    func encoded() -> [UInt8]? {
        let headerSize = 6
        guard sequence <= 1, payload.count <= Self.maximumWireSize - headerSize - 3 else {
            return nil
        }

        let length = UInt32(payload.count)
        var body: [UInt8] = [kind.rawValue, sequence]
        for shift in stride(from: 24, through: 0, by: -8) {
            body.append(UInt8(truncatingIfNeeded: length >> shift))
        }
        body.append(contentsOf: payload)
        body.append(body.reduce(0, &+))

        var wire: [UInt8] = [Self.start]
        for byte in body {
            if byte == Self.end || byte == Self.escape || byte == Self.start {
                wire.append(Self.escape)
                wire.append(byte & ~0x10)
            } else {
                wire.append(byte)
            }
        }
        wire.append(Self.end)
        return wire.count <= Self.maximumWireSize ? wire : nil
    }

    fileprivate static func decode(_ escaped: [UInt8]) -> Result<SonyFrame, SonyFrameError> {
        var body: [UInt8] = []
        var pendingEscape = false
        for byte in escaped {
            if pendingEscape {
                guard (0x2c...0x2e).contains(byte) else { return .failure(.invalidEscape) }
                body.append(byte | 0x10)
                pendingEscape = false
            } else if byte == escape {
                pendingEscape = true
            } else if byte == start {
                return .failure(.unescapedStart)
            } else {
                body.append(byte)
            }
        }
        guard !pendingEscape else { return .failure(.invalidEscape) }
        guard body.count >= 7 else { return .failure(.tooShort) }
        guard body.dropLast().reduce(0, &+) == body.last else { return .failure(.invalidChecksum) }
        let length = body[2..<6].reduce(UInt32(0)) { ($0 << 8) | UInt32($1) }
        guard length == UInt32(body.count - 7) else { return .failure(.invalidLength) }
        guard let kind = Kind(rawValue: body[0]) else { return .failure(.unknownKind) }
        guard body[1] <= 1 else { return .failure(.invalidSequence) }
        return .success(SonyFrame(kind: kind, sequence: body[1], payload: Array(body[6..<(body.count - 1)])))
    }
}

struct SonyFrameParser {
    private enum State {
        case waiting
        case reading
        case discarding
    }

    private var state = State.waiting
    private var body: [UInt8] = []

    mutating func consume(_ bytes: [UInt8]) -> [Result<SonyFrame, SonyFrameError>] {
        var results: [Result<SonyFrame, SonyFrameError>] = []
        for byte in bytes {
            switch state {
            case .waiting:
                if byte == SonyFrame.start { state = .reading }
            case .reading:
                if byte == SonyFrame.end {
                    results.append(SonyFrame.decode(body))
                    body.removeAll(keepingCapacity: true)
                    state = .waiting
                } else if body.count < SonyFrame.maximumWireSize - 2 {
                    body.append(byte)
                } else {
                    results.append(.failure(.tooLong))
                    body.removeAll(keepingCapacity: true)
                    state = .discarding
                }
            case .discarding:
                if byte == SonyFrame.end { state = .waiting }
            }
        }
        return results
    }
}

struct SonyRequest: Equatable {
    let kind: SonyFrame.Kind
    let payload: [UInt8]
    let key: String
    /// Changes nothing on the headphones, so it may be sent again when no acknowledgement came.
    let isRead: Bool

    init(_ payload: [UInt8], kind: SonyFrame.Kind = .primary, key: String? = nil, isRead: Bool = false) {
        self.kind = kind
        self.payload = payload
        self.isRead = isRead
        self.key = key ?? payload.prefix(2).map { String($0, radix: 16) }.joined(separator: ":")
    }
}
