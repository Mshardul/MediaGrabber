import Foundation

// Which volume and file a path leads to, following symlinks and ignoring how the name is spelled.
struct FileStat: Equatable {
    let device: Int32
    let inode: UInt64

    init?(_ url: URL) {
        var info = stat()
        guard stat(url.path, &info) == 0 else { return nil }
        device = info.st_dev
        inode = info.st_ino
    }
}
