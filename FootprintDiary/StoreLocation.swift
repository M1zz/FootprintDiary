import Foundation

/// 기록 파일 자리 — 앱 그룹 폴더가 아니라 앱 자신의 Application Support.
///
/// 예전에는 SwiftData 가 앱 그룹 entitlement 를 보고 파일을 그룹 폴더에 두었다. 공유 폴더의 파일을
/// 잠근 채 앱이 잠들면 iOS 가 `0xdead10cc` 로 앱을 끈다. 위젯은 이 파일을 열지 않으므로
/// (위젯은 `WalkSnapshot` 이 그룹에 남긴 요약만 읽는다) 앱 폴더로 옮긴다.
///
/// 처음 한 번만 옛 파일을 새 자리로 **복사**한다. 옛 파일은 백업으로 남긴다.
/// 복사가 실패하면 새 자리에 생긴 조각을 지우고 이번 실행은 옛 자리를 연다 — 다음 실행에서 다시 시도한다.
/// 저장소를 열기 전에 메인 스레드에서 한 번 돈다. 사진(`.default_SUPPORT`)까지 옮기므로 수백 MB 일 수 있지만,
/// 같은 볼륨 안의 복사라 APFS 가 복제(clone)로 처리해 크기와 상관없이 금방 끝난다.
enum StoreLocation {
    static let appGroup = "group.com.leeo.FootprintDiary"
    static let fileName = "default.store"
    static let movedKey = "storeMovedOutOfAppGroup"

    /// 이번 실행이 열 저장 파일. 필요하면 옛 파일을 먼저 옮겨 둔다.
    static let url: URL = resolve(
        old: FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroup)?
            .appending(path: "Library/Application Support/\(fileName)"),
        new: URL.applicationSupportDirectory.appending(path: fileName)
    )

    /// 옛 자리(`old`)의 파일을 새 자리(`new`)로 한 번만 복사하고, 열 자리를 돌려준다.
    static func resolve(old: URL?, new: URL, defaults: UserDefaults = .standard,
                        fileManager fm: FileManager = .default) -> URL {
        let newDir = new.deletingLastPathComponent()
        try? fm.createDirectory(at: newDir, withIntermediateDirectories: true)   // 새 설치엔 폴더가 없다
        guard !defaults.bool(forKey: movedKey) else { return new }
        guard let old, old != new, fm.fileExists(atPath: old.path),
              !fm.fileExists(atPath: new.path) else {
            defaults.set(true, forKey: movedKey)
            return new
        }
        let oldDir = old.deletingLastPathComponent()
        let name = old.lastPathComponent
        let base = old.deletingPathExtension().lastPathComponent
        // 본 파일은 맨 끝에 옮긴다 — 본 파일이 새 자리에 있으면 옮기기가 끝난 것이다.
        let names = [name + "-wal", name + "-shm", ".\(base)_SUPPORT", ".\(name)_SUPPORT", "ckAssetFiles", name]
            .filter { fm.fileExists(atPath: oldDir.appending(path: $0).path) }
        // 같은 볼륨의 임시 폴더에 다 복사한 뒤 이름만 바꿔 넣는다(이름 바꾸기는 한 번에 끝난다).
        let staging = newDir.appending(path: ".storeMigration")
        do {
            try? fm.removeItem(at: staging)
            try fm.createDirectory(at: staging, withIntermediateDirectories: true)
            for item in names {
                try fm.copyItem(at: oldDir.appending(path: item), to: staging.appending(path: item))
            }
            for item in names {
                let target = newDir.appending(path: item)
                try? fm.removeItem(at: target)   // 끊긴 지난 시도가 남긴 조각
                try fm.moveItem(at: staging.appending(path: item), to: target)
            }
            try? fm.removeItem(at: staging)
            defaults.set(true, forKey: movedKey)
            return new
        } catch {
            print("⚠️ 기록 파일을 옮기지 못해 이번 실행은 옛 자리를 엽니다: \(error)")
            try? fm.removeItem(at: staging)
            for item in names { try? fm.removeItem(at: newDir.appending(path: item)) }
            return old
        }
    }
}
