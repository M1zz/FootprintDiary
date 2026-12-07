//
//  DotTrailPalette.swift
//  FootprintDiary
//
//  새 디자인 "초록은 처음, 파랑은 다시"의 스위치와 빛깔.
//
//  설정 ▸ 앞으로 만들 기능 ▸ 새 디자인(`design.new`)을 켰을 때만 쓰인다. 꺼 두면 앱은
//  지금 그대로(오늘은 주묵, 지난 걸음은 남빛, 붉은 도장)다.
//
//  빛깔이 묻는 것이 '오늘인가'에서 '처음인가'로 바뀐다.
//  - 초록: 오늘 처음 걸은 길 (WalkNovelty 가 "+252m" 를 셀 때와 같은 판정)
//  - 파랑: 걸어 본 길, 그리고 도장
//  - 옅은 파랑: 석 달 넘게 다시 밟지 않은 길 (회색을 쓰지 않는다)
//
//  InkStyle · DotPalette 가 이 스위치를 보고 붉은 인주와 주묵을 파랑으로 바꿔 내주므로
//  Shared 에 둔다. 위젯은 이 스위치를 볼 수 없어(제 설정 창고가 따로다) 옛 빛깔 그대로다.
//
//  빛깔 값은 앱의 Assets.xcassets/DotTrail colorset 에 있다 (밝게 · 어둡게 · 고대비 넷).
//  점 · 도장에 쓰는 맑은 빛과 글자에 쓰는 짙은 빛(대비 4.5:1 이상)을 따로 둔다.
//

import UIKit

enum DotTrail {

    /// 새 디자인이 켜져 있는지. 열쇠는 LeeoKit 의 `LeeoPreview.key("design.new")` 와 같다.
    static var isOn: Bool { UserDefaults.standard.bool(forKey: "leeo.preview.design.new") }

    static let paper = UIColor(named: "DotPaper") ?? .systemBackground
    /// 처음 걸은 길의 점
    static let new = UIColor(named: "DotNew") ?? .systemGreen
    /// 걸어 본 길의 점, 도장
    static let again = UIColor(named: "DotAgain") ?? .systemBlue
    /// 석 달 넘게 안 밟은 길의 점
    static let faded = UIColor(named: "DotFaded") ?? .systemGray3
    /// 글자로 쓰는 초록 · 파랑
    static let newText = UIColor(named: "DotNewText") ?? .systemGreen
    static let againText = UIColor(named: "DotAgainText") ?? .systemBlue

    /// 새 디자인에서 물 · 산처럼 종이에 깔리는 옅은 빛. 미색 종이에 맞춘 흙빛 대신 흰 종이에 맞는 맑은 빛을 준다.
    static func clear(_ traits: UITraitCollection, light: UInt32, dark: UInt32) -> UIColor {
        let hex = traits.userInterfaceStyle == .dark ? dark : light
        return UIColor(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }

    /// 점 그리개가 쓸 세 빛깔. 그리는 중에는 화면 설정을 물어볼 수 없어 만들 때 뽑아 둔다.
    struct DotColors {
        let new: CGColor
        let again: CGColor
        let faded: CGColor

        init(traits: UITraitCollection) {
            new = DotTrail.new.resolvedColor(with: traits).cgColor
            again = DotTrail.again.resolvedColor(with: traits).cgColor
            faded = DotTrail.faded.resolvedColor(with: traits).cgColor
        }
    }
}
