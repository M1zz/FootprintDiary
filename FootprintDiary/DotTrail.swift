//
//  DotTrail.swift
//  FootprintDiary
//
//  새 디자인의 지도 조각. 스위치와 빛깔은 Shared/DotTrailPalette.swift 에 있다.
//
//  지도 위에는 지도, 점, 도장, 지금 선 자리만 둔다. 숫자를 앞세우거나 무엇을 하라고
//  권하는 글 · 단추는 두지 않는다 (사용자 결정, 2026-12-07).
//

import SwiftUI
import MapKit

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
