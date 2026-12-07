//
//  AtlasStampAnnotation.swift
//  FootprintDiary
//
//  지도에 찍는 낙관(스탬프)을 지도 위에 얹는 部分.
//
//  지도 본체(AtlasMap.swift)와 나누어 둔다. 스탬프는 지도가 없어도 뜻이 서는 물건이고,
//  지도는 스탬프가 하나도 없어도 제 몫을 한다. 한 파일에 두면 도장 모양 하나 고치려고
//  지도 그리는 코드를 통째로 열어야 한다.
//

import SwiftUI
import MapKit
import SwiftData

// MARK: - 스탬프

/// 지도에 찍힌 스탬프 하나
final class StampAnnotation: NSObject, MKAnnotation {
    let id: PersistentIdentifier
    let kind: StampKind
    /// 카메라로 찍어 넣은 심볼 (없으면 nil). 있으면 종류 그림 대신 이것이 찍힌다.
    let sticker: UIImage?
    /// 그 심볼의 크기(바이트). 심볼이 바뀌었는지 값싸게 견주는 데만 쓴다.
    let stickerBytes: Int
    /// 내가 붙인 이름 (없으면 빈 글). 도장 아래에 적힌다.
    let placeName: String
    /// 아직 가보지 않은 자리인지. 참이면 찍힌 것이 아니라 그려 둔 것처럼 선다.
    let isUnvisited: Bool
    /// 끌어서 옮길 수 있어야 하므로 MKAnnotation 규약대로 쓰기 가능해야 한다
    @objc dynamic var coordinate: CLLocationCoordinate2D
    var title: String? { placeName.isEmpty ? kind.title : placeName }

    init(stamp: MapStamp) {
        // 모델이 지워져도 지도가 흔들리지 않도록 값을 복사해 둔다
        self.id = stamp.persistentModelID
        self.kind = stamp.kind
        // 알맹이만 잘라 낸 것을 들고 있는다 — 빈 자리까지 도장으로 세면 작아 보인다
        self.sticker = stamp.sticker.flatMap(StickerMaker.displayImage(from:))
        self.stickerBytes = stamp.sticker?.count ?? 0
        self.placeName = stamp.placeName
        self.isUnvisited = stamp.isUnvisited
        self.coordinate = stamp.coordinate
    }
}

/// 지도에 선 스티커를 얼마나 크게 볼지. 설정의 '지도에 보이기'에서 고른다.
///
/// 스티커는 내가 찍은 간판이라 알아볼 수 있어야 쓸모가 있다. 도장과 넓이를 맞춘 크기(작게)는
/// 지도의 균형은 좋지만 간판 글씨가 읽히지 않는다는 말이 있어, 기본을 한 칸 키웠다.
/// 갈래 도장은 그대로 둔다 — 자리의 표시는 늘 같은 크기여야 한다.
enum StickerSize: String, CaseIterable, Identifiable {
    case small, medium, large

    static let storageKey = "map.stickerSize"
    static let standard: StickerSize = .medium

    /// 지금 고른 크기. 지도가 새 스티커를 그릴 때 읽는다.
    static var current: StickerSize {
        UserDefaults.standard.string(forKey: storageKey).flatMap(StickerSize.init) ?? standard
    }

    var id: String { rawValue }

    /// 도장과 넓이가 같은 크기에 곱하는 배수
    var factor: CGFloat {
        switch self {
        case .small: return 1
        case .medium: return 1.5
        case .large: return 2.2
        }
    }

    var title: String {
        switch self {
        case .small: return String(localized: "작게")
        case .medium: return String(localized: "중간")
        case .large: return String(localized: "크게")
        }
    }
}

/// 낙관처럼 보이는 도장 그림. SF Symbol을 붉은 인장 안에 새긴다.
enum StampSeal {
    /// 지도에 서는 갈래 도장의 크기이자, 스티커가 설 자리의 넓이 기준.
    ///
    /// 한때 심볼만 44로 키웠다가 되돌렸다. 심볼이 또렷하게는 보였지만, 지도 위에서
    /// 그 자리만 유독 크게 서서 '더 중요한 자리'처럼 읽혔다. 이 지도에서 자리의
    /// 무게는 다 같다 — 무엇을 찍었느냐로 크기가 갈리면, 심볼을 넣은 자리와 넣지
    /// 않은 자리가 다른 등급의 것처럼 보인다.
    static let size = CGSize(width: 30, height: 30)

    /// 스티커가 한쪽으로 길어질 수 있는 끝. 이보다 길면 지도에 걸린 현수막처럼 보여,
    /// 넓이가 같아도 자리 하나보다 커진다.
    static let maxStickerSide: CGFloat = 48

    /// 확대했을 때 스티커가 커질 수 있는 끝. 골목까지 들어가면 세 배(한 변 90pt 남짓)가 된다.
    static let maxStickerScale: CGFloat = 3
    /// 이보다 넓게 보는 동안(화면 1pt가 이만큼의 m)은 제 크기 그대로다. 동네를 한눈에 보는 배율이다.
    static let stickerRestMetersPerPoint: Double = 3

    /// 지금 배율에서 스티커를 키울 배수.
    ///
    /// 도장(갈래 낙관)은 자리의 표시라 늘 같은 크기로 두지만, 스티커는 내가 찍은 그림이라
    /// 가까이 들어가면 그림이 보여야 한다. 확대한 만큼 그대로 키우면 골목 하나를 덮으므로
    /// 제곱근으로 무디게 따라간다 — 네 배 확대하면 두 배 커진다. 축소할 때는 줄이지 않는다.
    static func stickerScale(metersPerPoint: Double) -> CGFloat {
        guard metersPerPoint > 0 else { return 1 }
        let scale = (stickerRestMetersPerPoint / metersPerPoint).squareRoot()
        return CGFloat(min(Double(maxStickerScale), max(1, scale)))
    }

    private static var cache: [String: UIImage] = [:]

    /// 카메라로 찍은 스티커를 도장 자리에 앉힌다.
    ///
    /// 종이도 테두리도 깔지 않는다. 배경이 이미 지워져 있고 흰 테두리를 두르고
    /// 나온 그림이라(StickerMaker), 그대로 얹으면 지도에 붙여 놓은 것처럼 선다.
    /// 네모 종이를 한 겹 깔면 도리어 지도에 창문이 뚫린 것처럼 보인다.
    ///
    /// 그림자만 옅게 깐다. 흰 테두리가 밝은 종이 위에서는 배경과 붙어 보이는데,
    /// 그림자 한 겹이면 떠 있는 것으로 갈린다.
    ///
    /// 갈무리하지 않는다: 스티커는 스탬프마다 다르고, 갈래처럼 몇 백 개를 돌려쓰는
    /// 물건이 아니다. (알맹이를 잘라 내는 셈은 StickerMaker가 갈무리해 둔다)
    ///
    /// - Parameter unvisited: 아직 가보지 않은 자리면 옅게 얹는다. 간판은 그 자리에
    ///   가야 찍을 수 있는 것이라 실제로는 거의 없지만, 찍어 둔 자리를 나중에 지도
    ///   위에서 '가볼 곳'으로 옮겨 놓는 길이 있어 여기서도 갈라 둔다.
    ///
    /// - Parameter magnified: 이만큼 키워 그린다. 지도를 확대하면 스티커가 따라 커지는데,
    ///   작게 그린 것을 늘리면 흐려지므로 가장 크게 설 때의 크기로 미리 그려 둔다.
    static func image(sticker: UIImage, unvisited: Bool = false, magnified: CGFloat = 1) -> UIImage {
        let base = sealSize(for: sticker.size)
        let drawn = CGSize(width: base.width * magnified, height: base.height * magnified)
        // 그림자가 판 밖으로 잘리지 않게 둘레에 한 겹 여유를 둔다
        let pad: CGFloat = 3 * magnified
        let canvas = CGSize(width: drawn.width + pad * 2, height: drawn.height + pad * 2)

        let format = UIGraphicsImageRendererFormat()
        format.opaque = false
        return UIGraphicsImageRenderer(size: canvas, format: format).image { ctx in
            ctx.cgContext.setShadow(offset: CGSize(width: 0, height: 0.5 * magnified),
                                    blur: 1.5 * magnified,
                                    color: UIColor.black.withAlphaComponent(0.28).cgColor)
            if unvisited { ctx.cgContext.setAlpha(Self.unvisitedAlpha) }
            sticker.draw(in: CGRect(origin: CGPoint(x: pad, y: pad), size: drawn))
        }
    }

    /// 가보지 않은 자리를 얼마나 옅게 둘지.
    ///
    /// 반쯤이다. 더 지우면 백지 위에서 있는지 없는지 모를 만큼 사라져 정작 '가볼 곳'을
    /// 찾을 수 없고, 더 짙게 두면 다녀온 자리와 한눈에 갈리지 않는다.
    static let unvisitedAlpha: CGFloat = 0.5

    /// 스티커가 설 자리의 크기. 갈래 도장과 '넓이'가 같아지도록 비를 지켜 늘린다.
    ///
    /// 30×30 네모에 맞춰 넣지 않는 까닭은 간판이 대개 옆으로 길기 때문이다. 셋 대 하나짜리
    /// 간판을 정사각에 맞춰 넣으면 30×10이 되어, 옆에 선 꽉 찬 붉은 네모보다 한참 작아
    /// 보인다. 같은 크기로 세웠는데 눈에는 작게 보이는 것이다 — 눈이 세는 것은 한 변이
    /// 아니라 먹이 앉은 넓이다.
    ///
    /// 그래서 한 변이 아니라 넓이를 맞춘다. 비가 r일 때 √r을 곱하고 나누면 넓이는 그대로
    /// 30×30이고, 셋 대 하나짜리 간판은 52×17로 선다. 자리의 무게는 같은 채로 간판만
    /// 읽을 만해진다.
    static func sealSize(for source: CGSize) -> CGSize {
        guard source.width > 0, source.height > 0 else { return size }
        let ratio = (source.width / source.height).squareRoot()
        var width = size.width * ratio
        var height = size.height / ratio
        if width > maxStickerSide {
            height *= maxStickerSide / width
            width = maxStickerSide
        }
        if height > maxStickerSide {
            width *= maxStickerSide / height
            height = maxStickerSide
        }
        return CGSize(width: width, height: height)
    }

    /// 갈래 도장 하나.
    ///
    /// - Parameter unvisited: 아직 가보지 않은 자리면 채우지 않고 윤곽선만 긋는다.
    ///
    /// 찍은 것과 그려 둔 것을 크기가 아니라 '채웠는가'로 가른다. 도장은 눌러야 찍히는
    /// 물건이라, 속이 꽉 찬 붉은 네모는 그 자리에 내가 섰다는 뜻이 된다. 아직 안 가본
    /// 자리는 속을 비우고 테두리를 점선으로 끊어, 종이에 연필로 동그라미 쳐 둔 것처럼
    /// 보이게 한다 — 아직 못 박지 않은 자리라는 것이 모양 하나로 읽힌다.
    ///
    /// 크기는 건드리지 않는다. 이 지도에서 자리의 무게는 다 같고, 작게 그리면
    /// '덜 중요한 곳'으로 읽혀 정작 가려던 곳이 눈에서 밀려난다.
    ///
    /// - Parameter dotTrail: 새 디자인으로 찍을 때 넘기는 화면 설정. 붉은 둥근 네모 대신
    ///   파란 동그라미에 종이빛 그림, 가볼 곳은 파란 점선 동그라미가 된다. (DotTrail.swift)
    static func image(for kind: StampKind, unvisited: Bool = false, dotTrail: UITraitCollection? = nil) -> UIImage {
        if let dotTrail { return dotTrailImage(for: kind, unvisited: unvisited, traits: dotTrail) }
        let key = unvisited ? "\(kind.id)|plan" : kind.id
        if let cached = cache[key] { return cached }

        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { _ in
            let rect = CGRect(origin: .zero, size: size)
            // 옛 도장처럼 모서리가 둥근 네모로 찍는다
            let seal = UIBezierPath(roundedRect: rect.insetBy(dx: 1, dy: 1), cornerRadius: 8)

            if unvisited {
                // 속은 종이빛으로 옅게만 깐다. 아주 비워 두면 걸음 점 위에 겹쳤을 때
                // 그림이 점과 뒤엉켜 무슨 갈래인지 읽을 수 없다.
                InkStyle.paper.withAlphaComponent(0.72).setFill()
                seal.fill()
                InkStyle.sealRed.withAlphaComponent(0.85).setStroke()
                seal.lineWidth = 1.5
                seal.setLineDash([3, 2.5], count: 2, phase: 0)
                seal.stroke()
            } else {
                InkStyle.sealRed.setFill()
                seal.fill()
                UIColor.white.withAlphaComponent(0.9).setStroke()
                seal.lineWidth = 1.5
                seal.stroke()
            }

            let configuration = UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
            let tint = unvisited ? InkStyle.sealRed.withAlphaComponent(0.85) : .white
            if let glyph = UIImage(systemName: kind.symbolName, withConfiguration: configuration)?
                .withTintColor(tint, renderingMode: .alwaysOriginal) {
                glyph.draw(in: CGRect(
                    x: (size.width - glyph.size.width) / 2,
                    y: (size.height - glyph.size.height) / 2,
                    width: glyph.size.width,
                    height: glyph.size.height
                ))
            }
        }
        cache[key] = image
        return image
    }

    /// 새 디자인의 도장. 크기는 지금 도장과 같다 — 자리의 무게는 바뀌지 않는다.
    private static func dotTrailImage(for kind: StampKind, unvisited: Bool, traits: UITraitCollection) -> UIImage {
        let dark = traits.userInterfaceStyle == .dark
        let high = traits.accessibilityContrast == .high
        let key = "\(kind.id)|dot|\(dark ? "d" : "l")\(high ? "h" : "")\(unvisited ? "|plan" : "")"
        if let cached = cache[key] { return cached }

        let blue = DotTrail.again.resolvedColor(with: traits)
        let paper = DotTrail.paper.resolvedColor(with: traits)

        let image = UIGraphicsImageRenderer(size: size).image { _ in
            let circle = UIBezierPath(ovalIn: CGRect(origin: .zero, size: size).insetBy(dx: 1.5, dy: 1.5))
            circle.lineWidth = 1.5
            if unvisited {
                // 아직 안 찍힌 칸 — 속은 종이, 테두리는 점선
                paper.setFill()
                circle.fill()
                blue.setStroke()
                circle.setLineDash([3, 2.5], count: 2, phase: 0)
                circle.stroke()
            } else {
                blue.setFill()
                circle.fill()
                // 파란 걸음 점 위에 겹쳐도 도장의 가장자리가 읽히게 종이빛 테를 두른다
                paper.setStroke()
                circle.stroke()
            }

            let configuration = UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold)
            if let glyph = UIImage(systemName: kind.symbolName, withConfiguration: configuration)?
                .withTintColor(unvisited ? blue : paper, renderingMode: .alwaysOriginal) {
                glyph.draw(in: CGRect(
                    x: (size.width - glyph.size.width) / 2,
                    y: (size.height - glyph.size.height) / 2,
                    width: glyph.size.width,
                    height: glyph.size.height
                ))
            }
        }
        cache[key] = image
        return image
    }
}

final class StampAnnotationView: MKAnnotationView {
    static let reuseIdentifier = "stamp"
    /// 내 위치(.max)보다 낮게 둔다
    static let stampPriority = MKAnnotationViewZPriority(rawValue: 200)

    /// 이름을 붙인 스탬프만 도장 아래에 이름을 단다.
    /// 종류 이름까지 모두 달면 백지 지도가 글씨로 덮인다 — 내가 부르는 이름만 남긴다.
    private let nameLabel = StampNameLabel()
    /// 스티커는 지도 배율을 따라 커지므로 image 대신 이 판에 크게 그려 두고 판의 크기만 바꾼다
    private let stickerView = UIImageView()
    /// 배율이 1일 때 스티커가 서는 크기. 스티커가 아니면 0이다.
    private var stickerBaseSize: CGSize = .zero

    /// 스티커를 얼마나 크게 세울지. 바뀌면 그 크기로 다시 그린다 — 늘려 쓰면 흐려진다.
    var stickerSize: StickerSize = .current {
        didSet {
            guard stickerSize != oldValue else { return }
            renderSticker()
            applyStickerSize()
        }
    }

    /// 확대했을 때 스티커를 키우는 배수. 지도가 정해 준다(`StampSeal.stickerScale`).
    var stickerScale: CGFloat = 1 {
        didSet {
            guard stickerScale != oldValue else { return }
            applyStickerSize()
        }
    }

    override init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        nameLabel.isUserInteractionEnabled = false
        stickerView.isUserInteractionEnabled = false
        stickerView.contentMode = .scaleAspectFit
        addSubview(stickerView)
        addSubview(nameLabel)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:)는 쓰지 않는다")
    }

    override var annotation: (any MKAnnotation)? {
        didSet {
            guard let stamp = annotation as? StampAnnotation else { return }
            if stamp.sticker != nil {
                image = nil
                renderSticker()
                applyStickerSize()
            } else {
                stickerView.image = nil
                stickerView.isHidden = true
                stickerBaseSize = .zero
                image = StampSeal.image(
                    for: stamp.kind,
                    unvisited: stamp.isUnvisited,
                    dotTrail: DotTrail.isOn ? traitCollection : nil
                )
            }
            centerOffset = .zero
            canShowCallout = false
            isDraggable = true
            // 내 위치 점보다 아래에 깔린다. 스탬프가 여러 개 겹쳐도 지금 내가 어디인지는
            // 늘 보여야 한다 — 백지 지도에서는 그것이 유일한 '지금'의 기준이다.
            zPriority = Self.stampPriority
            // 멀리 물러나 서로 겹쳐도 도장은 숨지 않는다 — 다녀온 곳을 찾는 표지다
            displayPriority = .required

            nameLabel.text = stamp.placeName
            nameLabel.isHidden = stamp.placeName.isEmpty
            // 이름표도 함께 물러선다. 도장만 옅게 두고 이름을 또렷하게 남기면
            // 지도에서 가장 먼저 읽히는 글씨가 정작 안 가본 자리의 이름이 된다.
            nameLabel.alpha = stamp.isUnvisited ? StampSeal.unvisitedAlpha + 0.25 : 1
            setNeedsLayout()
        }
    }

    /// 가장 크게 설 때의 크기로 미리 그려 두고, 배율 1일 때의 크기를 적어 둔다.
    private func renderSticker() {
        guard let stamp = annotation as? StampAnnotation, let sticker = stamp.sticker else { return }
        let largest = StampSeal.maxStickerScale * stickerSize.factor
        let drawn = StampSeal.image(sticker: sticker, unvisited: stamp.isUnvisited, magnified: largest)
        stickerView.image = drawn
        stickerView.isHidden = false
        let base = largest / stickerSize.factor
        stickerBaseSize = CGSize(width: drawn.size.width / base, height: drawn.size.height / base)
    }

    private func applyStickerSize() {
        guard stickerBaseSize != .zero else { return }
        let size = CGSize(width: stickerBaseSize.width * stickerScale, height: stickerBaseSize.height * stickerScale)
        // 가운데를 지킨 채 크기만 바꾼다 — 스티커가 붙은 자리가 흔들리지 않게
        bounds = CGRect(origin: .zero, size: size)
        stickerView.frame = bounds
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        stickerView.frame = bounds
        guard !nameLabel.isHidden else { return }
        let width = bounds.width > 0 ? bounds.width : StampSeal.size.width
        let height = bounds.height > 0 ? bounds.height : StampSeal.size.height
        let fits = nameLabel.sizeThatFits(CGSize(width: StampNameLabel.maxWidth, height: .greatestFiniteMagnitude))
        nameLabel.frame = CGRect(
            x: (width - fits.width) / 2,
            y: height + 2,
            width: fits.width,
            height: fits.height
        )
    }
}

/// 도장 아래에 붙는 이름표. 종이 위에 먹으로 쓴 것처럼 보이게 둔다.
private final class StampNameLabel: UILabel {
    /// 이름이 길어도 지도를 가리지 않도록 여기서 자른다
    static let maxWidth: CGFloat = 96

    private let insets = UIEdgeInsets(top: 2, left: 5, bottom: 2, right: 5)

    override init(frame: CGRect) {
        super.init(frame: frame)
        let base = UIFont.systemFont(ofSize: 10, weight: .semibold)
        font = UIFont(descriptor: base.fontDescriptor.withDesign(.serif) ?? base.fontDescriptor, size: 10)
        textColor = InkStyle.ink
        backgroundColor = InkStyle.paper.withAlphaComponent(0.82)
        textAlignment = .center
        numberOfLines = 1
        lineBreakMode = .byTruncatingTail
        layer.cornerRadius = 4
        clipsToBounds = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:)는 쓰지 않는다")
    }

    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: insets))
    }

    override func sizeThatFits(_ size: CGSize) -> CGSize {
        let inner = CGSize(width: min(size.width, Self.maxWidth) - insets.left - insets.right, height: size.height)
        let fits = super.sizeThatFits(inner)
        return CGSize(
            width: min(fits.width + insets.left + insets.right, Self.maxWidth),
            height: fits.height + insets.top + insets.bottom
        )
    }
}
