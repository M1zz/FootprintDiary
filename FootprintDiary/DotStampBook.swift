//
//  DotStampBook.swift
//  FootprintDiary
//
//  새 디자인의 도장 탭 — 스탬프 랠리 수첩처럼 동그란 도장이 세 줄로 찍힌다.
//
//  가볼 곳은 아직 안 찍힌 칸(파란 점선 동그라미), 가본 곳은 채운 파란 도장이다.
//  갈래 칩 줄은 두지 않는다. 찾기 한 줄이 이름 · 종류 · 갈래를 함께 찾는다.
//  도장을 누르면 지금 쓰는 상세(StampEditor)가 열린다.
//
//  스위치(`design.new`)를 켰을 때만 보인다. 꺼 두면 목록(StampListScreen) 그대로다.
//

import SwiftUI
import LeeoKit
import SwiftData
import CoreLocation

/// 동그란 도장 하나. 지도 위 도장(StampSeal 의 새 디자인)과 같은 모양이다.
struct DotStampSeal: View {
    let stamp: MapStamp
    var side: CGFloat = 32
    /// 사진 스티커를 동그라미 안에 담을지. 작은 딱지에서는 스티커를 그대로 둔다.
    var framesSticker = false

    var body: some View {
        if let data = stamp.sticker, let image = StickerMaker.displayImage(from: data) {
            if framesSticker {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .padding(side * 0.14)
                    .frame(width: side, height: side)
                    .background(Circle().fill(Color(DotTrail.paper)))
                    .overlay(ring)
                    .opacity(stamp.isUnvisited ? StampSeal.unvisitedAlpha + 0.2 : 1)
            } else {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: side, height: side)
                    .opacity(stamp.isUnvisited ? StampSeal.unvisitedAlpha : 1)
            }
        } else if stamp.isUnvisited {
            glyph
                .foregroundStyle(Color(DotTrail.againText))
                .frame(width: side, height: side)
                .overlay(ring)
        } else {
            glyph
                .foregroundStyle(.white)
                .frame(width: side, height: side)
                .background(Circle().fill(Color(DotTrail.again)))
        }
    }

    private var glyph: some View {
        Image(systemName: stamp.kind.symbolName)
            .font(.system(size: side * 0.44, weight: .semibold))
    }

    /// 가볼 곳은 점선, 가본 곳(스티커)은 실선
    private var ring: some View {
        Circle().strokeBorder(
            Color(DotTrail.again),
            style: StrokeStyle(lineWidth: max(1.5, side / 28), dash: stamp.isUnvisited ? [4, 3] : [])
        )
    }
}

struct DotStampBook: View {
    /// 고른 자리를 지도에서 보여 준다 (지도 탭으로 넘어간다)
    let onShowOnMap: (CLLocationCoordinate2D) -> Void
    /// 오늘 다녀온 곳을 차례로 보는 화면을 연다
    let onOpenToday: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @Query(sort: \MapStamp.createdAt, order: .reverse) private var stamps: [MapStamp]
    @Query(sort: \Visit.arrivalDate) private var visits: [Visit]

    @State private var query = ""
    @State private var path: [MapStamp] = []
    /// 다가가기: 누른 도장이 그대로 그 자리의 화면이 된다
    @Namespace private var pushIn

    /// 글자를 크게 쓰면 두 줄로 줄여 이름이 잘리지 않게 한다
    private var columns: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: 8, alignment: .top),
            count: dynamicTypeSize.isAccessibilitySize ? 2 : 3
        )
    }

    private var live: [MapStamp] { stamps.filter { !$0.isDeleted } }

    /// 이름으로도 종류로도 갈래로도 찾는다 — 갈래 칩 줄이 하던 일을 찾기 한 줄이 맡는다.
    private var filtered: [MapStamp] {
        let text = query.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return live }
        return live.filter { stamp in
            stamp.placeName.localizedCaseInsensitiveContains(text)
                || stamp.kind.title.localizedCaseInsensitiveContains(text)
                || stamp.kind.groupTitle.localizedCaseInsensitiveContains(text)
                || stamp.note.localizedCaseInsensitiveContains(text)
        }
    }

    /// 오늘 오래 머물렀는데 아직 남기지 않은 자리가 있는지 (작은 점 하나로만 알린다)
    private var hasQuestion: Bool {
        !StayPrompt.candidates(visits: visits, stamps: live, calendar: .current).isEmpty
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                let shown = filtered
                let planned = shown.filter(\.isUnvisited)
                let visited = shown.filter { !$0.isUnvisited }
                LazyVStack(alignment: .leading, spacing: 28) {
                    if !planned.isEmpty {
                        page(String(localized: "가볼 곳"), planned)
                    }
                    if !visited.isEmpty {
                        page(String(localized: "가본 곳"), visited)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(Color(DotTrail.paper))
            .navigationTitle("도장")
            // 찾기 한 줄은 늘 보이게 둔다 — 갈래 칩 줄이 하던 일을 이 줄이 맡는다
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "이름·종류로 찾기")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: onOpenToday) {
                        Text("오늘")
                            .overlay(alignment: .topTrailing) {
                                if hasQuestion {
                                    Circle()
                                        .fill(Color(DotTrail.new))
                                        .frame(width: 7, height: 7)
                                        .offset(x: 7, y: -2)
                                }
                            }
                    }
                }
            }
            .navigationDestination(for: MapStamp.self) { stamp in
                StampEditor(
                    stamp: stamp,
                    onShowOnMap: {
                        path = []
                        onShowOnMap(stamp.coordinate)
                    },
                    onDelete: {
                        modelContext.delete(stamp)
                        try? modelContext.save()
                    }
                )
                .leeoPushIn(id: stamp.persistentModelID, in: pushIn)
            }
        }
    }

    private func page(_ title: String, _ stamps: [MapStamp]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(verbatim: "\(title) · \(stamps.count)")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: columns, spacing: 20) {
                ForEach(stamps) { stamp in
                    NavigationLink(value: stamp) { cell(stamp) }
                        .buttonStyle(.plain)
                        .leeoPushInSource(id: stamp.persistentModelID, in: pushIn)
                }
            }
        }
    }

    private func cell(_ stamp: MapStamp) -> some View {
        VStack(spacing: 6) {
            DotStampSeal(stamp: stamp, side: 64, framesSticker: true)
            Text(stamp.displayName)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
            // 가본 곳에는 몇 번 다녀왔는지만 적는다. 가볼 곳은 점선 동그라미가 이미 말한다.
            if !stamp.isUnvisited {
                Text("\(stamp.visitCount)번")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .leeoRolling(stamp.visitCount)
            }
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
