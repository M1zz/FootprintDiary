import XCTest

/// 한 번 깨졌던 길. 저장소를 메모리에만 두는 `-demoSeed` 로 켜서 진짜 기록을 건드리지 않는다.
final class RegressionTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
    }

    private func launch(_ extra: [String]) {
        app = XCUIApplication()
        app.launchArguments += ["-demoSeed", "-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"] + extra
        app.launch()
        let alert = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        if alert.waitForExistence(timeout: 4) { alert.buttons["앱을 사용하는 동안 허용"].firstMatch.exists
            ? alert.buttons["앱을 사용하는 동안 허용"].firstMatch.tap() : alert.buttons.element(boundBy: 1).tap() }
    }

    /// 달력으로 보는 중에도 목록으로 돌아갈 칸이 있어야 한다.
    func testCalendarKeepsTheLayoutSwitch() {
        launch(["-demoScreen", "diary", "-footprint.diaryLayout", "달력"])
        XCTAssertTrue(app.buttons["이전 달"].waitForExistence(timeout: 15), "달력이 열려야 한다")
        XCTAssertTrue(app.segmentedControls.buttons["목록"].isHittable, "달력에서 목록으로 돌아갈 칸이 없다")
    }

    /// 내보내기를 누르면 공유 시트가 뜨고, 그대로 남는다.
    func testExportOpensTheShareSheet() {
        launch(["-demoScreen", "empty"])
        let settings = app.buttons["gearshape"].firstMatch
        XCTAssertTrue(settings.waitForExistence(timeout: 15))
        for title in ["GPX로 내보내기", "CSV로 내보내기"] {
            settings.tap()
            let row = app.buttons[title].firstMatch
            for _ in 0..<12 where !(row.exists && row.isHittable) { app.swipeUp() }
            row.tap()
            let share = app.otherElements["ActivityListView"].firstMatch
            XCTAssertTrue(share.waitForExistence(timeout: 15), "'\(title)' 를 눌러도 공유 시트가 안 뜬다")
            // 잠깐 떴다가 설정과 함께 닫히던 버그라, 떠 있는 채로 남는지까지 본다.
            sleep(5)
            XCTAssertTrue(share.exists, "'\(title)' 의 공유 시트가 떴다가 저절로 닫힌다")
            app.terminate()
            app.launch()
            XCTAssertTrue(settings.waitForExistence(timeout: 15))
        }
    }

    /// 내보낸 파일 이름의 날짜는 그 사람이 있는 곳의 오늘이다. 세계 표준시와 날짜가 다른 시간대로 켜서 본다.
    func testExportFileIsNamedAfterTheLocalDay() {
        let utcHour = Calendar(identifier: .iso8601).dateComponents(in: .gmt, from: .now).hour!
        let zone = utcHour >= 10 ? "Pacific/Kiritimati" : "Pacific/Pago_Pago"   // +14 · -11
        app = XCUIApplication()
        app.launchEnvironment["TZ"] = zone
        app.launchArguments += ["-demoSeed", "-demoScreen", "empty", "-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"]
        app.launch()
        let settings = app.buttons["gearshape"].firstMatch
        XCTAssertTrue(settings.waitForExistence(timeout: 15))
        settings.tap()
        let row = app.buttons["CSV로 내보내기"].firstMatch
        for _ in 0..<12 where !(row.exists && row.isHittable) { app.swipeUp() }
        row.tap()
        XCTAssertTrue(app.otherElements["ActivityListView"].firstMatch.waitForExistence(timeout: 15))
        let day = Date.now.formatted(Date.ISO8601FormatStyle(timeZone: TimeZone(identifier: zone)!).year().month().day())
        let named = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "FootprintDiary-\(day)")).firstMatch
        XCTAssertTrue(named.waitForExistence(timeout: 10), "파일 이름이 오늘(\(day), \(zone))이 아니다")
    }

    /// 오늘 목록의 시각은 영어에서도 한 줄이다.
    func testTodayTimesStayOnOneLine() {
        for (lang, locale, today) in [("en-US", "en_US", "Today"), ("ko", "ko_KR", "오늘")] {
            app = XCUIApplication()
            app.launchArguments += ["-demoSeed", "-demoScreen", "today", "-AppleLanguages", "(\(lang))", "-AppleLocale", locale]
            app.launch()
            let tab = app.segmentedControls.buttons[today]
            XCTAssertTrue(tab.waitForExistence(timeout: 20))
            tab.tap(); sleep(1)
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = "today-\(lang)"; shot.lifetime = .keepAlways
            add(shot)
            let times = app.staticTexts.matching(NSPredicate(format: "label MATCHES '.*[0-9]:[0-9]{2}.*'")).allElementsBoundByIndex
            XCTAssertGreaterThanOrEqual(times.count, 2, "오늘 찍은 자리의 시각이 없다")
            for time in times { XCTAssertLessThan(time.frame.height, 30, "'\(time.label)' 이 두 줄로 꺾인다") }
            app.terminate()
        }
    }

    /// 걸은 길이 하나도 없어도, 지금 선 자리에서 먼 곳은 '가볼 곳' 으로 묻는다.
    func testFarPlaceIsPlannedEvenBeforeTheFirstWalk() {
        launch(["-demoScreen", "empty"])
        XCTAssertTrue(app.buttons["seal.fill"].firstMatch.waitForExistence(timeout: 15))
        sleep(3)
        for _ in 0..<3 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.65))
                .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)))
            sleep(1)
        }
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)).press(forDuration: 1.5)
        XCTAssertTrue(app.navigationBars["저기에 무엇이 있나요?"].waitForExistence(timeout: 8),
                      "먼 자리인데 이미 다녀온 자리로 본다")
    }

    /// '지도를 길게 누르면' 안내 바로 위를 길게 눌러도 도장 고르는 화면이 뜬다. (안내가 누름을 삼켰다)
    func testLongPressOnTheHintReachesTheMap() {
        launch(["-demoScreen", "empty"])
        let hint = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '길게 누르면'")).firstMatch
        XCTAssertTrue(hint.waitForExistence(timeout: 15), "빈 지도에 안내가 없다")
        hint.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 1)
        let picker = app.navigationBars.matching(NSPredicate(format: "identifier ENDSWITH '무엇이 있나요?'")).firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: 8), "안내 위를 길게 누르니 아무 일도 없다")
    }
}
