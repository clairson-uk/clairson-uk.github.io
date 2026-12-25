import Capacitor
import EventKit
import Foundation
import Photos
import UIKit
import UserNotifications
import WebKit
@objc(PhonePlugin)
public class PhonePlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "PhonePlugin"
    public let jsName = "Phone"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "drawn", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "savePhoto", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "addDays", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "print", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "pdf", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "askNotify", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "jobStart", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "jobEnd", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "forget", returnType: CAPPluginReturnPromise)
    ]
    static let host = "www.phonetest.test"
    var onDrawn: (() -> Void)?
    private var jobs: [String: String] = [:]
    private var extra: UIBackgroundTaskIdentifier = .invalid
    private var began = Date()
    override public func load() {
        var js = "window.__PHONE={os:'ios',left:'\(UserDefaults.standard.string(forKey: "left") ?? "")'};"
        #if DEBUG
        js += "try{localStorage.setItem('test-only','1')}catch(e){}"
        #endif
        if let file = Bundle.main.url(forResource: "phone", withExtension: "js", subdirectory: "public"), let words = try? String(contentsOf: file, encoding: .utf8) {
            js += words
        }
        let web = bridge?.webView?.configuration.userContentController
        web?.addUserScript(WKUserScript(source: js, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        let drawn = "(function(){var go=function(){requestAnimationFrame(function(){requestAnimationFrame(function(){var c=window.Capacitor;c&&c.Plugins&&c.Plugins.Phone&&c.Plugins.Phone.drawn()})})};if(document.body)go();else new MutationObserver(function(m,o){if(document.body){o.disconnect();go()}}).observe(document.documentElement,{childList:true})})()"
        web?.addUserScript(WKUserScript(source: drawn, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        if #available(iOS 17.0, *) { bridge?.webView?.configuration.preferences.inactiveSchedulingPolicy = WKPreferences.InactiveSchedulingPolicy.none }
        tidy(olderThan: 86400)
        NotificationCenter.default.addObserver(self, selector: #selector(back), name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    private func tidy(olderThan age: TimeInterval) {
        DispatchQueue.global(qos: .utility).async {
            let files = FileManager.default
            guard let box = files.urls(for: .cachesDirectory, in: .userDomainMask).first?.appendingPathComponent("out"),
                  let all = try? files.contentsOfDirectory(at: box, includingPropertiesForKeys: [.contentModificationDateKey]) else { return }
            for file in all {
                if let made = try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate, age == 0 || Date().timeIntervalSince(made) > age {
                    try? files.removeItem(at: file)
                }
            }
        }
    }
    @objc private func back() {
        let center = UNUserNotificationCenter.current()
        center.removeDeliveredNotifications(withIdentifiers: ["ready"])
        center.removePendingNotificationRequests(withIdentifiers: ["ready"])
        if !jobs.isEmpty { keepGoing() }
    }
    @objc func drawn(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            self?.onDrawn?()
            call.resolve()
        }
    }
    override public func shouldOverrideLoad(_ navigationAction: WKNavigationAction) -> NSNumber? {
        guard let url = navigationAction.request.url else { return nil }
        if url.scheme == "mailto" {
            UIApplication.shared.open(url, options: [:]) { [weak self] opened in
                if !opened { self?.say("There's no email app on this phone. Write to hello@phonetest.test from any email.") }
            }
            return NSNumber(value: true)
        }
        guard let host = url.host else { return nil }
        let top = navigationAction.targetFrame == nil || navigationAction.targetFrame?.isMainFrame == true
        let ours = host == Self.host || host == "phonetest.test"
        let leaving = host == "billing.pay.test" && url.path.hasPrefix("/p/login/")
        if !leaving, host == "pay.test" || host.hasSuffix(".pay.test") || (ours && url.path.hasPrefix("/pricing")) {
            say("Plans aren't sold in the app.")
            return NSNumber(value: true)
        }
        if top, leaving || (ours && !url.path.hasPrefix("/pro")) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
            return NSNumber(value: true)
        }
        return nil
    }
    private func say(_ words: String) {
        guard let data = try? JSONSerialization.data(withJSONObject: [words]), let list = String(data: data, encoding: .utf8) else { return }
        bridge?.webView?.evaluateJavaScript("window.phoneToast&&phoneToast(" + list + "[0])", completionHandler: nil)
    }
    @objc func savePhoto(_ call: CAPPluginCall) {
        guard let text = call.getString("uri"), let url = URL(string: text), url.isFileURL,
              let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first,
              url.standardizedFileURL.path.hasPrefix(caches.standardizedFileURL.path + "/") else {
            call.reject("Not our file")
            return
        }
        let video = (call.getString("type") ?? "").hasPrefix("video/")
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                call.reject("Not allowed to save to photos")
                return
            }
            PHPhotoLibrary.shared().performChanges({
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(with: video ? .video : .photo, fileURL: url, options: nil)
            }, completionHandler: { done, error in
                if done {
                    try? FileManager.default.removeItem(at: url)
                    call.resolve()
                } else {
                    call.reject("Could not save", nil, error)
                }
            })
        }
    }
    @objc func addDays(_ call: CAPPluginCall) {
        let list = (call.getArray("days") ?? []).compactMap { $0 as? JSObject }
        let store = EKEventStore()
        let add: (Bool, Error?) -> Void = { allowed, _ in
            guard allowed else {
                call.reject("Not allowed to add to the calendar")
                return
            }
            store.reset()
            guard let calendar = store.defaultCalendarForNewEvents else {
                call.reject("No calendar")
                return
            }
            do {
                for one in list {
                    guard let from = one["start"] as? String, let start = Self.when(from) else { continue }
                    let event = EKEvent(eventStore: store)
                    event.calendar = calendar
                    event.title = one["title"] as? String ?? "Phone Test"
                    event.notes = one["notes"] as? String
                    event.startDate = start
                    let end = Self.when(one["end"] as? String ?? "")
                    if from.count == 8 {
                        event.isAllDay = true
                        event.endDate = max(start, end.flatMap { Calendar.current.date(byAdding: .day, value: -1, to: $0) } ?? start)
                    } else {
                        event.endDate = max(start.addingTimeInterval(900), end ?? start)
                        if one["ring"] as? Bool == true { event.addAlarm(EKAlarm(relativeOffset: 0)) }
                    }
                    try store.save(event, span: .thisEvent, commit: false)
                }
                try store.commit()
                call.resolve()
            } catch {
                call.reject("Could not save", nil, error)
            }
        }
        if #available(iOS 17.0, *) {
            store.requestWriteOnlyAccessToEvents(completion: add)
        } else {
            store.requestAccess(to: .event, completion: add)
        }
    }
    private static func when(_ text: String) -> Date? {
        let read = DateFormatter()
        read.locale = Locale(identifier: "en_US_POSIX")
        if text.hasSuffix("Z") { read.timeZone = TimeZone(identifier: "UTC") }
        read.dateFormat = text.count == 8 ? "yyyyMMdd" : "yyyyMMdd'T'HHmmss"
        return read.date(from: text.replacingOccurrences(of: "Z", with: ""))
    }
    @objc func print(_ call: CAPPluginCall) {
        let html = call.getString("html") ?? "", title = call.getString("title") ?? "Phone Test"
        DispatchQueue.main.async {
            let info = UIPrintInfo(dictionary: nil)
            info.jobName = title
            info.outputType = .general
            let screen = UIPrintInteractionController.shared
            screen.printInfo = info
            let words = UIMarkupTextPrintFormatter(markupText: html)
            words.perPageContentInsets = UIEdgeInsets(top: 40, left: 36, bottom: 40, right: 36)
            screen.printFormatter = words
            screen.present(animated: true) { _, _, _ in }
            call.resolve()
        }
    }
    @objc func pdf(_ call: CAPPluginCall) {
        let html = call.getString("html") ?? "", title = call.getString("title") ?? "Phone Test"
        let name = ((call.getString("name") ?? "page.pdf") as NSString).lastPathComponent
        DispatchQueue.main.async {
            let words = UIMarkupTextPrintFormatter(markupText: html)
            words.perPageContentInsets = UIEdgeInsets(top: 40, left: 36, bottom: 40, right: 36)
            let pages = SheetRenderer()
            pages.addPrintFormatter(words, startingAtPageAt: 0)
            let data = NSMutableData(), count = pages.numberOfPages
            UIGraphicsBeginPDFContextToData(data, SheetRenderer.size, [kCGPDFContextTitle as String: title])
            pages.prepare(forDrawingPages: NSRange(location: 0, length: count))
            for page in 0..<count {
                UIGraphicsBeginPDFPage()
                pages.drawPage(at: page, in: SheetRenderer.size)
            }
            UIGraphicsEndPDFContext()
            do {
                guard count > 0, let box = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?.appendingPathComponent("out") else {
                    call.reject("No page made")
                    return
                }
                try FileManager.default.createDirectory(at: box, withIntermediateDirectories: true)
                let file = box.appendingPathComponent(name)
                try data.write(to: file, options: .atomic)
                call.resolve(["uri": file.absoluteString, "pages": count, "bytes": data.length])
            } catch {
                call.reject("No page made")
            }
        }
    }
    @objc func askNotify(_ call: CAPPluginCall) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { yes, _ in
            call.resolve(["granted": yes])
        }
    }
    @objc func jobStart(_ call: CAPPluginCall) {
        let id = call.getString("id") ?? "j", label = call.getString("label") ?? "Your job"
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            if self.jobs.isEmpty { self.began = Date() }
            self.jobs[id] = label
            self.keepGoing()
            call.resolve()
        }
    }
    @objc func jobEnd(_ call: CAPPluginCall) {
        let id = call.getString("id") ?? "j", ok = call.getBool("ok") ?? true, spare = call.getString("label") ?? "Your job"
        let wait = call.getBool("wait") ?? false, quiet = call.getBool("quiet") ?? false, all = call.getBool("all") ?? false
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            let label = self.jobs.removeValue(forKey: id) ?? spare
            if all { self.jobs.removeAll() }
            if !all, !quiet, UIApplication.shared.applicationState != .active {
                self.ping(ok ? "Your job has finished" : "Your job needs you",
                          ok ? "\(label) is ready. Tap to see it." : wait ? "\(label) is waiting for your yes. Tap to start it." : "\(label) didn't finish. Tap to see why.")
            }
            if self.jobs.isEmpty { self.letGo() }
            call.resolve()
        }
    }
    @objc func forget(_ call: CAPPluginCall) {
        let mark = (call.getString("mark") ?? "").filter { "abcdefghijklmnopqrstuvwxyz0123456789.".contains($0) }
        if mark.count > 1 { UserDefaults.standard.set(mark, forKey: "left") }
        tidy(olderThan: 0)
        DispatchQueue.main.async { [weak self] in
            self?.jobs.removeAll()
            self?.back()
            self?.letGo()
            call.resolve()
        }
    }
    private func keepGoing() {
        guard extra == .invalid else { return }
        nudge()
        extra = UIApplication.shared.beginBackgroundTask(withName: "job") { [weak self] in
            guard let self = self else { return }
            if let label = self.jobs.values.first, UIApplication.shared.applicationState != .active {
                self.ping("Your job should be done", "\(label) should be ready by now. Tap to look.", after: max(30, 120 - Date().timeIntervalSince(self.began)))
            }
            self.letGo()
        }
    }
    private func nudge() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            guard let self = self, self.extra != .invalid else { return }
            self.bridge?.webView?.evaluateJavaScript("0", completionHandler: nil)
            self.nudge()
        }
    }
    private func ping(_ title: String, _ words: String, after seconds: TimeInterval = 0) {
        let note = UNMutableNotificationContent()
        note.title = title
        note.body = words
        note.sound = .default
        let when = seconds > 0 ? UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false) : nil
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "ready", content: note, trigger: when))
    }
    private func letGo() {
        guard extra != .invalid else { return }
        let was = extra
        extra = .invalid
        UIApplication.shared.endBackgroundTask(was)
    }
}
private final class SheetRenderer: UIPrintPageRenderer {
    static let size = CGRect(x: 0, y: 0, width: 595.2, height: 841.8)
    override var paperRect: CGRect { SheetRenderer.size }
    override var printableRect: CGRect { SheetRenderer.size }
}
