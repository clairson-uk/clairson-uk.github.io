import XCTest
final class UITests: XCTestCase {
  let app = XCUIApplication(bundleIdentifier: "test.phone.app"), sb = XCUIApplication(bundleIdentifier: "com.apple.springboard"), sf = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
  override func setUp() { continueAfterFailure = true }
  func ok(_ n: String, _ c: Bool, _ x: String = "") { print("CHECK \(c ? "ok  " : "FAIL") \(n)\(c ? "" : "  [" + x.replacingOccurrences(of: "\n", with: " ").prefix(300) + "]")") }
  func shot(_ n: String) { try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/shots/\(n).png")) }
  func see(_ a: XCUIApplication, _ t: String, _ w: Double = 8) -> Bool { a.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", t)).firstMatch.waitForExistence(timeout: w) }
  func press(_ t: String) { let b = app.webViews.buttons[t].firstMatch; if b.waitForExistence(timeout: 8) { b.tap() } else { print("CHECK FAIL button \(t) is there  []") } }
  func allow(_ names: [String], _ w: Double = 6) -> String { let end = Date().addingTimeInterval(w); repeat { for a in [sb, app] { for n in names { let b = a.alerts.buttons.matching(NSPredicate(format: "label ==[c] %@", n)).firstMatch; if b.exists { let t = a.alerts.firstMatch.label; b.tap(); return t + " > " + n } } }; usleep(300000) } while Date() < end; return "" }
  func sheetUp(_ w: Double = 30) -> Bool { let end = Date().addingTimeInterval(w); repeat { for e in [app.otherElements["ActivityListView"], app.collectionViews["ActivityListView"], app.navigationBars["UIActivityContentView"], app.buttons["header.closeButton"]] { if e.firstMatch.exists { return true } }; usleep(500000) } while Date() < end; return false }
  func ready() -> Bool { app.webViews.staticTexts["Phone Test page"].firstMatch.waitForExistence(timeout: 25) }
  func icon() -> XCUIElement { sb.icons["Phone Test"].firstMatch }
  func testOpen() { XCUIDevice.shared.press(.home); sleep(1); let i = icon(); for _ in 0..<3 { if i.exists && i.isHittable { break }; sb.swipeLeft(); sleep(2) }; if !i.exists { print(sb.debugDescription); ok("the icon is on the home screen", false); return }; sleep(1); i.tap(); sleep(10); shot("opened") }
  // coming back to an app that's already open; and coming back after the phone has thrown the page away to save memory
  func again(_ thrown: Bool) {
    app.launch(); let r = ready(); ok("open, ready to leave", r); sleep(2); XCUIDevice.shared.press(.home); sleep(3); let i = icon(); for _ in 0..<3 { if i.exists && i.isHittable { break }; sb.swipeLeft(); sleep(2) }
    if thrown { FileManager.default.createFile(atPath: "/tmp/shots/throw", contents: Data()); sleep(6) }
    i.tap(); sleep(2); shot(thrown ? "thrown" : "again"); ok(thrown ? "the page was thrown away: it comes back by itself" : "back where they were", ready(), app.debugDescription); sleep(3)
  }
  func testAgain() { again(false) }
  func testThrown() { again(true) }
  func testInside() {
    app.launch(); ok("the page opens in the app", ready(), app.debugDescription); sleep(1); press("Tell size"); sleep(1)
    let s = app.webViews.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'size'")).firstMatch.label; print("SIZE \(s)"); shot("page")
    ok("it knows it is in an app", s.contains("app true"), s); ok("it fills the screen, corners and notch known", s.contains(" top ") && !s.contains("top 0px"), s)
    press("Save picture"); let a = allow(["Allow", "Allow Access to All Photos", "OK", "Add Photos Only"]); print("ASKED \(a)"); ok("a picture saves to photos", see(app, "Picture saved to your phone"), app.debugDescription); shot("saved")
    sleep(4); press("Save video"); ok("a video saves to photos", see(app, "Video saved to your phone", 12), app.debugDescription); sleep(4)
    press("Share picture"); let sh = sheetUp(); sleep(3); shot("share"); ok("the share sheet opens", sh, app.debugDescription); for y in [0.04, 0.2, 0.3] { if app.webViews.staticTexts["share: AbortError"].firstMatch.exists { print("SHARE closed before a tap at \(y)"); break }; app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: y)).tap(); sleep(3) }; ok("a tap beside it closes the share sheet", see(app, "share: AbortError", 4))
    press("Tell size"); ok("the next tap counts", see(app, "size ", 5), app.webViews.staticTexts.allElementsBoundByIndex.map { $0.label }.joined(separator: " | "))
    press("Print page"); let p = see(app, "Paper Size", 25); sleep(2); shot("print"); ok("the printer screen opens", p, app.debugDescription); closeSheet()
    ok("back on the page after all that", app.webViews.buttons["Pay link"].firstMatch.waitForExistence(timeout: 6) && app.webViews.buttons["Pay link"].firstMatch.isHittable, app.debugDescription)
    press("Pay link"); ok("a paying page is stopped, and it says so", see(app, "aren't sold in the app"), app.debugDescription); shot("pay"); ok("and we are still here", app.state == .runningForeground && app.webViews.buttons["Pay link"].exists); sleep(4)
    // the second one is asked for from a frame, where only the app itself can stop it, not our script. Until 25 Dec 2026 both got out to Safari and an old message made this look fine
    for (b, n) in [("Buy link", "a buying link in a new window"), ("Buy in a frame", "a buying link our script can't see")] {
      ok("the last message has gone", !see(app, "aren't sold in the app", 1)); press(b); let told = see(app, "aren't sold in the app"); sleep(5); let out = sf.state == .runningForeground; shot(b == "Buy link" ? "buy" : "buy-frame")
      ok("\(n) is stopped", !out && app.state == .runningForeground, "Safari came up"); ok("and it says so", told); if out { app.activate(); sleep(2) }
    }
    press("Leave plan"); let lv = sf.wait(for: .runningForeground, timeout: 12); sleep(2); shot("leave"); ok("leaving a plan opens in the browser", lv); let bk = sb.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Phone Test' OR label CONTAINS[c] 'Return to'")).firstMatch; print("AWAY back button in the corner: \(bk.exists) \(bk.exists ? bk.label : "")"); if bk.exists && bk.isHittable { bk.tap() } else { app.activate() }; ok("and one tap brings them back to where they were", app.wait(for: .runningForeground, timeout: 10) && app.webViews.buttons["Leave plan"].firstMatch.waitForExistence(timeout: 8)); sleep(1)
    press("Send email"); let m = see(app, "no email app on this phone", 6); shot("mail"); ok("no email app: it says what to do", m || app.state != .runningForeground); app.activate(); sleep(4)
    press("Ask me"); let q = allow(["OK"]); ok("a yes or no question works", !q.isEmpty && see(app, "said yes", 5), q)
    press("Copy words"); ok("copying works", app.webViews.staticTexts["copied"].firstMatch.waitForExistence(timeout: 8)); press("Use camera"); let k = allow(["Allow", "OK"], 5); let k2 = allow(["Allow", "OK"], 3); sleep(1); print("CAMERA \(k) | \(k2) | \(app.webViews.staticTexts.allElementsBoundByIndex.map { $0.label }.filter { $0.hasPrefix("camera") })"); shot("camera")
    let f = app.webViews.textFields["Type here"].firstMatch; if f.waitForExistence(timeout: 5) { f.tap(); sleep(2); f.typeText("hello"); sleep(1); shot("keyboard"); ok("typing works and the box stays in view", (f.value as? String ?? "").contains("hello") && f.isHittable && app.keyboards.count > 0, "\(f.value ?? "")") }
    if app.keyboards.buttons["Return"].exists { app.keyboards.buttons["Return"].tap() } else { app.webViews.staticTexts["Phone Test page"].firstMatch.tap() }; sleep(2)
    let fi = app.webViews.buttons["Choose a file"].firstMatch.exists ? app.webViews.buttons["Choose a file"].firstMatch : app.webViews.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'Choose'")).firstMatch; if fi.exists { fi.tap() }; let fp = see(app, "Photo Library", 12); sleep(1); shot("file"); ok("choosing a photo offers the photo library", fp, app.debugDescription); app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.92)).tap(); sleep(2)
    XCUIDevice.shared.orientation = .landscapeLeft; sleep(3); press("Tell size"); sleep(1); let l = app.webViews.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'size'")).firstMatch.label; print("SIDEWAYS \(l)"); shot("sideways"); XCUIDevice.shared.orientation = .portrait; sleep(3); shot("upright")
    press("Other page"); let o = sf.wait(for: .runningForeground, timeout: 12); sleep(2); shot("other"); ok("another page of the site opens in the browser", o); app.activate(); sleep(2); ok("and the app is where they left it", app.webViews.buttons["Other page"].firstMatch.waitForExistence(timeout: 8))
    press("Outside page"); let u = sf.wait(for: .runningForeground, timeout: 12); ok("a new-window link opens in the browser", u); app.activate(); ok("still alive at the end", app.wait(for: .runningForeground, timeout: 15))
  }
  func testCalendar() {
    app.launch(); ok("ready for the calendar", ready()); sleep(1); press("Save calendar"); let c = see(app, "Add 2 dates to your calendar?", 8); shot("calendar"); ok("the calendar: it asks first", c, app.webViews.staticTexts.allElementsBoundByIndex.map { $0.label }.joined(separator: " | "))
    let ad = app.webViews.buttons["Add"].firstMatch; if ad.exists { ad.tap() }; sleep(1); shot("calendar-ask"); let ca = allow(["Add Events Only", "Allow Add Only", "Allow", "OK"], 12); print("ASKED \(ca)"); ok("then the dates are in the phone's calendar", see(app, "2 dates are in your calendar", 12), app.webViews.staticTexts.allElementsBoundByIndex.map { $0.label }.joined(separator: " | ") + sb.alerts.allElementsBoundByIndex.map { $0.debugDescription }.joined()); shot("calendar-in")
    let cal = XCUIApplication(bundleIdentifier: "com.apple.mobilecal"); cal.launch(); sleep(3); for n in ["Continue", "Not Now", "Don’t Allow", "Allow While Using App"] { let b = cal.buttons[n].firstMatch; if b.exists { b.tap(); sleep(1) } }; _ = allow(["Don’t Allow", "Not Now"], 3); shot("calendar-app"); app.activate()
  }
  func closeSheet() { for n in ["header.closeButton", "Close", "Cancel", "Done"] { let b = app.buttons[n].firstMatch; if b.exists && b.isHittable { b.tap(); sleep(2); return } }; app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.04)).tap(); sleep(2); if !app.webViews.buttons["Tell size"].firstMatch.isHittable { app.swipeDown(velocity: .fast); sleep(2) } }
  func testPing() {
    app.launch(); ok("ready for a job", ready()); press("Start job"); let y = app.buttons["Yes please"].firstMatch; ok("it offers a ping in the app's own words", y.waitForExistence(timeout: 8)); shot("ping"); if y.exists { y.tap() }; let a = allow(["Allow"], 8); shot("ping-ask"); ok("then the phone asks", !a.isEmpty, app.debugDescription); sleep(16)
    ok("no ping while they are looking", !see(sb, "Your job has finished", 1)); press("Start job"); sleep(1); XCUIDevice.shared.press(.home); print("AWAY"); let d = see(sb, "Your job has finished", 28); shot("pinged"); ok("app closed: the ping comes when it's done", d, sb.debugDescription)
    let n = sb.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'Your job has finished'")).firstMatch; if n.exists && n.isHittable { n.tap() } else { app.activate() }; ok("back in the app, the answer is there", app.wait(for: .runningForeground, timeout: 10) && see(app, "job done", 8), app.debugDescription); shot("back")
  }
  func testPingAgain() { app.launch(); ok("ready for another job", ready()); press("Start job"); sleep(1); XCUIDevice.shared.press(.home); let t = Date(), d = see(sb, "Your job has finished", 28); print("PING \(Int(Date().timeIntervalSince(t))) seconds after leaving"); ok("app closed, once more: the ping comes when it's done", d, sb.debugDescription); app.activate(); sleep(1) }
  func testLong() {
    app.launch(); ok("ready for a long job", ready()); press("Slow one"); sleep(5); let y = app.buttons["Not now"].firstMatch; if y.exists { y.tap() }; sleep(1); XCUIDevice.shared.press(.home); let t = Date(), d = see(sb, "Your job should be done", 170); print("LONG \(Int(Date().timeIntervalSince(t))) seconds"); shot("long"); ok("a job longer than the phone allows still gets a ping", d, sb.debugDescription); app.activate(); ok("and the app is still there", ready())
  }
  // a page opened to be read first: it shows inside the app, prints, and Back returns to where they were
  func testReader() {
    app.launch(); ok("ready for a page to read", ready()); press("Read a page"); ok("the page shows inside the app", see(app, "A page to read first", 8), app.debugDescription); shot("reader")
    press("Print it"); let p = see(app, "Paper Size", 25); sleep(2); shot("reader-print"); ok("it goes to the printer screen", p, app.debugDescription); closeSheet(); sleep(2)
    press("Share"); let sh = sheetUp(); sleep(3); shot("reader-share"); ok("Share sends the page with the phone's share sheet", sh, app.debugDescription); print("SHARE says it is a PDF: \(see(app, "PDF", 3))"); closeSheet(); sleep(2)
    press("← Back"); sleep(1); ok("back closes it", !see(app, "A page to read first", 2) && see(app, "Phone Test page", 5), app.debugDescription); shot("reader-back")
  }
  // two people, one phone: what's left of the first when they've signed out
  func who(_ t: String, _ w: Double = 10) -> Bool { app.webViews.staticTexts.matching(NSPredicate(format: "label == %@", t)).firstMatch.waitForExistence(timeout: w) }
  func whoNow() -> String { for n in ["hello Ann", "hello Bob", "nobody is signed in"] where app.webViews.staticTexts[n].firstMatch.exists { return n }; return "?" }
  func again() { app.terminate(); sleep(1); app.launch(); _ = ready(); sleep(1) }
  func testLeave() {
    let none = "nobody is signed in"; app.launch(); ok("ready for two people", ready()); press("Ann signs in"); ok("Ann signs in", who("hello Ann"), whoNow()); sleep(1); press("Slow one"); sleep(5); let y = app.buttons["Not now"].firstMatch; if y.exists { y.tap() }; sleep(1)
    press("Sign out"); ok("Ann signs out with a long job still running", who(none), whoNow()); XCUIDevice.shared.press(.home); let p = see(sb, "Your job", 150); ok("no ping ever comes for her job", !p, sb.debugDescription); again(); ok("closed and opened again: nobody", whoNow() == none, whoNow())
    press("Ann signs in"); _ = who("hello Ann"); sleep(8); press("Old sign out"); usleep(300000); again(); print("LEAVE the app closed at once after signing out, without our fix: \(whoNow())"); if whoNow() != none { press("Old sign out"); _ = who(none); sleep(8) }
    press("Ann signs in"); _ = who("hello Ann"); sleep(8); press("Sign out"); usleep(300000); again(); print("LEAVE the app closed at once after signing out, with it: \(whoNow())"); ok("closed at once after signing out: still nobody", whoNow() == none, whoNow()); again(); ok("and once more", whoNow() == none, whoNow()); shot("left")
    press("Bob signs in"); ok("Bob signs in on the same phone", who("hello Bob"), whoNow()); sleep(8); again(); ok("and he stays signed in", whoNow() == "hello Bob", whoNow()); press("Sign out"); _ = who(none); sleep(1); press("Ann signs in"); _ = who("hello Ann"); sleep(8); again(); ok("Ann can come back, and stays", whoNow() == "hello Ann", whoNow()); press("Sign out"); _ = who(none)
  }
  func testBigText() { app.launch(); ok("opens with the phone's biggest text", ready()); sleep(1); press("Tell size"); sleep(1); print("BIG \(app.webViews.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'size'")).firstMatch.label)"); shot("bigtext") }
  func testOffline() { ok("no internet: our own screen", see(app, "No internet here", 20), app.debugDescription); shot("offline") }
  func testBackOnline() { ok("it opens by itself when the internet is back", ready(), app.debugDescription); shot("online") }
}
