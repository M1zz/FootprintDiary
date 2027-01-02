//
//  WhatsNew.swift
//  FootprintDiary
//
//  새로 생긴 것을 알리는 한 장.
//
//  업데이트를 받아도 무엇이 바뀌었는지는 스토어의 글을 읽은 사람만 안다. 그런데 이번처럼
//  단추를 설정으로 옮긴 판에서는, 모르고 지도를 연 사람에게 '단추가 없어졌다'로 보인다.
//  그래서 그 판을 처음 여는 한 번만 이 장을 띄우고, 그 뒤로는 설정에서 다시 볼 수 있게 둔다.
//
//  처음 설치한 사람에게는 띄우지 않는다. 그 사람에게는 모든 것이 새것이라, '새로 생긴 것'은
//  안내를 막 마친 사람 앞에 한 겹 더 놓이는 관문일 뿐이다 (ContentView에서 본 것으로 적어 둔다).
//

import SwiftUI

enum WhatsNew {
    /// 이 장의 내용이 바뀐 표시. 내용을 고치면 이 값도 올려야 이미 본 사람에게 다시 뜬다.
    /// 화면에는 적지 않는다 — 나가는 번호는 배포할 때 정해져 미리 적으면 어긋난다.
    static let version = "2026.51.1"

    /// 화면에 적는 번호는 지금 깔린 앱의 것
    static var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "-"
    }

    /// 마지막으로 본 판
    static let seenKey = "footprint.whatsNewSeen"

    struct Item: Identifiable {
        let id = UUID()
        let symbol: String
        let title: String
        let detail: String
    }

    static let items: [Item] = [
        Item(
            symbol: "bell",
            title: String(localized: "주말 아침 산책 알림"),
            detail: String(localized: "설정에서 켜 두면 토 · 일 아침에 아직 안 가 본 쪽으로 걸어 보자고 알려 드려요.")
        ),
        Item(
            symbol: "mic",
            title: String(localized: "Siri로 산책 기록을 켜고 끌 수 있어요"),
            detail: String(localized: "오늘 걸은 거리를 Siri에게 물어볼 수 있어요")
        ),
        Item(
            symbol: "square.and.arrow.up",
            title: String(localized: "내 기록 내보내기"),
            detail: String(localized: "GPX는 걸은 길과 찍은 도장을 다른 지도 앱에서 열어요. CSV는 받은 위치를 표로 담아요.")
        ),
    ]

    static var hasUnseen: Bool {
        UserDefaults.standard.string(forKey: seenKey) != version
    }

    static func markSeen() {
        UserDefaults.standard.set(version, forKey: seenKey)
    }
}

struct WhatsNewView: View {
    /// 여기서 고른 화면을 연다. 이 장은 먼저 닫힌다.
    var onOpen: ((AtlasDestination) -> Void)?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("새로 생긴 것")
                            .font(.system(.title, design: .serif, weight: .bold))
                        Text("버전 \(WhatsNew.appVersion)")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 22) {
                        ForEach(WhatsNew.items) { item in
                            row(symbol: item.symbol, title: item.title, detail: item.detail)
                        }
                    }

                    if let onOpen {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("설정에서도 열 수 있어요")
                                .font(.headline)
                            ForEach([AtlasDestination.compass, .film, .timeline, .period]) { destination in
                                Button {
                                    dismiss()
                                    onOpen(destination)
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: destination.symbol)
                                            .frame(width: 24)
                                            .foregroundStyle(Color(InkStyle.sealRed))
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(destination.title)
                                                .font(.body.weight(.semibold))
                                            Text(destination.summary)
                                                .font(.body)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer(minLength: 0)
                                        Image(systemName: "chevron.right")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(.tertiary)
                                    }
                                    .padding(12)
                                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(24)
            }
            .background(Color(InkStyle.paper))
            .safeAreaInset(edge: .bottom) {
                Button {
                    dismiss()
                } label: {
                    Text("확인")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color(InkStyle.sealRed))
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
            }
            .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear { WhatsNew.markSeen() }
    }

    private func row(symbol: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(Color(InkStyle.sealRed))
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.body.weight(.semibold))
                Text(detail)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
