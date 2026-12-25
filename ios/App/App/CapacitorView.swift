import Capacitor
import SwiftUI
import UIKit
import WebKit
public struct CapacitorView: UIViewControllerRepresentable {
    public func makeUIViewController(context: Context) -> CAPBridgeViewController {
        PageViewController()
    }
    public func updateUIViewController(_ controller: CAPBridgeViewController, context: Context) {}
}
final class PageViewController: CAPBridgeViewController {
    private var cover: UIView?
    private var windows: NewWindows?
    override func capacitorDidLoad() {
        let phone = PhonePlugin()
        phone.onDrawn = { [weak self] in self?.lift() }
        bridge?.registerPluginInstance(phone)
        if let web = webView, let first = web.uiDelegate {
            windows = NewWindows(before: first) { [weak phone] action in phone?.shouldOverrideLoad(action)?.boolValue == true }
            web.uiDelegate = windows
        }
    }
    override func webView(with frame: CGRect, configuration: WKWebViewConfiguration) -> WKWebView {
        let web = NightWebView(frame: frame, configuration: configuration)
        web.onReload = { [weak self] in self?.putCover() }
        return web
    }
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(named: "Night") ?? .black
        putCover()
    }
    private func putCover() {
        guard cover == nil else { return }
        let night = UIColor(named: "Night") ?? .black
        let box = UIView(frame: view.bounds)
        box.backgroundColor = night
        box.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        box.isUserInteractionEnabled = false
        let mark = UIImageView(image: UIImage(named: "Mark"))
        mark.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(mark)
        view.addSubview(box)
        NSLayoutConstraint.activate([
            mark.widthAnchor.constraint(equalToConstant: 64),
            mark.heightAnchor.constraint(equalToConstant: 64),
            mark.centerXAnchor.constraint(equalTo: box.centerXAnchor),
            mark.centerYAnchor.constraint(equalTo: box.centerYAnchor)
        ])
        cover = box
        DispatchQueue.main.asyncAfter(deadline: .now() + 12) { [weak self, weak box] in
            if let mine = box, self?.cover === mine { self?.lift() }
        }
    }
    private func lift() {
        guard let box = cover else { return }
        cover = nil
        UIView.animate(withDuration: 0.18, delay: 0.06, options: [], animations: { box.alpha = 0 }, completion: { _ in box.removeFromSuperview() })
    }
}
final class NightWebView: WKWebView {
    var onReload: (() -> Void)?
    override var isOpaque: Bool {
        get { super.isOpaque }
        set { super.isOpaque = false }
    }
    @discardableResult
    override func reload() -> WKNavigation? {
        onReload?()
        return super.reload()
    }
}
final class NewWindows: NSObject, WKUIDelegate {
    nonisolated(unsafe) private let before: WKUIDelegate
    private let handled: (WKNavigationAction) -> Bool
    init(before: WKUIDelegate, handled: @escaping (WKNavigationAction) -> Bool) {
        self.before = before
        self.handled = handled
    }
    override func responds(to selector: Selector!) -> Bool {
        super.responds(to: selector) || before.responds(to: selector)
    }
    override func forwardingTarget(for selector: Selector!) -> Any? {
        before.responds(to: selector) ? before : super.forwardingTarget(for: selector)
    }
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if handled(navigationAction) { return nil }
        return before.webView?(webView, createWebViewWith: configuration, for: navigationAction, windowFeatures: windowFeatures)
    }
}
