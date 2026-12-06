#if CAPSTONE_HAS_AARCH64
import Foundation

// MARK: - Symbols

/// Addresses of the symbols `nm` lists for a slice, for undoing otool's habit of
/// printing a branch target that has a symbol as the symbol's name.
struct SymbolAddresses: Sendable {
    private let addressesByName: [String: Set<UInt64>]

    static func load(path: String, architecture: String) throws -> SymbolAddresses {
        let output = try ToolRunner.run(["nm", "-arch", architecture, "--defined-only", path])
        var addressesByName: [String: Set<UInt64>] = [:]
        for rawLine in output.split(separator: UInt8(ascii: "\n")) {
            let fields = rawLine.split(separator: UInt8(ascii: " "), maxSplits: 2)
            guard fields.count == 3, let address = UInt64(String(bytes: fields[0], encoding: .utf8) ?? "", radix: 16) else {
                continue
            }
            addressesByName[String(bytes: fields[2], encoding: .utf8) ?? "", default: []].insert(address)
        }
        return SymbolAddresses(addressesByName: addressesByName)
    }

    /// The addresses otool's symbolic operand stands for: a name, quoted when it
    /// holds characters such as `:`, optionally followed by `+0x…` or `-0x…`.
    /// Empty when `nm` lists no symbol of the name.
    func addresses(ofSymbolicOperand operand: String) -> Set<UInt64> {
        var name = Substring(operand)
        var addend: Int64 = 0
        if name.hasPrefix("\"") {
            guard let closingQuote = name.dropFirst().firstIndex(of: "\"") else {
                return []
            }
            let rest = name[name.index(after: closingQuote)...]
            name = name[name.index(after: name.startIndex) ..< closingQuote]
            if !rest.isEmpty {
                guard let parsedAddend = Self.addend(rest) else { return [] }
                addend = parsedAddend
            }
        } else if let sign = name.lastIndex(where: { $0 == "+" || $0 == "-" }),
                  let parsedAddend = Self.addend(name[sign...]) {
            addend = parsedAddend
            name = name[..<sign]
        }
        guard let addresses = addressesByName[String(name)] else {
            return []
        }
        return Set(addresses.map { UInt64(bitPattern: Int64(bitPattern: $0) &+ addend) })
    }

    private static func addend(_ text: Substring) -> Int64? {
        guard let sign = text.first, sign == "+" || sign == "-" else { return nil }
        let digits = text.dropFirst()
        guard digits.hasPrefix("0x"), let magnitude = Int64(digits.dropFirst(2), radix: 16) else { return nil }
        return sign == "-" ? -magnitude : magnitude
    }
}

// MARK: - Tools

/// Runs a developer tool through `xcrun` and returns its standard output.
enum ToolRunner {
    struct Failure: Error, CustomStringConvertible {
        let arguments: [String]
        let status: Int32
        let standardError: String
        var description: String {
            "xcrun \(arguments.joined(separator: " ")) exited with \(status): \(standardError)"
        }
    }

    static func run(_ arguments: [String]) throws -> [UInt8] {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
        process.arguments = arguments
        let outputPipe = Pipe()
        let errorFile = FileManager.default.temporaryDirectory
            .appendingPathComponent("otool-agreement-\(UUID().uuidString).stderr")
        FileManager.default.createFile(atPath: errorFile.path, contents: nil)
        defer { try? FileManager.default.removeItem(at: errorFile) }
        process.standardOutput = outputPipe
        process.standardError = try FileHandle(forWritingTo: errorFile)
        try process.run()
        // Read before waiting: otool writes far more than a pipe holds.
        let output = outputPipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            let standardError = (try? String(contentsOf: errorFile, encoding: .utf8)) ?? ""
            throw Failure(arguments: arguments, status: process.terminationStatus, standardError: standardError)
        }
        return [UInt8](output)
    }

    /// Whether `xcrun` finds the tool.
    static func isAvailable(_ tool: String) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
        process.arguments = ["-f", tool]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            return false
        }
        process.waitUntilExit()
        return process.terminationStatus == 0
    }
}

// MARK: - Operand text

extension OtoolListing {
    /// Splits operands at the commas outside brackets and braces.
    static func splitOperands(_ operands: String) -> [String] {
        guard !operands.isEmpty else { return [] }
        var parts: [String] = []
        var current = ""
        var depth = 0
        for character in operands {
            switch character {
            case "[", "{": depth += 1
            case "]", "}": depth -= 1
            default: break
            }
            if character == ",", depth == 0 {
                parts.append(current.trimmingCharacters(in: .whitespaces))
                current = ""
            } else {
                current.append(character)
            }
        }
        parts.append(current.trimmingCharacters(in: .whitespaces))
        return parts
    }

    /// `#16`, `#-0x1c`, `0x10`, `-4` as a number.
    static func immediate(_ text: String) -> Int64? {
        var digits = Substring(text)
        if digits.hasPrefix("#") { digits = digits.dropFirst() }
        var isNegative = false
        if digits.hasPrefix("-") {
            isNegative = true
            digits = digits.dropFirst()
        }
        let magnitude = digits.hasPrefix("0x") ? Int64(digits.dropFirst(2), radix: 16) : Int64(digits)
        return magnitude.map { isNegative ? -$0 : $0 }
    }
}
#endif
