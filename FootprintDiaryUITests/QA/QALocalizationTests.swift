import XCTest

/// 영어(en-US)로 켜서 주요 화면에 한글 · 번역 키가 남았는지, 화면이 뜨는지 본다.
/// 요소는 문구가 아니라 식별자(SF 심볼 이름) · 자리로 찾는다.
final class QALocalizationTests: QABase {
    var findings: [String] = []

    func scan(_ screen: String) {
        sleep(1)
        let texts = Set(visibleTexts())
        // 사용자가 만든 자료(도장 이름 등)는 따로 표시만 한다
        let userData: Set<String> = ["집"]
        for t in texts {
            if t.range(of: "[가-힣]", options: .regularExpression) != nil {
                let tag = t.split(separator: ",").first.map(String.init).map { userData.contains($0) } ?? false
                findings.append("\(tag ? "DATA" : "HANGUL")\t\(screen)\t\(t)")
            }
            if t.range(of: "^[a-z][a-zA-Z0-9]*([._][a-zA-Z0-9]+)+$", options: .regularExpression) != nil, !t.contains(" ") {
                findings.append("KEY\t\(screen)\t\(t)")
            }
        }
        let s = XCTAttachment(screenshot: app.screenshot()); s.name = "en-\(screen)"; s.lifetime = .keepAlways; add(s)
    }

    func testEnglishScreens() {
        continueAfterFailure = true
        makeApp(lang: "en-US", locale: "en_US").launch()
        handleAlerts(2)
        XCTAssertTrue(stampHereButton.waitForExistence(timeout: 15), "영어로 켜니 본 화면이 뜨지 않는다")
        scan("main")
        // 도장 고르기
        stampHereButton.tap(); sleep(2); scan("stamp-picker")
        let cats = app.buttons.allElementsBoundByIndex.filter { $0.frame.minY > 140 && $0.frame.height > 45 && $0.frame.height < 70 && $0.frame.width > 300 }
        if cats.count > 6 { cats[6].tap(); sleep(1); scan("stamp-category") }
        relaunch()
        // 목록
        app.buttons["list.bullet"].firstMatch.tap(); sleep(3); dump("en-list"); scan("list")
        let seg = app.segmentedControls.firstMatch
        if seg.exists { seg.buttons.element(boundBy: 1).tap(); sleep(1); scan("list-today") } else { XCTFail("영어: 내가 찍은 곳 목록의 갈래별/오늘 칸이 없다") }
        let first = app.buttons.matching(NSPredicate(format: "label CONTAINS ','")).allElementsBoundByIndex.first { $0.frame.minY > 170 }
        if let f = first { f.tap(); sleep(2); scan("stamp-detail"); app.swipeUp(); scan("stamp-detail-2") }
        relaunch()
        // 일지
        app.buttons["book.closed"].firstMatch.tap(); sleep(2); scan("journal")
        let card = app.scrollViews.buttons.firstMatch
        if card.exists { card.tap(); sleep(2); scan("day-detail"); back() }
        let jseg = app.segmentedControls.firstMatch
        if jseg.exists { jseg.buttons.element(boundBy: 1).tap(); sleep(2); scan("calendar") } else { dump("en-journal"); XCTFail("영어: 일지의 목록/달력 칸이 없다") }
        relaunch()
        // 설정
        app.buttons["gearshape"].firstMatch.tap(); sleep(2); scan("settings-1")
        for i in 2...4 { app.swipeUp(); sleep(1); scan("settings-\(i)") }
        relaunch()
        // 설정 안 화면들: 자리로 찾는다(위에서 몇 번째 큰 줄)
        app.buttons["gearshape"].firstMatch.tap(); sleep(2)
        let paywall = app.collectionViews.cells.element(boundBy: 2).buttons.firstMatch
        if paywall.exists { paywall.tap(); sleep(3); scan("paywall"); app.swipeUp(); scan("paywall-2") }
        relaunch()
        app.buttons["gearshape"].firstMatch.tap(); sleep(2)
        let footprints = app.buttons["clock"].exists ? app.buttons["clock"] : app.cells.containing(.image, identifier: "clock").buttons.firstMatch
        if footprints.exists { footprints.tap(); sleep(2); scan("today-footprints") } else { XCTFail("영어: 설정에서 today-footprints 줄을 찾지 못함") }
        relaunch()
        app.buttons["gearshape"].firstMatch.tap(); sleep(2)
        let film = app.cells.containing(.image, identifier: "play.rectangle").buttons.firstMatch
        if film.exists { film.tap(); sleep(3); scan("film") } else { XCTFail("영어: 설정에서 film 줄을 찾지 못함") }
        relaunch()
        app.buttons["gearshape"].firstMatch.tap(); sleep(2)
        let period = app.cells.containing(.image, identifier: "calendar").buttons.firstMatch
        // 줄이 늘어 첫 화면 아래로 밀리면 만들어지지 않는다 — 넘겨서 찾고, 그래도 없으면 실패로 남긴다
        for _ in 0..<3 where !(period.exists && period.isHittable) { app.swipeUp(); sleep(1) }
        if period.exists { period.tap(); sleep(2); scan("period") } else { XCTFail("영어: 설정에서 기간으로 좁혀 보기 줄을 찾지 못함") }

        for f in findings { print("=====L10N \(f)") }
        let real = findings.filter { !$0.hasPrefix("DATA") }
        XCTAssertTrue(real.isEmpty, "영어 화면에 번역 안 된 글 \(real.count)개:\n" + real.joined(separator: "\n"))
    }
}
