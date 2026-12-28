import Foundation

public struct BundleEntry: Sendable, Equatable {
    public let name: String
    public let contents: String
}

public struct DiagnosticBundle: Sendable {
    /// The redacted files a bundle would hold; a log with nothing in it is left out.
    public static func entries(appLogTail: String, jobLog: String?, report: String) -> [BundleEntry] {
        [("app-log-tail.txt", appLogTail), ("report.txt", report), ("job-log.txt", jobLog ?? "")]
            .filter { !$0.1.isEmpty }
            .map { BundleEntry(name: $0.0, contents: LogRedaction.redact($0.1)) }
    }

    public static func archive(_ entries: [BundleEntry], date: Date) -> Data {
        StoreOnlyZipWriter.write(entries: entries, date: date)
    }
}

// Minimal store-only (uncompressed) zip writer: no external zip dependency is linked in this project.
private enum StoreOnlyZipWriter {
    private static let localFileHeaderSignature: [UInt8] = [0x50, 0x4B, 0x03, 0x04]
    private static let centralDirectorySignature: [UInt8] = [0x50, 0x4B, 0x01, 0x02]
    private static let endOfCentralDirectorySignature: [UInt8] = [0x50, 0x4B, 0x05, 0x06]
    private static let versionNeededToExtract: UInt16 = 20
    private static let versionMadeBy: UInt16 = 20
    private static let generalPurposeFlags: UInt16 = 0
    private static let storedCompressionMethod: UInt16 = 0

    static func write(entries: [BundleEntry], date: Date) -> Data {
        let stamp = dosStamp(date)
        var fileData = Data()
        var centralDirectory = Data()
        var localHeaderOffset = UInt32(0)

        for entry in entries {
            let nameBytes = Data(entry.name.utf8)
            let contentBytes = Data(entry.contents.utf8)
            let checksum = crc32(contentBytes)

            fileData.append(localFileHeader(
                nameBytes: nameBytes,
                contentBytes: contentBytes,
                checksum: checksum,
                stamp: stamp
            ))
            fileData.append(contentBytes)

            centralDirectory.append(centralDirectoryEntry(
                nameBytes: nameBytes,
                contentBytes: contentBytes,
                checksum: checksum,
                localHeaderOffset: localHeaderOffset,
                stamp: stamp
            ))

            localHeaderOffset += UInt32(localFileHeaderSize + nameBytes.count) + UInt32(contentBytes.count)
        }

        let endRecord = endOfCentralDirectoryRecord(
            entryCount: entries.count,
            centralDirectorySize: UInt32(centralDirectory.count),
            centralDirectoryOffset: localHeaderOffset
        )

        return fileData + centralDirectory + endRecord
    }

    private static let localFileHeaderSize = 30

    // Zip keeps local time in two 16-bit words, to the nearest two seconds, counting years from 1980.
    private static func dosStamp(_ date: Date) -> Data {
        let parts = Calendar(identifier: .gregorian)
            .dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        let time = (parts.hour ?? 0) << 11 | (parts.minute ?? 0) << 5 | (parts.second ?? 0) / 2
        let day = max(0, (parts.year ?? 1980) - 1980) << 9 | (parts.month ?? 1) << 5 | (parts.day ?? 1)
        var stamp = Data()
        stamp.append(littleEndian: UInt16(truncatingIfNeeded: time))
        stamp.append(littleEndian: UInt16(truncatingIfNeeded: day))
        return stamp
    }

    private static func localFileHeader(
        nameBytes: Data,
        contentBytes: Data,
        checksum: UInt32,
        stamp: Data
    ) -> Data {
        var header = Data()
        header.append(contentsOf: localFileHeaderSignature)
        header.append(littleEndian: versionNeededToExtract)
        header.append(littleEndian: generalPurposeFlags)
        header.append(littleEndian: storedCompressionMethod)
        header.append(stamp)
        header.append(littleEndian: checksum)
        header.append(littleEndian: UInt32(contentBytes.count))
        header.append(littleEndian: UInt32(contentBytes.count))
        header.append(littleEndian: UInt16(nameBytes.count))
        header.append(littleEndian: UInt16(0))
        header.append(nameBytes)
        return header
    }

    private static func centralDirectoryEntry(
        nameBytes: Data,
        contentBytes: Data,
        checksum: UInt32,
        localHeaderOffset: UInt32,
        stamp: Data
    ) -> Data {
        var entry = Data()
        entry.append(contentsOf: centralDirectorySignature)
        entry.append(littleEndian: versionMadeBy)
        entry.append(littleEndian: versionNeededToExtract)
        entry.append(littleEndian: generalPurposeFlags)
        entry.append(littleEndian: storedCompressionMethod)
        entry.append(stamp)
        entry.append(littleEndian: checksum)
        entry.append(littleEndian: UInt32(contentBytes.count))
        entry.append(littleEndian: UInt32(contentBytes.count))
        entry.append(littleEndian: UInt16(nameBytes.count))
        entry.append(littleEndian: UInt16(0))
        entry.append(littleEndian: UInt16(0))
        entry.append(littleEndian: UInt16(0))
        entry.append(littleEndian: UInt16(0))
        entry.append(littleEndian: UInt32(0))
        entry.append(littleEndian: localHeaderOffset)
        entry.append(nameBytes)
        return entry
    }

    private static func endOfCentralDirectoryRecord(
        entryCount: Int,
        centralDirectorySize: UInt32,
        centralDirectoryOffset: UInt32
    ) -> Data {
        var record = Data()
        record.append(contentsOf: endOfCentralDirectorySignature)
        record.append(littleEndian: UInt16(0))
        record.append(littleEndian: UInt16(0))
        record.append(littleEndian: UInt16(entryCount))
        record.append(littleEndian: UInt16(entryCount))
        record.append(littleEndian: centralDirectorySize)
        record.append(littleEndian: centralDirectoryOffset)
        record.append(littleEndian: UInt16(0))
        return record
    }

    private static func crc32(_ data: Data) -> UInt32 {
        let polynomial: UInt32 = 0xEDB8_8320
        var crc: UInt32 = 0xFFFF_FFFF
        for byte in data {
            crc ^= UInt32(byte)
            for _ in 0 ..< 8 {
                crc = (crc & 1) != 0 ? (crc >> 1) ^ polynomial : crc >> 1
            }
        }
        return crc ^ 0xFFFF_FFFF
    }
}

private extension Data {
    mutating func append(littleEndian value: UInt16) {
        append(contentsOf: [UInt8(value & 0xFF), UInt8((value >> 8) & 0xFF)])
    }

    mutating func append(littleEndian value: UInt32) {
        append(contentsOf: [
            UInt8(value & 0xFF),
            UInt8((value >> 8) & 0xFF),
            UInt8((value >> 16) & 0xFF),
            UInt8((value >> 24) & 0xFF)
        ])
    }
}
