import XCTest

/// 주요 화면의 버튼을 하나씩 눌러 반응 없음 · 꺼짐 · 막다른 화면을 잡는다.
/// 결제 확정 · 외부 링크 · 구매 복원 · 리뷰는 누르지 않는다.
final class QAButtonsTests: QABase {

    override func setUp() {
        super.setUp()
        continueAfterFailure = true
        makeApp().launch()
    }

    /// 한 번에 찍은 화면 계층으로 지금 화면의 모양을 요약한다(읽는 도중 바뀌어도 깨지지 않게).
    func signature() -> String {
        let d = app.debugDescription
        let navs = d.split(separator: "\n").filter { $0.contains("NavigationBar,") }.map { l -> String in
            if let r = l.range(of: "identifier: '") { return String(l[r.upperBound...].prefix(while: { $0 != "'" })) }
            return "?"
        }
        let marks = ["ActivityListView", "Sheet", "Alert,", "Keyboard,", "PopoverDismissRegion", "WebView"].map { "\($0):\(d.components(separatedBy: $0).count - 1)" }
        let menus = d.components(separatedBy: "MenuItem,").count - 1
        let lines = d.split(separator: "\n").count / 10   // 화면 위 요소 수가 크게 바뀌면(새 창) 잡힌다
        return (navs + marks + ["menu:\(menus)", "size:\(lines)", "fg:\(app.state == .runningForeground)"]).joined(separator: "|")
    }

    func openSettingsRow(_ prefix: String) -> XCUIElement? {
        app.buttons["gearshape"].firstMatch.tap(); sleep(2)
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
        for _ in 0..<6 where !(row.exists && row.isHittable) { app.swipeUp(); usleep(700_000) }
        return row.exists && row.isHittable ? row : nil
    }

    /// 설정 안 버튼들
    func test01_SettingsButtons() {
        goToMain()
        let rows = ProcessInfo.processInfo.environment["QA_ROWS"].map { $0.components(separatedBy: ";") } ?? ["요금제 보기", "평생으로 바꾸기", "기록 상태 보기", "피드백 보내기",
                    "Siri와 단축어", "백업 및 복원", "새로 생긴 것", "앞으로 만들 기능", "친구에게 소개하기", "선물하기", "개발자 응원하기",
                    "지도 모양", "스티커 크기"]
        for r in rows {
            guard let row = openSettingsRow(r) else { XCTFail("설정에서 '\(r)' 를 찾지 못함"); relaunch(); continue }
            let before = signature()
            row.tap(); sleep(6); handleAlerts(1)
            shot("btn-\(r)")
            let alive = app.state == .runningForeground || app.state == .runningBackground
            let after = signature()
            print("=====BTN \(r) | before=\(before) | after=\(after)")
            dump("btn-\(r)")
            XCTAssertTrue(alive, "'\(r)' 를 누르니 앱이 꺼졌다")
            XCTAssertNotEqual(before, after, "'\(r)' 를 눌러도 아무 반응이 없다")
            if app.state != .runningForeground { app.activate(); sleep(2) }
            relaunch()
        }
    }

    /// 지도 화면 버튼: 배경 지도 비춰보기 · 추적
    func test02_MapButtons() {
        goToMain()
        let bg = app.buttons["배경 지도 비춰보기"].firstMatch
        XCTAssertTrue(bg.waitForExistence(timeout: 5))
        let v0 = bg.value as? String
        bg.tap(); sleep(1)
        XCTAssertNotEqual(v0, bg.value as? String, "'배경 지도 비춰보기' 를 눌러도 켜짐/꺼짐이 바뀌지 않는다")
        shot("bg-map-on")
        bg.tap(); sleep(1)
        let track = app.buttons["추적"].firstMatch
        if track.exists {
            let t0 = track.value as? String
            track.tap(); sleep(1)
            print("=====TRACK \(t0 ?? "nil") -> \((track.value as? String) ?? "nil")")
            XCTAssertNotEqual(t0, track.value as? String, "'추적' 버튼을 눌러도 값이 바뀌지 않는다")
        }
        // 일지 · 목록 · 설정 모두 닫고 돌아올 수 있는가
        for id in ["book.closed", "list.bullet", "gearshape"] {
            app.buttons[id].firstMatch.tap(); sleep(2)
            dismissSheet()
            if !stampHereButton.isHittable { dismissSheet() }
            XCTAssertTrue(waitHittable(stampHereButton, 5), "'\(id)' 화면에서 지도로 돌아올 수 없다")
        }
    }

    /// 도장 상세의 버튼: 스티커 추가(잠김) · 이미지 추가 · 지도에서 보기
    func test03_StampDetailButtons() {
        goToMain()
        openList()
        let first = app.buttons.matching(NSPredicate(format: "label CONTAINS '년 '")).firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 5), "목록에 도장이 없다")
        first.tap(); sleep(2)
        for r in ["스티커 추가하기", "이미지 추가하기", "지도에서 보기"] {
            let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", r)).firstMatch
            for _ in 0..<3 where !(b.exists && b.isHittable) { app.swipeUp(); sleep(1) }
            guard b.exists else { XCTFail("도장 상세에 '\(r)' 가 없다"); continue }
            let before = signature()
            b.tap(); sleep(3); handleAlerts(1)
            let after = signature()
            print("=====BTN \(r) | before=\(before) | after=\(after)")
            dump("detail-\(r)")
            XCTAssertNotEqual(before, after, "도장 상세 '\(r)' 를 눌러도 반응이 없다")
            relaunch(); openList(); first.tap(); sleep(2)
        }
    }

    /// 멀리 떨어진 곳을 길게 눌러 찍은 도장은 '가볼 곳' 으로 남아야 한다(다녀온 횟수 0).
    func test04_FarPlannedPlaceIsNotVisited() {
        goToMain()
        // 지도를 멀리 옮긴다: 크게 끌어 화면 밖으로
        for _ in 0..<3 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.65)).press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)))
            sleep(1)
        }
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)).press(forDuration: 1.5)
        let kind = pickFirstStamp(categoryIndex: 4) // 동물
        XCTAssertTrue(stampHereButton.waitForExistence(timeout: 8))
        if app.searchFields.firstMatch.exists { dismissSheet() }
        openList()
        app.segmentedControls.buttons.element(boundBy: 0).tap(); sleep(1)
        let item = listItem(prefix: kind)
        for _ in 0..<4 where !(item.exists && item.isHittable) { app.swipeUp(); sleep(1) }
        XCTAssertTrue(item.exists, "멀리 길게 눌러 찍은 '\(kind)' 가 목록에 없다")
        item.tap(); sleep(2)
        dump("far-planned-detail")
        shot("far-planned-detail")
        let visitedOnce = app.staticTexts.matching(NSPredicate(format: "label CONTAINS '다녀온 횟수, 1번'")).count > 0
        let alreadyToday = app.buttons["오늘은 이미 남겼어요"].exists
        let filename = "far-planned"
        let att = XCTAttachment(screenshot: app.screenshot()); att.name = filename; att.lifetime = .keepAlways; add(att)
        XCTAssertFalse(visitedOnce || alreadyToday, "걸어 본 적 없는 먼 자리에 길게 눌러 찍은 도장이 '가볼 곳' 이 아니라 이미 다녀온 곳(1번 · 오늘 남김)으로 잡힌다")
        // 치우기
        app.swipeUp(); sleep(1)
        if app.buttons["이 스탬프 지우기"].exists {
            app.buttons["이 스탬프 지우기"].tap(); sleep(1)
            app.buttons.matching(NSPredicate(format: "label CONTAINS '지우기' OR label CONTAINS '삭제'")).allElementsBoundByIndex.filter { $0.isHittable && $0.label != "이 스탬프 지우기" }.last?.tap()
            sleep(1)
        }
    }

    /// 내 기록 내보내기(GPX · CSV): 누르면 파일을 보낼 공유 창(또는 안내)이 떠야 한다.
    func test05_ExportShowsShareSheet() {
        continueAfterFailure = true
        goToMain()
        for r in ["GPX로 내보내기", "CSV로 내보내기"] {
            guard let row = openSettingsRow(r) else { XCTFail("설정에서 '\(r)' 를 찾지 못함"); relaunch(); continue }
            row.tap(); sleep(6); handleAlerts(1)
            let d = app.debugDescription
            dump("export-\(r)")
            shot("export-\(r)")
            let shown = d.contains("ActivityListView") || d.contains("UIActivityContentView") || app.alerts.count > 0 || d.contains("Sheet,")
                || app.staticTexts.matching(NSPredicate(format: "label CONTAINS '내보낼' OR label CONTAINS '없어요' OR label CONTAINS '없습니다'")).count > 0
            XCTAssertTrue(shown, "'\(r)' 를 누르면 설정만 닫히고 공유 창도 안내도 뜨지 않는다")
            relaunch()
        }
    }
}
