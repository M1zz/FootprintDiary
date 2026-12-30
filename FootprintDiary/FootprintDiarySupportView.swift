//
//  FootprintDiarySupportView.swift
//  FootprintDiary
//
//  지원 화면 — 피드백/리뷰/버전 정보 (LeeoKit 제공)
//

import SwiftUI
import LeeoKit

struct FootprintDiarySupportView: View {
    /// 지금까지 그린 길이. 지도 위에 늘 띄워 두던 것을 여기로 옮겼다.
    struct Record {
        let atlasMeters: Double
        let todayMeters: Double
    }

    /// 지도에서 열었을 때만 있다
    var record: Record? = nil
    /// 모아 보기에서 고른 화면을 연다. 설정은 먼저 닫힌다 (AtlasScreen이 닫힌 뒤에 연다).
    var onOpen: (AtlasDestination) -> Void = { _ in }

    @EnvironmentObject private var locationManager: LocationManager
    @EnvironmentObject private var cloudSync: CloudSync
    @Environment(\.dismiss) private var dismiss
    @State private var showDiagnostics = false
    @State private var showWhatsNew = false
    /// 지도 모양. 지도가 보는 것과 같은 열쇠다.
    @AppStorage("footprint.terrainSkin") private var terrainSkinRaw = TerrainSkin.ink.rawValue
    /// 내 동네 테두리. 지도가 보는 것과 같은 열쇠다.
    @AppStorage("map.show.neighborhood") private var showsNeighborhood = true
    @AppStorage(StickerSize.storageKey) private var stickerSize = StickerSize.standard
    /// 개발자 모드. 버전 줄을 일곱 번 두드리면 켜진다 (LeeoSupportSection이 맡는다).
    /// 여기서는 그 값을 읽어 통계 화면 입구만 함께 연다.
    @AppStorage("dev.masterMode") private var devMode = false

    // 요금제 (→ ProEntitlement.swift)
    @State private var purchases = PurchaseManager.shared
    @State private var paywallFeature: ProFeature?
    @State private var showPlans = false
    @State private var showLifetimePlans = false
    @State private var showGraduation = false
    @State private var managingSubscription = false

    var body: some View {
        NavigationStack {
            List {
                planSection

                gallery

                mapControls

                Section {
                    ForEach(TrackingMode.allCases) { mode in
                        Button {
                            locationManager.trackingMode = mode
                        } label: {
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: locationManager.trackingMode == mode
                                      ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(locationManager.trackingMode == mode
                                                     ? Color.accentColor : .secondary)
                                    .font(.title3)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(mode.title).font(.body.weight(.medium))
                                    Text(mode.summary)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    if locationManager.trackingMode == mode {
                                        VStack(alignment: .leading, spacing: 2) {
                                            ForEach(mode.details, id: \.self) { detail in
                                                Label(detail, systemImage: "circle.fill")
                                                    .font(.caption2)
                                                    .foregroundStyle(.secondary)
                                                    .labelStyle(BulletLabelStyle())
                                            }
                                        }
                                        .padding(.top, 2)
                                    }
                                }
                            }
                            .padding(.vertical, 2)
                        }
                        .foregroundStyle(.primary)
                    }
                    Button {
                        showDiagnostics = true
                    } label: {
                        HStack {
                            Label("기록 상태 보기", systemImage: "waveform.path.ecg")
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.bold())
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .foregroundStyle(.primary)
                } header: {
                    Text("기록 방식")
                } footer: {
                    Text("어느 쪽이든 받은 위치는 모두 저장합니다. 정확도가 낮은 점은 지도에 그리지 않을 뿐이에요.")
                }

                cloud

                // 주말 아침, 안 가 본 길 알림 — 무료 (→ ComebackReminder.swift)
                Section {
                    ComebackReminderRows(title: "주말 아침 산책 알림")
                }

                WalkExportSection()

                Section {
                    LeeoSupportSection<FootprintDiarySpec>()
                    Button {
                        showWhatsNew = true
                    } label: {
                        HStack {
                            Label("새로 생긴 것", systemImage: "sparkles")
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.bold())
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .foregroundStyle(.primary)
                    NavigationLink(LeeoRoadmapText.entry) { RoadmapScreen() }
                    LeeoShareAppLink<FootprintDiarySpec>()
                    if devMode {
                        NavigationLink {
                            LeeoUsageStatsView<FootprintDiarySpec>()
                        } label: {
                            Label("사용 통계 (개발자)", systemImage: "chart.bar")
                        }
                    }
                } header: {
                    Text("지원")
                } footer: {
                    Text("어떤 화면이 쓰이는지 익명으로만 셉니다. 걸은 자리와 일기 글은 보내지 않아요.")
                }
            }
            // 피사계 심도: 설정 위로 창이 뜬 동안 설정이 뒤로 물러난다
            .leeoDepth(showDiagnostics || showWhatsNew || paywallFeature != nil
                       || showPlans || showLifetimePlans || showGraduation)
            .sheet(isPresented: $showDiagnostics) {
                TrackingDiagnosticsView()
            }
            .sheet(item: $paywallFeature) { feature in
                PaywallView(highlight: feature)
            }
            .sheet(isPresented: $showPlans) {
                PaywallView()
            }
            .sheet(isPresented: $showLifetimePlans) {
                PaywallView(term: .lifetime)
            }
            .sheet(isPresented: $showGraduation) {
                LeeoGraduationOfferView(graduate: purchases.product(ProEntitlement.graduateID)) {
                    await purchases.refresh()
                }
                .onAppear { purchases.markGraduationOffered() }
            }
            .manageSubscriptionsSheet(isPresented: $managingSubscription)
            .sheet(isPresented: $showWhatsNew) {
                WhatsNewView { destination in open(destination) }
            }
            .task { await cloudSync.refresh() }
            .navigationTitle("설정")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
    }

    /// 지도에 단추가 없는 화면들. 일지와 내가 찍은 곳은 지도 위에 늘 있어 여기 다시 두지 않는다.
    private var gallery: some View {
        Section {
            if let record {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(DayTimeline.distanceText(record.atlasMeters))
                            .font(.title2.weight(.bold).monospacedDigit())
                            .fontDesign(.serif)
                            .leeoRolling(DayTimeline.distanceText(record.atlasMeters))
                        Text("내가 그린 길")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(record.todayMeters >= 1 ? "+\(DayTimeline.distanceText(record.todayMeters))" : "—")
                            .font(.title3.weight(.semibold).monospacedDigit())
                            .foregroundStyle(record.todayMeters >= 1 ? Color(DotPalette.today) : .secondary)
                            .leeoRolling(DayTimeline.distanceText(record.todayMeters))
                        Text("오늘 그은 길")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
                .accessibilityElement(children: .combine)
            }
            ForEach(AtlasDestination.allCases.filter { !$0.isOnMap }) { destination in
                Button {
                    open(destination)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: destination.symbol)
                            .foregroundStyle(Color.accentColor)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(destination.title)
                            Text(destination.summary)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.bold())
                            .foregroundStyle(.tertiary)
                    }
                }
                .foregroundStyle(.primary)
            }
        } header: {
            Text("모아 보기")
        }
    }

    /// 지도를 어떻게 그릴지
    private var mapControls: some View {
        Section {
            Picker(selection: skinSelection) {
                Text("먹 지도").tag(TerrainSkin.ink.rawValue)
                Text("그림지도").tag(TerrainSkin.picture.rawValue)
            } label: {
                Label("지도 모양", systemImage: "mountain.2")
            }
            Picker(selection: $stickerSize) {
                ForEach(StickerSize.allCases) { size in
                    Text(size.title).tag(size)
                }
            } label: {
                Label("스티커 크기", systemImage: "photo")
            }
            Toggle(isOn: $showsNeighborhood) {
                Label("내 동네 테두리", systemImage: "circle.dashed")
            }
        } header: {
            Text("지도에 보이기")
        }
    }

    /// 지도 모양 고르기. 그림지도는 Plus — 잠겨 있으면 고르는 대신 페이월을 띄운다.
    private var skinSelection: Binding<String> {
        Binding {
            purchases.allows(.pictureMap) ? terrainSkinRaw : TerrainSkin.ink.rawValue
        } set: { value in
            if value == TerrainSkin.picture.rawValue && !purchases.allows(.pictureMap) {
                paywallFeature = .pictureMap
            } else {
                terrainSkinRaw = value
            }
        }
    }

    // MARK: 요금제와 응원

    /// 요금제 · 응원 · 선물을 맨 위 한 칸에. 복원은 칸 끝에.
    private var planSection: some View {
        Section {
            // 산 사람은 눌러서 내 회원 카드로 들어간다
            LeeoPlanLink<FootprintDiarySpec>(purchases.tier.plan) {
                HStack {
                    Text("지금 쓰는 칸")
                    Spacer()
                    Text(purchases.tier.title)
                        .foregroundStyle(.secondary)
                }
            } plans: {
                PaywallView()
            }
            if purchases.tier < .pro {
                Button("요금제 보기") { showPlans = true }
            }
            // 연 구독하는 분은 졸업가로, 아직 평생이 없는 분은 평생 길로.
            if purchases.product(ProEntitlement.graduateID) != nil && purchases.subscription != nil {
                Button(LeeoLadderText.switchToLifetimeEntry) { showGraduation = true }
            } else if purchases.canBuy(max(purchases.tier, .plus)) {
                Button(LeeoLadderText.switchToLifetimeEntry) { showLifetimePlans = true }
            }
            if purchases.hasSubscription {
                Button("구독 관리") { managingSubscription = true }
            }
            if let tipJar = FootprintDiarySpec.tipJar {
                LeeoTipJarLink<FootprintDiarySpec>(tipJar: tipJar)
            }
            if let first = PurchaseManager.shared.store.gifts.first, let last = PurchaseManager.shared.store.gifts.last {
                GiftLink(first: first, last: last, gifts: PurchaseManager.shared.store.gifts)
            }
            Button("구매 복원") { Task { await purchases.restore() } }
                .disabled(purchases.isWorking)
            if let message = purchases.failureMessage {
                Text(message)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text(LeeoTipText.planSection)
        } footer: {
            Text("걸음 기록 · 지도 · 일기 · 아이클라우드 보관은 어느 칸이든 무료예요.")
        }
    }

    private func open(_ destination: AtlasDestination) {
        onOpen(destination)
        dismiss()
    }

    /// 아이클라우드가 지금 어떤지.
    ///
    /// 켜져 있다는 말만 적어 두면 정작 로그아웃된 채로 몇 달이 지나도 모른다.
    /// 그래서 상태를 그대로 적고, 안 되고 있으면 그 까닭까지 적는다.
    private var cloud: some View {
        Section {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: cloudSync.symbolName)
                    .font(.title3)
                    .foregroundStyle(cloudSync.isHealthy ? Color.accentColor : .secondary)
                VStack(alignment: .leading, spacing: 3) {
                    Text(cloudSync.title).font(.body.weight(.medium))
                    Text(cloudSync.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 2)
            .accessibilityElement(children: .combine)
        } header: {
            Text("아이클라우드")
        } footer: {
            Text("내 개인 아이클라우드에만 담깁니다. 다른 사람에게 보이지 않아요.")
        }
    }
}


/// 앞에 작은 점을 찍는 목록 표시
struct BulletLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            configuration.icon.font(.system(size: 3))
            configuration.title
        }
    }
}

// MARK: - 선물하기

/// 설정 ▸ 선물하기. 들어가면 칸 · 기간(Plus · Pro 1개월 · 1년)을 고르고 선물하는 한 화면이다(LeeoKit `LeeoGiftPickerView`).
/// ⚠️ 상품이 App Store 에서 와야 줄이 선다(`isAvailable`). 이미 보냈거나 결제만 되고 코드를 못 받은 선물이 있으면 늘 선다.
/// ⚠️ 선물 엔진은 따로 지켜본다 — 상품은 앱이 뜬 뒤에 온다. 적힌 순서대로 불러오므로 마지막이 오면 다 온 것이다.
/// ⚠️ 선물 화면 문구는 LeeoKit 카탈로그(`LeeoGiftText`)에 있다. 설정 줄 "선물하기" 만 앱 카탈로그에 있다.
private struct GiftLink: View {
    @ObservedObject var first: LeeoGiftStore
    @ObservedObject var last: LeeoGiftStore
    let gifts: [LeeoGiftStore]
    @State private var showSupport = false

    private var senders: [LeeoGiftStore] {
        gifts.filter { $0.isAvailable || $0.pendingCount > 0 || !$0.sentGifts.isEmpty }
    }

    var body: some View {
        let senders = self.senders
        if !senders.isEmpty {
            NavigationLink {
                LeeoGiftPickerView<FootprintDiarySpec>(gifts: senders, showsRedeemLink: false,
                                                       onContactSupport: { showSupport = true })
                    .sheet(isPresented: $showSupport) {
                        NavigationStack {
                            LeeoFeedbackView<FootprintDiarySpec>(initialType: .bug,
                                                                 extraInfo: gifts.flatMap(\.supportLines),
                                                                 initialCategory: .purchase)
                        }
                    }
            } label: {
                Label("선물하기", systemImage: "gift")
            }
        }
    }
}
