//
//  DotTrail.swift
//  FootprintDiary
//
//  새 디자인 "초록은 처음, 파랑은 다시" — 지도 화면에 쓰는 빛깔과 조각들.
//
//  설정 ▸ 앞으로 만들 기능 ▸ 새 디자인(`design.new`)을 켰을 때만 보인다. 꺼 두면 지도는
//  지금 그대로(오늘은 주묵, 지난 걸음은 남빛, 붉은 도장)다.
//
//  빛깔이 묻는 것이 '오늘인가'에서 '처음인가'로 바뀐다.
//  - 초록: 오늘 처음 걸은 길 (WalkNovelty 가 "+252m" 를 셀 때와 같은 판정)
//  - 파랑: 걸어 본 길, 그리고 도장
//  - 옅은 파랑: 석 달 넘게 다시 밟지 않은 길 (회색을 쓰지 않는다)
//
//  지도 위에는 지도, 점, 도장, 지금 선 자리, 오른쪽 위 메뉴만 둔다. 숫자를 앞세우거나
//  무엇을 하라고 권하는 글 · 단추는 두지 않는다 (사용자 결정, 2026-12-07).
//
//  빛깔 값은 Assets.xcassets/DotTrail 의 colorset 에 있다 (밝게 · 어둡게 · 고대비 넷).
//

import SwiftUI
import MapKit
import LeeoKit

enum DotTrail {

    /// 새 디자인이 켜져 있는지. SwiftUI 밖(MapKit 표지)에서 읽을 때 쓴다.
    static var isOn: Bool { LeeoPreview.isOn("design.new") }

    static let paper = UIColor(named: "DotPaper") ?? .systemBackground
    /// 처음 걸은 길의 점
    static let new = UIColor(named: "DotNew") ?? .systemGreen
    static let again = UIColor(named: "DotAgain") ?? .systemBlue
    static let faded = UIColor(named: "DotFaded") ?? .systemGray3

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

// MARK: - 지금 선 자리

/// 파란 고리 안 초록 점. 오늘 걷고 있는 길의 끝이 여기다.
final class DotTrailUserLocationView: MKAnnotationView {
    static let reuseIdentifier = "dotTrailUser"

    private let ring = UIView()
    private let core = UIView()

    override init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        let side: CGFloat = 24, inner: CGFloat = 12
        frame = CGRect(x: 0, y: 0, width: side, height: side)
        ring.frame = bounds
        ring.backgroundColor = DotTrail.again
        ring.layer.cornerRadius = side / 2
        core.frame = CGRect(x: (side - inner) / 2, y: (side - inner) / 2, width: inner, height: inner)
        core.backgroundColor = DotTrail.new
        core.layer.cornerRadius = inner / 2
        ring.isUserInteractionEnabled = false
        core.isUserInteractionEnabled = false
        addSubview(ring)
        addSubview(core)
        canShowCallout = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:)는 쓰지 않는다")
    }
}
