import XCTest

/// 스토어가 약속한 핵심 기능과 저장(강제 종료 뒤 유지)을 한국어 화면에서 확인한다.
final class QACoreTests: QABase {

    override func setUp() {
        super.setUp()
        makeApp().launch()
    }

    /// 처음 켠 사람: 시작 → 위치 허용 → 첫 기준점 도장 → 내 지도. 도장이 목록에 남는다.
    func test01_OnboardingFirstStamp() throws {
        handleAlerts(2)
        if stampHereButton.waitForExistence(timeout: 5) {
            throw XCTSkip("이미 온보딩을 지난 상태 — 새로 설치한 뒤에만 의미가 있다")
        }
        goToMain()
        relaunch()
        openList()
        let today = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "년 ")).count
        XCTAssertGreaterThan(today, 0, "온보딩에서 찍은 첫 도장이 '내가 찍은 곳' 에 없다")
    }

    /// 지금 자리에 도장 → 이름 바꾸기 → 강제 종료 뒤에도 남음 → 지우기 → 강제 종료 뒤에도 지워져 있음
    func test02_StampHere_Rename_Persist_Delete() {
        goToMain()
        stampHereButton.tap()
        let kind = pickFirstStamp(categoryIndex: 3) // 자연
        shot("after-pick")
        // 본 화면으로 돌아왔는가
        XCTAssertTrue(stampHereButton.waitForExistence(timeout: 8), "도장을 고른 뒤 지도로 돌아오지 않음")
        let sheetLeft = app.searchFields.firstMatch.exists
        if sheetLeft { dump("stamp-sheet-left"); dismissSheet() }

        openList()
        app.segmentedControls.buttons.element(boundBy: 1).tap(); sleep(1) // 오늘
        let item = listItem(prefix: kind)
        XCTAssertTrue(item.waitForExistence(timeout: 5), "방금 찍은 '\(kind)' 도장이 목록 '오늘' 에 없다")
        item.tap(); sleep(2)

        let unique = "QA\(Int.random(in: 1000...9999))"
        let nameField = app.textFields.element(boundBy: 0)
        XCTAssertTrue(nameField.waitForExistence(timeout: 5), "도장 상세에 이름 칸이 없다")
        nameField.tap(); nameField.typeText(unique)
        back(); sleep(1)
        dismissSheet()

        relaunch()
        openList()
        searchList(unique)
        let renamed = listItem(prefix: unique)
        XCTAssertTrue(renamed.waitForExistence(timeout: 5), "이름을 '\(unique)' 로 바꾼 도장이 다시 켠 뒤 목록에 없다")
        renamed.tap(); sleep(2)

        // 지우기
        app.swipeUp(); sleep(1)
        let del = app.buttons["이 스탬프 지우기"]
        XCTAssertTrue(del.waitForExistence(timeout: 5), "도장 상세에 지우기 버튼이 없다")
        del.tap(); sleep(1)
        let confirm = app.buttons.matching(NSPredicate(format: "label CONTAINS '지우기' OR label CONTAINS '삭제'")).allElementsBoundByIndex.filter { $0.isHittable && $0.label != "이 스탬프 지우기" }
        if let c = confirm.last { c.tap(); sleep(2) }
        dump("after-delete")
        if app.navigationBars.count > 1 { dismissSheet() }

        relaunch()
        openList()
        searchList(unique)
        sleep(1)
        XCTAssertFalse(listItem(prefix: unique).exists, "지운 도장 '\(unique)' 이 다시 켠 뒤에도 목록에 남아 있다")
    }

    /// 지도를 길게 눌러 가볼 곳 도장을 찍으면 목록에 남고, 다시 켜도 그대로다. (끝나면 지운다)
    func test03_LongPressPlaceToVisit() {
        goToMain()
        // 지금 자리와 겹치지 않게 지도 위쪽을 길게 누른다
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.25)).press(forDuration: 1.5)
        let kind = pickFirstStamp(categoryIndex: 6) // 먹을 곳
        XCTAssertTrue(stampHereButton.waitForExistence(timeout: 8), "길게 눌러 도장을 고른 뒤 지도로 돌아오지 않음")
        if app.searchFields.firstMatch.exists { dump("longpress-sheet-left"); dismissSheet() }

        relaunch()
        openList()
        app.segmentedControls.buttons.element(boundBy: 1).tap(); sleep(1)
        let item = listItem(prefix: kind)
        let inToday = item.waitForExistence(timeout: 4)
        if !inToday { app.segmentedControls.buttons.element(boundBy: 0).tap(); sleep(1) }
        dump("list-after-longpress")
        XCTAssertTrue(listItem(prefix: kind).waitForExistence(timeout: 4), "길게 눌러 찍은 가볼 곳 '\(kind)' 이 다시 켠 뒤 목록에 없다")
        listItem(prefix: kind).tap(); sleep(2)
        dump("planned-detail")
        // 치우기
        app.swipeUp(); sleep(1)
        if app.buttons["이 스탬프 지우기"].exists {
            app.buttons["이 스탬프 지우기"].tap(); sleep(1)
            app.buttons.matching(NSPredicate(format: "label CONTAINS '지우기' OR label CONTAINS '삭제'")).allElementsBoundByIndex.filter { $0.isHittable && $0.label != "이 스탬프 지우기" }.last?.tap()
        }
    }

    /// 오늘 일기에 한 줄을 쓰면 강제 종료 뒤에도 남는다. (끝나면 지운다)
    func test04_DiaryPersists() {
        goToMain()
        app.buttons["book.closed"].firstMatch.tap()
        // 목록이면 '오늘' 카드, 달력에 고정돼 있으면 오늘 날짜 칸으로 들어간다
        let df = DateFormatter(); df.locale = Locale(identifier: "ko_KR"); df.dateFormat = "M월 d일"
        let todayLabel = df.string(from: Date())
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '오늘' OR label BEGINSWITH %@", todayLabel)).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 6), "일지에 오늘 카드(또는 오늘 날짜 칸)가 없다")
        card.tap()
        let tv = app.textViews.firstMatch
        XCTAssertTrue(tv.waitForExistence(timeout: 5), "오늘 일기 칸이 없다")
        let unique = "QA일기\(Int.random(in: 1000...9999))"
        tv.tap(); tv.typeText(unique)
        sleep(1)
        back(); sleep(1)
        relaunch()
        app.buttons["book.closed"].firstMatch.tap()
        XCTAssertTrue(card.waitForExistence(timeout: 6))
        let has = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", unique)).firstMatch.waitForExistence(timeout: 3)
        card.tap()
        XCTAssertTrue(tv.waitForExistence(timeout: 5))
        let v = (tv.value as? String) ?? ""
        XCTAssertTrue(v.contains(unique) || has, "일기에 쓴 '\(unique)' 가 다시 켠 뒤 사라졌다 (칸 값: \(v))")
        // 치우기
        tv.tap()
        tv.press(forDuration: 1.2)
        if app.menuItems["전체 선택"].waitForExistence(timeout: 2) { app.menuItems["전체 선택"].tap(); tv.typeText(XCUIKeyboardKey.delete.rawValue) }
        back()
    }

    /// 달력: 날짜마다 그날 걸은 모양을 그리는 달력이 열린다.
    func test05_CalendarOpens() {
        goToMain()
        app.buttons["book.closed"].firstMatch.tap()
        let seg = app.segmentedControls.firstMatch
        if seg.waitForExistence(timeout: 6) { seg.buttons.element(boundBy: 1).tap(); sleep(2) }
        dump("calendar")
        let day = Calendar.current.component(.day, from: Date())
        let found = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "\(day)")).count
        XCTAssertGreaterThan(found, 0, "달력에 오늘 날짜(\(day))가 보이지 않는다")
        shot("calendar")
    }

    /// 설정 · 모아 보기의 기능 화면(발자취 · 나침반 · 영상 · 기간)이 열리고 돌아올 수 있다.
    func test06_FeatureScreensOpen() {
        goToMain()
        for title in ["오늘의 발자취", "개척 나침반", "그려지는 것 보기", "기간으로 좁혀 보기"] {
            app.buttons["gearshape"].firstMatch.tap(); sleep(2)
            let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 5), "설정에 '\(title)' 줄이 없다")
            let before = app.navigationBars.allElementsBoundByIndex.map { $0.identifier }
            row.tap(); sleep(3)
            handleAlerts(1)
            XCTAssertEqual(app.state, .runningForeground, "'\(title)' 를 누르니 앱이 꺼졌다")
            let after = app.navigationBars.allElementsBoundByIndex.map { $0.identifier }
            dump("feature-\(title)")
            XCTAssertNotEqual(before, after, "'\(title)' 를 눌러도 화면이 바뀌지 않았다")
            // 돌아가기
            back()
            if !stampHereButton.isHittable { dismissSheet() }
            if !stampHereButton.isHittable { dismissSheet() }
            XCTAssertTrue(waitHittable(stampHereButton, 6), "'\(title)' 에서 지도로 돌아올 길이 없다")
        }
    }

    /// 기록 방식(빠짐없이 / 배터리 아끼기)과 내 동네 테두리 설정이 강제 종료 뒤에도 남는다. (끝나면 되돌린다)
    func test07_SettingsPersist() {
        goToMain()
        app.buttons["gearshape"].firstMatch.tap(); sleep(2)
        let battery = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '배터리 아끼기'")).firstMatch
        for _ in 0..<4 where !battery.isHittable { app.swipeUp(); sleep(1) }
        XCTAssertTrue(battery.exists, "기록 방식 '배터리 아끼기' 가 없다")
        let wasSelected = battery.isSelected
        battery.tap(); sleep(1)
        handleAlerts(1)
        let border = app.switches["내 동네 테두리"]
        for _ in 0..<3 where !border.isHittable { app.swipeDown(); sleep(1) }
        let borderBefore = border.value as? String
        border.switches.firstMatch.exists ? border.switches.firstMatch.tap() : border.tap()
        sleep(1)
        let borderAfterTap = border.value as? String
        XCTAssertNotEqual(borderBefore, borderAfterTap, "내 동네 테두리 스위치가 눌리지 않는다")
        dump("settings-changed")

        relaunch()
        app.buttons["gearshape"].firstMatch.tap(); sleep(2)
        for _ in 0..<4 where !battery.isHittable { app.swipeUp(); sleep(1) }
        let nowSelected = battery.isSelected
        let fullRecord = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '빠짐없이 기록'")).firstMatch
        XCTAssertNotEqual(nowSelected, wasSelected, "기록 방식을 바꾼 것이 다시 켠 뒤 되돌아갔다")
        for _ in 0..<3 where !border.isHittable { app.swipeDown(); sleep(1) }
        XCTAssertEqual(border.value as? String, borderAfterTap, "내 동네 테두리 설정이 다시 켠 뒤 되돌아갔다")
        // 되돌리기
        border.switches.firstMatch.exists ? border.switches.firstMatch.tap() : border.tap()
        for _ in 0..<4 where !fullRecord.isHittable { app.swipeUp(); sleep(1) }
        if !wasSelected { fullRecord.tap(); sleep(1); handleAlerts(1) }
    }

    /// 일지에서 목록 ↔ 달력을 오갈 수 있어야 한다. 달력으로 바꾼 뒤 다시 열어도 목록으로 돌아갈 길이 있어야 한다.
    func test08_JournalListCalendarToggle() {
        goToMain()
        app.buttons["book.closed"].firstMatch.tap(); sleep(3)
        shot("journal-open")
        let seg = app.segmentedControls.firstMatch
        XCTAssertTrue(seg.waitForExistence(timeout: 3), "일지를 여니 '목록 · 달력' 전환 칸이 없다 — 달력으로 한 번 바꾼 뒤엔 목록으로 돌아갈 수 없다")
        guard seg.exists else { return }
        seg.buttons.element(boundBy: 1).tap(); sleep(2)
        XCTAssertTrue(app.segmentedControls.firstMatch.exists, "달력으로 바꾸자 전환 칸이 사라졌다")
        dismissSheet()
        app.buttons["book.closed"].firstMatch.tap(); sleep(3)
        XCTAssertTrue(app.segmentedControls.firstMatch.exists, "달력으로 바꾼 뒤 다시 연 일지에 전환 칸이 없다")
        app.segmentedControls.firstMatch.buttons.element(boundBy: 0).tap()
    }
}
