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
    for _ in 0..<3 { if let e = any(sf, ["xmark.circle.fill", "Close", "Continue", "Not Now", "Got It"], 1) { e.tap(); sleep(1) } else { break } }
    if any(sf, ["ShareButton", "Share"], 0.5) == nil { let pop = sf.otherElements["PopoverDismissRegion"]; if pop.exists { sf.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).tap(); sleep(1) }; if let m = any(sf, ["MoreMenuButton", "More", "PageFormatMenuButton", "Page Menu"], 3) { m.tap(); sleep(1) } else { dump(sf, "noshare") } }
    if let s = any(sf, ["ShareButton", "Share", "Share…"], 4) { s.tap(); sleep(3) } else { dump(sf, "menu") }
    var add = any(sf, ["Add to Home Screen"], 3)
    if add == nil {
      let m = sf.cells.matching(NSPredicate(format: "identifier == 'actionGroupCell' AND (label ==[c] 'More' OR label ==[c] 'View More')")).firstMatch
      if m.waitForExistence(timeout: 4) { print("FOUND second More"); m.tap(); sleep(3); add = any(sf, ["Add to Home Screen"], 3) }
    }
    for _ in 0..<4 where add == nil { sf.swipeUp(); sleep(1); add = any(sf, ["Add to Home Screen"], 2) }
    if add == nil { dump(sf, "sheet"); XCTFail("no add"); return }
    add!.tap(); sleep(10)
    let hosts = [sf, XCUIApplication(bundleIdentifier: "com.apple.AddToHomeScreen"), sb]
    var done = false
    for k in 0..<6 where !done {
      for a in hosts {
        let b = a.navigationBars.buttons["Add"].firstMatch
        if b.exists && b.isEnabled && b.isHittable { print("FOUND Add in bar, try \(k)"); b.tap(); done = true; break }
        let c = a.buttons.matching(NSPredicate(format: "label == 'Add'")).allElementsBoundByIndex.last(where: { $0.exists && $0.isEnabled && $0.isHittable })
        if let c = c { print("FOUND Add button, try \(k)"); c.tap(); done = true; break }
      }
      if !done { sleep(4) }
    }
    if !done { dump(sf, "addpanel"); XCTFail("no add button") }
    sleep(12)
    if sf.navigationBars["Add to Home Screen"].exists { dump(sf, "still-open") }
    XCUIDevice.shared.press(.home); sleep(4)
    print("ICON \(icon().exists)")
  }
  func icon() -> XCUIElement { sb.icons.matching(NSPredicate(format: "label BEGINSWITH 'Dark'")).firstMatch }
  func testLaunch() {
    XCUIDevice.shared.press(.home); sleep(1)
    let i = icon()
    for _ in 0..<3 { if i.exists && i.isHittable { break }; sb.swipeLeft(); sleep(2) }
    if !i.exists { dump(sb, "home"); XCTFail("no icon"); return }
    sleep(1); i.tap(); sleep(13)
  }
  func testRemove() {
    XCUIDevice.shared.press(.home); sleep(1)
    let i = icon(); if !i.isHittable { sb.swipeLeft(); sleep(1) }
    i.press(forDuration: 1.4); sleep(1)
    for n in ["Remove App", "Delete Bookmark", "Delete App", "Remove Bookmark", "Delete"] { if let e = any(sb, [n], 1) { e.tap(); sleep(1) } }
    for n in ["Delete App", "Delete Bookmark", "Delete"] { if let e = any(sb, [n], 1) { e.tap(); sleep(1) } }
    print("ICON LEFT \(i.exists)")
  }
}
