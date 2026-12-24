import XCTest
final class UITests: XCTestCase {
  let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard"), sf = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
  override func setUp() { continueAfterFailure = true }
  func any(_ a: XCUIApplication, _ names: [String], _ wait: Double = 3) -> XCUIElement? {
    let end = Date().addingTimeInterval(wait)
    repeat { for n in names { for q in [a.buttons, a.cells, a.menuItems, a.staticTexts, a.otherElements] { let e = q.matching(NSPredicate(format: "label ==[c] %@ OR identifier ==[c] %@", n, n)).firstMatch; if e.exists && e.isHittable { print("FOUND \(n)"); return e } } } } while Date() < end
    print("NOT FOUND \(names)"); return nil
  }
  func dump(_ a: XCUIApplication, _ t: String) { print("DUMP \(t) BEGIN\n\(a.debugDescription)\nDUMP \(t) END") }
  func testAdd() {
    sf.activate(); sleep(3)
    for n in ["Continue", "Not Now", "Close", "Got It", "OK"] { if let e = any(sf, [n], 0.6) { e.tap(); sleep(1) } }
    if any(sf, ["ShareButton", "Share"], 2) == nil { if let m = any(sf, ["MoreMenuButton", "More", "PageFormatMenuButton", "Page Menu"], 3) { m.tap(); sleep(1) } else { dump(sf, "noshare") } }
    if let s = any(sf, ["ShareButton", "Share", "Share…"], 4) { s.tap(); sleep(3) } else { dump(sf, "menu") }
    var add = any(sf, ["Add to Home Screen"], 3)
    if add == nil, let v = any(sf, ["View More", "More", "Show More"], 1) { v.tap(); sleep(2); add = any(sf, ["Add to Home Screen"], 2) }
    for _ in 0..<4 where add == nil { sf.swipeUp(); sleep(1); add = any(sf, ["Add to Home Screen"], 2) }
    if add == nil { dump(sf, "sheet"); XCTFail("no add"); return }
    add!.tap(); sleep(3)
    if let a = any(sf, ["Add"], 5) { a.tap(); sleep(4) } else { dump(sf, "addpanel"); XCTFail("no add button") }
    XCUIDevice.shared.press(.home); sleep(2)
    print("ICON \(sb.icons["Dark Test"].exists)")
  }
  func testLaunch() {
    XCUIDevice.shared.press(.home); sleep(1)
    let i = sb.icons["Dark Test"]
    if !i.waitForExistence(timeout: 3) || !i.isHittable { sb.swipeLeft(); sleep(1) }
    if !i.exists { dump(sb, "home"); XCTFail("no icon"); return }
    sleep(1); i.tap(); sleep(6)
  }
  func testRemove() {
    XCUIDevice.shared.press(.home); sleep(1)
    let i = sb.icons["Dark Test"]; if !i.isHittable { sb.swipeLeft(); sleep(1) }
    i.press(forDuration: 1.4); sleep(1)
    for n in ["Remove App", "Delete Bookmark", "Delete App", "Remove Bookmark", "Delete"] { if let e = any(sb, [n], 1) { e.tap(); sleep(1) } }
    for n in ["Delete App", "Delete Bookmark", "Delete"] { if let e = any(sb, [n], 1) { e.tap(); sleep(1) } }
    print("ICON LEFT \(i.exists)")
  }
}
