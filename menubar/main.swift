// N1 Autoheal menü çubuğu: /var/log/wifi-autoheal.log dosyasını izler, yeni olayda bildirim gösterir.
import AppKit
import UserNotifications

let logPath = "/var/log/wifi-autoheal.log"
let guardPlist = "/Library/LaunchDaemons/com.n1wifi.awdlguard.plist"
let guardPause = "/Users/Shared/.awdl-guard-paused"

final class App: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let statusLine = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    let lastLine = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    let guardItem = NSMenuItem(title: "AWDL bekçisi (AirDrop/Handoff kapalı)", action: #selector(toggleGuard), keyEquivalent: "")
    var offset: UInt64 = 0

    func applicationDidFinishLaunching(_ n: Notification) {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }

        let menu = NSMenu()
        statusLine.isEnabled = false
        lastLine.isEnabled = false
        menu.addItem(statusLine)
        menu.addItem(lastLine)
        menu.addItem(.separator())
        guardItem.target = self
        menu.addItem(guardItem)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Logu aç", action: #selector(openLog), keyEquivalent: "l").target = self
        menu.addItem(withTitle: "Test bildirimi gönder", action: #selector(testNotify), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Çık", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu

        // Açılışta eski olaylar için bildirim gösterme; sadece son satırı menüye yaz.
        let lines = readNew(from: 0)
        offset = fileSize()
        apply(lines.last, notify: false)
        refreshGuard()

        Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in self?.poll() }
    }

    func fileSize() -> UInt64 {
        (try? FileManager.default.attributesOfItem(atPath: logPath)[.size] as? UInt64) ?? 0
    }

    func readNew(from start: UInt64) -> [String] {
        guard let h = FileHandle(forReadingAtPath: logPath) else { return [] }
        defer { try? h.close() }
        try? h.seek(toOffset: start)
        let text = String(decoding: h.readDataToEndOfFile(), as: UTF8.self)
        return text.split(separator: "\n").map(String.init)
    }

    func poll() {
        refreshGuard()
        let size = fileSize()
        if size < offset { offset = 0 }          // log döndürüldü/silindi
        guard size > offset else { return }
        let lines = readNew(from: offset)
        offset = size
        for l in lines { apply(l, notify: true) }
    }

    // state: 0 sağlıklı, 1 onarılıyor, 2 hâlâ takılı
    func apply(_ line: String?, notify: Bool) {
        var state = 0, title = "", body = ""
        if let line {
            let msg = line.components(separatedBy: "] ").dropFirst().joined(separator: "] ")
            if line.contains("STILL WEDGED") {
                state = 2; title = "Wi-Fi hâlâ takılı"; body = "Sürücü yeniden başlatıldı ama düzelmedi. Yeniden başlatma gerekebilir. \(msg)"
            } else if line.contains("CURED") {
                state = 0; title = "Wi-Fi onarıldı"; body = msg
            } else if line.contains("WEDGED") {
                state = 1; title = "Wi-Fi takıldı, onarılıyor…"; body = msg
            }
            lastLine.title = "Son olay: " + String(line.prefix(19))
        } else {
            lastLine.title = "Henüz olay yok"
        }

        let symbols = ["wifi", "wifi.exclamationmark", "wifi.slash"]
        item.button?.image = NSImage(systemSymbolName: symbols[state], accessibilityDescription: "N1 Wi-Fi")
        statusLine.title = ["Wi-Fi sağlıklı", "Onarılıyor…", "Hâlâ takılı, yeniden başlat"][state]

        if notify && !title.isEmpty { send(title, body) }
    }

    func send(_ title: String, _ body: String) {
        let c = UNMutableNotificationContent()
        c.title = title
        c.body = body
        c.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: c, trigger: nil))
    }

    func userNotificationCenter(_ c: UNUserNotificationCenter, willPresent n: UNNotification,
                                withCompletionHandler h: @escaping (UNNotificationPresentationOptions) -> Void) {
        h([.banner, .sound])
    }

    @objc func openLog() {
        if FileManager.default.fileExists(atPath: logPath) {
            NSWorkspace.shared.open(URL(fileURLWithPath: logPath))
        } else {
            send("Log yok", "Henüz hiç takılma olmadı. Wi-Fi sağlıklı.")
        }
    }

    func refreshGuard() {
        let fm = FileManager.default
        guardItem.isHidden = !fm.fileExists(atPath: guardPlist)   // bekçi kurulu değilse gösterme
        guardItem.state = fm.fileExists(atPath: guardPause) ? .off : .on
    }

    // Duraklatma dosyasını oluşturur/siler; root daemon bu dosyaya bakar.
    @objc func toggleGuard() {
        let fm = FileManager.default
        if fm.fileExists(atPath: guardPause) {
            try? fm.removeItem(atPath: guardPause)
            send("AWDL bekçisi açık", "AirDrop/Handoff kapatıldı, Wi-Fi takılmaları engelleniyor.")
        } else {
            fm.createFile(atPath: guardPause, contents: nil)
            send("AWDL bekçisi duraklatıldı", "AirDrop/Handoff kullanılabilir. İşin bitince tekrar aç.")
        }
        refreshGuard()
    }

    @objc func testNotify() { send("N1 Autoheal", "Bildirimler çalışıyor.") }
}

let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
