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
//  - 회청: 석 달 넘게 다시 밟지 않은 길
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
    static let ink = UIColor(named: "DotInk") ?? .label
    static let sub = UIColor(named: "DotSub") ?? .secondaryLabel
    /// 처음 걸은 길의 점. 글자로 쓸 때는 `newText`.
    static let new = UIColor(named: "DotNew") ?? .systemGreen
    static let newText = UIColor(named: "DotNewText") ?? .systemGreen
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

// MARK: - 아래 판

/// 지도 아래 판 — 이 앱의 답 하나("오늘 처음 걸은 길")를 크게, 그리고 손으로 하는 일 하나(도장).
struct DotTrailPanel: View {
    let todayMeters: CLLocationDistance
    let atlasMeters: CLLocationDistance
    let onStamp: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Text("오늘 처음 걸은 길")
                    .font(.footnote)
                    .foregroundStyle(Color(DotTrail.sub))
                Text(DayTimeline.distanceText(todayMeters))
                    .font(.system(.largeTitle, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(Color(DotTrail.newText))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text("지금까지 그린 길 \(Text(DayTimeline.distanceText(atlasMeters)).fontWeight(.semibold).foregroundColor(Color(DotTrail.again)))")
                    .font(.subheadline)
                    .foregroundStyle(Color(DotTrail.sub))
            }
            .accessibilityElement(children: .combine)

            Button(action: onStamp) {
                Text("여기에 도장 찍기")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color(DotTrail.paper))
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(Color(DotTrail.ink), in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 14)
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(DotTrail.paper).ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color(DotTrail.faded))
                .frame(height: 1)
        }
    }
}

// MARK: - 나침반 답 한 줄

/// "↑ 북쪽이 비었어요" — 개척 나침반이 가리키는 방위를 지도 위에 한 줄로. 누르면 나침반이 열린다.
struct DotTrailCompassChip: View {
    /// 가장 덜 뻗은 방위. nil 이면 답 없이 나침반으로 가는 길만 둔다 (Pro 가 아닐 때).
    let sector: CompassSector?
    let action: () -> Void

    /// 북부터 시계 방향으로 여덟 방위의 화살표
    private static let arrows = [
        "arrow.up", "arrow.up.right", "arrow.right", "arrow.down.right",
        "arrow.down", "arrow.down.left", "arrow.left", "arrow.up.left",
    ]

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let sector {
                    Image(systemName: Self.arrows[sector.index % Self.arrows.count])
                    Text("\(sector.name)쪽이 비었어요")
                } else {
                    Image(systemName: AtlasDestination.compass.symbol)
                    Text(AtlasDestination.compass.title)
                }
            }
            .font(.footnote.weight(.bold))
            .foregroundStyle(Color(DotTrail.ink))
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Color(DotTrail.paper), in: Capsule())
            .overlay(Capsule().strokeBorder(Color(DotTrail.ink), lineWidth: 1.5))
            // 보이는 알약은 작아도 누르는 자리는 넉넉하게
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(AtlasDestination.compass.title)
    }
}
