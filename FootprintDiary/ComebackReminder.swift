import SwiftUI
import UserNotifications

/// 주말 아침(토 · 일) 정한 시각에 아직 안 가 본 길로 다시 부르는 알림 — 기기 안에서만 예약한다(서버 없음). 무료 기능이라 요금제 게이트가 없다.
/// 개척 나침반을 열어 본 적이 있으면 그때 읽은 가장 얕은 방위를 본문에 담는다(나침반이 마지막으로 읽은 값, UserDefaults).
/// 없으면 일반 문구. 앱이 뒤로 갈 때 · 설정이 바뀔 때 다시 예약한다.
enum ComebackReminder {
    static let onKey = "comeback.on"
    /// 자정부터 센 분.
    static let timeKey = "comeback.minutes"
    static let defaultMinutes = 8 * 60
    /// 토요일 · 일요일 (Calendar weekday: 1 = 일요일, 7 = 토요일)
    static let weekdays = [7, 1]
    /// 개척 나침반이 마지막으로 읽은 가장 얕은 방위(0 = 북 … 7 = 북서)와 그쪽으로 가 본 거리(m).
    static let directionKey = "comeback.direction"
    static let reachKey = "comeback.reach"
    private static let idPrefix = "comeback.weekend."

    /// 다음에 울릴 시각 — 가장 가까운 토요일 또는 일요일.
    static func nextFire(after now: Date, minutes: Int, calendar: Calendar = .current) -> Date? {
        weekdays.compactMap { day in
            calendar.nextDate(after: now, matching: DateComponents(hour: minutes / 60, minute: minutes % 60, weekday: day),
                              matchingPolicy: .nextTime)
        }.min()
    }

    /// 나침반이 읽은 값을 남긴다 (→ ExplorerCompassScreen).
    static func remember(_ reading: CompassReading) {
        guard !reading.isEmpty, let thin = reading.thinnest else { return }
        UserDefaults.standard.set(thin.index, forKey: directionKey)
        UserDefaults.standard.set(thin.reach, forKey: reachKey)
    }

    /// 켜져 있으면 다시 예약하고, 꺼져 있으면 지운다.
    @MainActor static func refresh() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: weekdays.map { idPrefix + "\($0)" })
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: onKey) else { return }
        let minutes = defaults.object(forKey: timeKey) as? Int ?? defaultMinutes

        let content = UNMutableNotificationContent()
        content.title = String(localized: "주말 아침, 새 길로 걸어 볼까요?")
        content.sound = .default
        if let index = defaults.object(forKey: directionKey) as? Int,
           ExplorerCompass.directionNames.indices.contains(index) {
            let direction = String(localized: String.LocalizationValue(ExplorerCompass.directionNames[index]))
            let reach = defaults.double(forKey: reachKey)
            if reach < 50 {
                content.body = String(localized: "오늘은 \(direction)쪽으로 걸어 볼까요? 아직 한 번도 안 가 본 쪽이에요.")
            } else {
                let distance = Measurement(value: reach, unit: UnitLength.meters)
                    .formatted(.measurement(width: .abbreviated, usage: .road))
                content.body = String(localized: "오늘은 \(direction)쪽으로 걸어 볼까요? 그쪽은 아직 \(distance)까지만 가 봤어요.")
            }
        } else {
            content.body = String(localized: "지도에 아직 하얀 곳이 남아 있어요. 안 가 본 길로 한 바퀴 걸어 보세요.")
        }

        for day in weekdays {
            let trigger = UNCalendarNotificationTrigger(
                dateMatching: DateComponents(hour: minutes / 60, minute: minutes % 60, weekday: day), repeats: true)
            center.add(UNNotificationRequest(identifier: idPrefix + "\(day)", content: content, trigger: trigger))
        }
    }
}

/// 앱이 앞에 있어도 배너를 보인다. 누르면 앱(지도)이 열린다.
final class ComebackReminderDelegate: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    static let shared = ComebackReminderDelegate()

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}

/// 설정의 스위치 하나 + 시각. 처음 켤 때 권한을 묻고, 막혀 있으면 설정 앱으로 가는 한 줄을 보인다.
struct ComebackReminderRows: View {
    let title: LocalizedStringKey
    @AppStorage(ComebackReminder.onKey) private var on = false
    @AppStorage(ComebackReminder.timeKey) private var minutes = ComebackReminder.defaultMinutes
    @State private var denied = false

    var body: some View {
        Toggle(title, isOn: $on)
            .onChange(of: on) { _, isOn in
                guard isOn else { return ComebackReminder.refresh() }
                Task {
                    let granted = (try? await UNUserNotificationCenter.current()
                        .requestAuthorization(options: [.alert, .sound])) ?? false
                    denied = !granted
                    if !granted { on = false }
                    ComebackReminder.refresh()
                }
            }
            .task {
                let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
                denied = on && status == .denied
            }
        if on {
            DatePicker("시간", selection: time, displayedComponents: .hourAndMinute)
        }
        if denied {
            Button("알림이 꺼져 있어요. 설정에서 켜 주세요.") {
                if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            }
            .font(.footnote)
        }
    }

    private var time: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
        } set: { date in
            let c = Calendar.current.dateComponents([.hour, .minute], from: date)
            minutes = (c.hour ?? 0) * 60 + (c.minute ?? 0)
            ComebackReminder.refresh()
        }
    }
}
