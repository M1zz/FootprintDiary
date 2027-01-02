import XCTest

/// QA 시험 공용 도구. 앱 소스를 보지 않고 화면만으로 움직인다.
class QABase: XCTestCase {
    let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
    }

    func makeApp(lang: String = "ko", locale: String = "ko_KR") -> XCUIApplication {
        let a = XCUIApplication()
        a.launchArguments += ["-AppleLanguages", "(\(lang))", "-AppleLocale", locale]
        app = a
        return a
    }

    func dump(_ name: String) {
        print("=====DUMP \(name)=====\n\(app.debugDescription)\n=====END=====")
    }

    func shot(_ name: String) {
        let s = XCTAttachment(screenshot: app.screenshot()); s.name = name; s.lifetime = .keepAlways; add(s)
    }

    /// 시스템 권한 창은 허용 쪽으로 넘긴다.
    func handleAlerts(_ rounds: Int = 3) {
        for _ in 0..<rounds {
            let alert = springboard.alerts.firstMatch
            guard alert.waitForExistence(timeout: 1.0) else { return }
            let pref = ["앱을 사용하는 동안 허용", "Allow While Using App", "항상 허용", "Change to Always Allow", "허용", "Allow", "확인", "OK"]
            var tapped = false
            for p in pref where alert.buttons[p].firstMatch.exists { alert.buttons[p].firstMatch.tap(); tapped = true; break }
            if !tapped { alert.buttons.element(boundBy: alert.buttons.count - 1).tap() }
            sleep(1)
        }
    }

    var mainNav: XCUIElement { app.navigationBars.element(matching: NSPredicate(format: "identifier IN %@", ["내 지도", "My Map"])) }
    var stampHereButton: XCUIElement { app.buttons["seal.fill"].firstMatch }

    /// 처음이면 온보딩(시작 → 위치 허용 → 첫 기준점 도장)을 지나 본 화면까지 간다.
    func goToMain(file: StaticString = #filePath, line: UInt = #line) {
        handleAlerts(2)
        if stampHereButton.waitForExistence(timeout: 6) { return }
        // 온보딩 1: 시작 버튼(맨 아래 큰 버튼)
        let bottom = app.buttons.allElementsBoundByIndex.filter { $0.isHittable && $0.frame.minY > 700 }
        bottom.last?.tap(); sleep(1)
        // 온보딩 2: 위치가 잡혀 버튼이 켜질 때까지
        var put: XCUIElement? = nil
        for _ in 0..<60 {
            handleAlerts(1)
            if let b = app.buttons.allElementsBoundByIndex.first(where: { $0.frame.minY > 700 && $0.isEnabled && $0.isHittable }) { put = b; break }
            sleep(1)
        }
        guard let put else { XCTFail("온보딩: 위치를 잡지 못해 첫 도장 버튼이 켜지지 않음", file: file, line: line); return }
        put.tap(); sleep(1)
        // 도장 고르기: 첫 갈래 → 첫 도장
        app.buttons.allElementsBoundByIndex.first(where: { $0.isHittable && $0.frame.minY > 140 && $0.frame.height < 70 && $0.frame.width > 300 })?.tap(); sleep(1)
        app.buttons.allElementsBoundByIndex.first(where: { $0.isHittable && $0.frame.minY > 140 && $0.frame.height > 80 })?.tap(); sleep(2)
        // 온보딩 3: 내 지도 열기
        app.buttons.allElementsBoundByIndex.filter { $0.isHittable && $0.frame.minY > 700 }.last?.tap()
        handleAlerts(3)
        XCTAssertTrue(stampHereButton.waitForExistence(timeout: 10), "온보딩 뒤 본 화면에 닿지 못함", file: file, line: line)
    }

    func relaunch() {
        app.terminate()
        app.launch()
        handleAlerts(2)
        XCTAssertTrue(stampHereButton.waitForExistence(timeout: 15), "다시 켠 뒤 본 화면이 뜨지 않음")
    }

    /// 시트를 닫는다: 닫기/완료 버튼이 있으면 누르고, 없으면 위에서 아래로 끌어내린다.
    func dismissSheet() {
        for l in ["닫기", "완료", "Close", "Done"] {
            let b = app.navigationBars.buttons[l].firstMatch
            if b.exists && b.isHittable { b.tap(); sleep(1); return }
        }
        // 제목 줄이 아니라 시트 손잡이를 잡는다(손잡이가 요소로 안 잡히면 시트 제목 줄 바로 위)
        let grabber = app.buttons.matching(NSPredicate(format: "label IN %@", ["시트 손잡이", "Sheet Grabber"])).firstMatch
        let bar = app.navigationBars.allElementsBoundByIndex.last
        let y: CGFloat = grabber.exists ? grabber.frame.midY : (bar.map { max($0.frame.minY - 4, 64) } ?? 102)
        let top = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: app.frame.midX, dy: y))
        top.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)))
        sleep(1)
    }

    func back() {
        let b = app.navigationBars.buttons["BackButton"].firstMatch
        if b.exists && b.isHittable { b.tap(); sleep(1) }
    }

    /// 도장 고르는 시트에서 갈래(index) 를 열고 첫 도장을 누른다. 고른 도장 이름을 돌려준다.
    func pickFirstStamp(categoryIndex: Int) -> String {
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: 8) || app.navigationBars.element(boundBy: 1).exists, "도장 고르는 화면이 뜨지 않음")
        sleep(1)
        let cats = app.buttons.allElementsBoundByIndex.filter { $0.frame.minY > 140 && $0.frame.height > 45 && $0.frame.height < 70 && $0.frame.width > 300 }
        XCTAssertGreaterThan(cats.count, categoryIndex, "도장 갈래 목록이 비었음")
        cats[categoryIndex].tap(); sleep(1)
        let cells = app.buttons.allElementsBoundByIndex.filter { $0.isHittable && $0.frame.minY > 140 && $0.frame.height > 80 && $0.frame.width < 120 }
        XCTAssertFalse(cells.isEmpty, "갈래 안에 도장이 없음")
        let name = cells[0].label
        cells[0].tap(); sleep(2)
        return name
    }

    func openList() {
        app.buttons["list.bullet"].firstMatch.tap()
        XCTAssertTrue(app.segmentedControls.firstMatch.waitForExistence(timeout: 6), "내가 찍은 곳 목록이 열리지 않음")
    }

    func listItem(prefix: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix + ",")).firstMatch
    }

    /// 목록 검색칸으로 찾는다(목록이 길어도 화면 밖에 묻히지 않게).
    func searchList(_ text: String) {
        let f = app.searchFields.firstMatch
        if f.waitForExistence(timeout: 3) { f.tap(); f.typeText(text); sleep(1) }
    }

    /// 지금 화면에 보이는 모든 글(라벨 · 값 · 빈칸 안내)을 한 번 찍은 화면 계층에서 모은다.
    func visibleTexts() -> [String] {
        let d = app.debugDescription
        var out: [String] = []
        for key in ["label: '", "placeholderValue: '"] {
            var rest = Substring(d)
            while let r = rest.range(of: key) {
                rest = rest[r.upperBound...]
                if let end = rest.range(of: "'") { out.append(String(rest[..<end.lowerBound])); rest = rest[end.upperBound...] }
            }
        }
        return out
    }

    @discardableResult
    func waitHittable(_ e: XCUIElement, _ t: TimeInterval = 10) -> Bool {
        let end = Date().addingTimeInterval(t)
        while Date() < end { if e.exists && e.isHittable { return true }; handleAlerts(1); usleep(300_000) }
        return false
    }
}
