//
//  MapStamp.swift
//  FootprintDiary
//
//  내 지도에만 있는 표시 — 스탬프.
//
//  무엇을 새길지는 세 가지로 걸렀다.
//   1. 걸어야만 알 수 있는가 — 차나 항공사진, 거리뷰로 알 수 있으면 뺀다
//   2. 한 손으로 한 번에 찍을 수 있는가 — 걷는 중에는 손이 하나뿐이다
//   3. 나중에 내가 실제로 다시 찾아볼 것인가
//
//  세 번째가 가장 많이 걸러 냈다. "여기 예뻤다" 같은 건 남기기는 쉬운데 다시 찾아보지
//  않는다. 그래서 감상이 아니라 쓸모로 골랐다 — 옛 지도가 그랬듯이.
//
//  종류는 StampCatalog에 값의 목록으로 두었다 (200가지가 넘는다).
//
//  한 번 찍은 자리에는 다시 다녀온 것도 셀 수 있다. 근처에 서 있을 때만, 하루에 한 번만
//  센다 — 손가락이 아니라 발걸음을 세는 숫자여야 한다. 횟수와 함께 언제 갔는지도 남는다.
//
//  찍는 자리는 두 가지다. 걷는 중에는 지금 선 자리에 바로 찍고, 지도를 길게 눌러
//  원하는 지점에 찍을 수도 있다. 찍은 뒤에도 끌어서 자리를 고칠 수 있다.
//  걸을 때는 한 손뿐이라 정확히 짚을 수 없고, 돌아와서 다듬는 편이 실제로 더 정확하다.
//
//  그래서 스탬프에는 성격이 다른 둘이 섞인다 — 다녀온 자리와, 아직 안 가본 자리.
//  길게 눌러 찍은 자리가 내가 걸어 본 땅 밖이면 '가볼 곳'으로 남긴다(isPlanned).
//  가보지 않은 자리는 다녀온 횟수로 세지 않고, 지도에서도 흐리게 서고, 그 자리에
//  실제로 닿는 순간 '가본 곳'으로 굳는다. 가름이 없으면 백지도가 내 발로 그린 것과
//  가고 싶은 곳의 뒤죽박죽이 되어, 지도가 하던 말을 잃는다.
//

import Foundation
import SwiftData
import CoreLocation

@Model
final class MapStamp {
    /// StampKind.id. 나중에 종류가 늘거나 줄어도 저장된 값이 깨지지 않도록 문자열로 둔다.
    var kindID: String = "other"
    var latitude: Double = 0
    var longitude: Double = 0
    var createdAt: Date = Date.now

    /// 그 자리에 서 보지 않고 지도 위에 미리 찍어 둔 자리인지.
    ///
    /// 이 앱의 스탬프는 본디 '다녀온 자리'를 남기는 물건이지만, 지도를 길게 누르면
    /// 한 번도 밟지 않은 자리에도 찍힌다. 그 둘을 같은 기록으로 두면 백지도가
    /// '내가 간 곳'과 '가고 싶은 곳'의 뒤죽박죽이 되어, 지도를 펼쳐도 어디까지가
    /// 내 발로 그린 것인지 알 수 없다. 그래서 찍는 순간에 갈라 둔다.
    ///
    /// 참이면 `createdAt`은 방문이 아니라 '찍어 둔 때'다. 다녀온 횟수를 셀 때
    /// 그 날짜를 첫 방문으로 세면 가보지도 않은 자리가 한 번 다녀온 자리가 된다.
    ///
    /// 기본값이 거짓인 것은 이 속성이 생기기 전에 찍힌 스탬프 때문이다. 그때는
    /// 가름이 없었으니 알 길이 없고, 모르는 것은 '가본 곳'으로 두어야 한다 —
    /// 지난 기록이 어느 날 갑자기 안 가본 곳으로 뒤집히지 않는다.
    var isPlanned: Bool = false

    /// 미리 찍어 둔 자리에 실제로 처음 다녀온 때. 아직 안 갔으면 비어 있다.
    ///
    /// 이 값이 채워져도 `isPlanned`는 참으로 남는다. '가볼 곳으로 찍어 두었다가
    /// 정말로 갔다'는 것은 지워 버리기 아까운 이야기이고, 무엇보다 `createdAt`이
    /// 방문이 아니라는 사실은 다녀온 뒤에도 변하지 않는다.
    var arrivedAt: Date?

    /// 덧붙인 한 줄 (없어도 된다)
    var note: String = ""
    /// 내가 붙인 이름 (없으면 종류 이름으로 부른다).
    ///
    /// 종류는 '카페'까지밖에 말해 주지 못한다. 그런데 몇 달 뒤에 지도를 열어 그 자리가
    /// 무엇이었는지 되살리는 것은 늘 '퇴근길 카페' 쪽이다. 그래서 부르던 이름을
    /// 따로 받아 둔다 — 값이 없던 시절에 찍힌 스탬프도 깨지지 않도록 기본값을 준다.
    var placeName: String = ""

    /// 다시 다녀왔다고 남긴 기록들.
    ///
    /// 처음 찍은 날은 여기 들어 있지 않다 — createdAt이 곧 첫 방문이다. 그래야 이 속성이
    /// 생기기 전에 찍힌 스탬프도 '한 번 다녀온 자리'로 제대로 셈해진다.
    ///
    /// 옵셔널 배열인 것은 취향이 아니다 — CloudKit은 여럿을 거느리는 관계가 비어 오는 것을
    /// 허용해야 한다고 못 박는다. 다루기 번거로운 것은 아래 셈틀들이 대신 받아 준다.
    @Relationship(deleteRule: .cascade, inverse: \StampVisit.stamp)
    var revisits: [StampVisit]?

    /// 이 자리를 두고 '오늘 다녀오셨죠?' 하고 마지막으로 물어본 때.
    ///
    /// 오늘의 발자취(DayTimeline)가 걸음에서 짚어 낸 자리를 물을 때만 적힌다.
    /// '다녀왔어요'든 '아니에요'든 물어본 날짜가 남는다 — 남기는 것은 대답이 아니라
    /// 물어봤다는 사실이다. 아니라고 한 자리를 다시 묻는 것이 가장 성가시고, 성가신
    /// 물음은 한 번 겪으면 그다음부터 읽지도 않고 넘기게 된다. (Visit.askedAboutStamp와
    /// 같은 뜻이되, 저쪽은 '스탬프를 찍을까'를 묻고 이쪽은 '다녀왔나'를 묻는다)
    ///
    /// 날마다 새로 묻는다. 어제 아니라고 한 자리에 오늘 진짜로 갔을 수 있다.
    var visitAskedAt: Date?

    /// 이 자리의 심볼로 쓸 스티커 (투명 PNG).
    ///
    /// 비어 있으면 종류(kind)의 그림으로 찍는다. 카메라로 한 장 찍어 넣으면 그때부터
    /// 지도에 그 그림이 얹힌다 — '카페' 대신 그 가게 간판이 지도에 서는 셈이다.
    ///
    /// 사진(photos)과 따로 두는 까닭은 하는 일이 다르기 때문이다. 사진은 '거기가
    /// 어땠나'를 남기는 것이라 여러 장이고 나중에 들춰 보는 것이지만, 심볼은 지도에서
    /// '어느 자리인가'를 한눈에 알아보게 하는 것이라 딱 한 장이고 늘 보인다.
    ///
    /// 한 변 720px로 잘라 담는다 (StickerMaker.outputSide). 원본을 그대로 담으면 한 장에
    /// 수 MB가 되어 스탬프 몇 십 개만으로 아이클라우드 동기화가 무거워진다. 720은 화면
    /// 가득 펼쳐 봐도(StickerViewer) 흐려지지 않는 가장 작은 크기에서 잡은 것이다.
    ///
    /// 사진과 같이 바깥에 둔다(.externalStorage). 저장소 파일 안에 그대로 박아 두면
    /// 스탬프를 한 줄 읽을 때마다 그림까지 딸려 올라와, 목록을 넘기는 것만으로
    /// 메모리가 몇 십 MB씩 든다.
    @Attribute(.externalStorage)
    var stickerData: Data?

    /// 실제로 그릴 것이 있는 스티커만 돌려준다.
    ///
    /// 빈 값은 없는 것으로 친다. 저장소에 속성을 새로 더하면 이미 있던 줄에 nil 대신
    /// 빈 Data가 들어와 있는 일이 있고, 그대로 두면 '스티커가 있다'고 하면서 정작
    /// 그릴 것이 없는 자리가 생긴다 — 편집 화면은 '다시 찍기'라고 하는데 지도에는
    /// 기본 그림이 찍혀 있는 꼴이다. 묻는 곳마다 따로 걸러내면 반드시 한 군데를
    /// 빠뜨리므로 여기 하나로 둔다.
    var sticker: Data? {
        guard let stickerData, !stickerData.isEmpty else { return nil }
        return stickerData
    }

    /// 이 자리의 사진.
    ///
    /// 하루치로 묶는 일기 사진과 달리 자리에 붙는다. '그날 어땠나'가 아니라
    /// '거기가 어땠나'를 남기는 것이라, 몇 달 뒤에 그 자리를 다시 찾을 때 쓰인다.
    @Relationship(deleteRule: .cascade, inverse: \StampPhoto.stamp)
    var photos: [StampPhoto]?

    init(
        kind: StampKind,
        coordinate: CLLocationCoordinate2D,
        createdAt: Date = .now,
        note: String = "",
        placeName: String = "",
        isPlanned: Bool = false
    ) {
        self.kindID = kind.id
        self.latitude = coordinate.latitude
        self.longitude = coordinate.longitude
        self.createdAt = createdAt
        self.note = note
        self.placeName = placeName
        self.isPlanned = isPlanned
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    /// 저장된 값이 알 수 없는 종류이면 '그 밖'으로 떨어뜨린다 (앱이 깨지지 않게)
    var kind: StampKind {
        StampCatalog.kind(id: kindID)
    }

    /// 지도와 화면에서 이 스탬프를 부르는 이름
    var displayName: String {
        placeName.isEmpty ? kind.title : placeName
    }

    /// 찍은 차례대로 (붙인 차례가 아니라 찍은 때가 이야기의 차례다)
    var photosInOrder: [StampPhoto] {
        (photos ?? []).sorted { $0.createdAt < $1.createdAt }
    }

    var photoCount: Int { photos?.count ?? 0 }

    /// 옵셔널 배열은 append로 넣으면 비어 있을 때 조용히 아무 일도 일어나지 않는다.
    /// 그래서 넣고 빼는 길을 여기 하나로 두고, 바깥에서는 배열을 만지지 않는다.
    func addPhoto(_ photo: StampPhoto) {
        photos = (photos ?? []) + [photo]
    }

    func removePhoto(_ photo: StampPhoto) {
        photos = (photos ?? []).filter { $0.persistentModelID != photo.persistentModelID }
    }

    // MARK: - 다시 다녀오기

    /// 이 안에 들어와 있어야 '다녀왔다'고 남길 수 있는 거리(m).
    ///
    /// 100m로 잡았다. 도시에서 위치는 건물 사이에서 수십 미터씩 튀는데, 그보다 좁게
    /// 잡으면 정작 그 가게 안에 서 있는데도 단추가 잠긴다. 반대로 더 넓히면 앞 블록을
    /// 지나가기만 해도 다녀온 것이 되어, 이 기록이 아무 말도 하지 않게 된다.
    /// (사진 스팟과 같은 자다 — 이 앱에서 '거기 있다'고 치는 거리는 하나로 둔다)
    static let visitRadius: CLLocationDistance = 100

    /// 다시 다녀온 차례대로
    var revisitsInOrder: [StampVisit] {
        (revisits ?? []).sorted { $0.date < $1.date }
    }

    /// 아직 한 번도 가보지 않은 자리인지.
    ///
    /// 지도에서 흐리게 서고, 목록에서 따로 묶이고, 다녀온 곳을 세는 자리마다 빠진다.
    /// 이것 하나로 갈리도록 묻는 곳마다 따로 셈하지 않고 여기 두었다.
    var isUnvisited: Bool { isPlanned && arrivedAt == nil }

    /// 이 자리에 처음 서 본 때. 아직 안 가봤으면 없다.
    ///
    /// 미리 찍어 둔 자리가 아니면 찍은 때가 곧 처음 간 때다 — 그 자리에 서서 찍은 것이다.
    var firstVisitedAt: Date? {
        isPlanned ? arrivedAt : createdAt
    }

    /// 처음 간 때부터 차례대로 늘어놓은 모든 방문. 안 가본 자리는 비어 있다.
    var visitDates: [Date] {
        (firstVisitedAt.map { [$0] } ?? []) + revisitsInOrder.map(\.date)
    }

    /// 몇 번 다녀온 자리인지 (처음 간 날을 첫 번째로 센다). 안 가본 자리는 0이다.
    var visitCount: Int {
        visitDates.count
    }

    /// 마지막으로 다녀온 때. 안 가본 자리는 없다.
    var lastVisitedAt: Date? {
        visitDates.last
    }

    /// 그날 이미 다녀온 것으로 남아 있는지
    func hasVisited(on date: Date, calendar: Calendar = .current) -> Bool {
        visitDates.contains { calendar.isDate($0, inSameDayAs: date) }
    }

    /// 오늘 한 번 더 남길 수 있는지.
    ///
    /// 하루에 한 번만 받는다. 단골 가게에 앉아 있는 동안 눌리는 대로 올라가면 '몇 번
    /// 다녀왔나'가 아니라 '몇 번 눌렀나'가 되어 버린다. 하루 한 번으로 끊어야 그 숫자가
    /// 며칠 동안의 발걸음으로 읽힌다.
    func canAddVisit(now: Date = .now, calendar: Calendar = .current) -> Bool {
        !hasVisited(on: now, calendar: calendar)
    }

    /// 오늘 다녀왔는지 물어볼 만한 자리인지.
    ///
    /// 이미 오늘 다녀온 것으로 남아 있으면(canAddVisit이 거짓) 물을 것이 없고,
    /// 오늘 한 번 물어본 자리도 다시 묻지 않는다.
    func canAskAboutVisit(now: Date = .now, calendar: Calendar = .current) -> Bool {
        guard canAddVisit(now: now, calendar: calendar) else { return false }
        guard let visitAskedAt else { return true }
        return !calendar.isDate(visitAskedAt, inSameDayAs: now)
    }

    /// 지금 선 자리에서 이 스탬프까지의 거리(m)
    func distance(from location: CLLocation) -> CLLocationDistance {
        CLLocation(latitude: latitude, longitude: longitude).distance(from: location)
    }

    /// 남길 수 있을 만큼 가까이 와 있는지
    func isNearby(_ location: CLLocation) -> Bool {
        distance(from: location) <= Self.visitRadius
    }

    /// 다녀온 것으로 한 번 센다. 셀 수 있는 자리인지는 부르는 쪽에서 먼저 본다.
    ///
    /// 미리 찍어 둔 자리에 처음 닿은 것은 '한 번 더'가 아니라 '가본 곳이 되는' 순간이라
    /// 다시 다녀온 목록이 아니라 도착한 때에 적는다. 여기서 갈라 두지 않으면 부르는
    /// 쪽마다 '이번이 첫 걸음인가'를 따져야 하고, 한 군데만 빠뜨려도 가보지 않은 자리가
    /// 두 번 다녀온 자리로 남는다.
    func addVisit(at date: Date = .now) {
        if isPlanned, arrivedAt == nil {
            arrivedAt = date
            return
        }
        revisits = (revisits ?? []) + [StampVisit(date: date)]
    }

    /// 지울 수 있는 방문이 있는지. 그 자리에 서서 찍은 첫 방문(찍은 때)은 도장 자체라 지우지 않는다.
    var canRemoveLastVisit: Bool {
        !(revisits ?? []).isEmpty || (isPlanned && arrivedAt != nil)
    }

    /// 가장 나중 방문 하나를 되돌린다. 다시 다녀온 기록이 있으면 그것을 돌려주고(부르는 쪽이 지운다),
    /// 없으면 미리 찍어 둔 자리의 도착을 거둬 다시 가볼 곳으로 돌린다.
    func removeLastVisit() -> StampVisit? {
        if let last = revisitsInOrder.last {
            revisits?.removeAll { $0 === last }
            return last
        }
        if isPlanned { arrivedAt = nil }
        return nil
    }
}

/// 스탬프를 찍은 뒤에 다시 다녀왔다고 남긴 한 번.
///
/// 횟수만 세지 않고 때를 남기는 까닭이 있다. '열두 번 갔다'는 것보다 '지난주에도 갔다'가
/// 나중에 훨씬 쓸모 있고, 언제 갔는지가 남아야 한동안 발길이 끊긴 자리도 눈에 띈다.
///
/// 스탬프가 지워지면 함께 지워진다.
@Model
final class StampVisit {
    var date: Date = Date.now
    /// 어느 자리의 방문인지 (MapStamp.revisits의 짝)
    var stamp: MapStamp?

    init(date: Date = .now) {
        self.date = date
    }
}

/// 스탬프 한 자리에 붙는 사진.
///
/// 스탬프가 지워지면 함께 지워진다 (자리가 없으면 그 사진도 갈 곳이 없다).
@Model
final class StampPhoto {
    @Attribute(.externalStorage)
    var data: Data = Data()
    var createdAt: Date = Date.now
    /// 어느 자리의 사진인지 (MapStamp.photos의 짝)
    var stamp: MapStamp?

    init(data: Data, createdAt: Date = .now) {
        self.data = data
        self.createdAt = createdAt
    }
}
