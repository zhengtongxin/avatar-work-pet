import AppKit
import WebKit

/// Loads the hosted app on demand. No JS bridge or access to pet preferences.
final class MoyuWindow: NSObject, WKNavigationDelegate {
    private let home = URL(string: "https://moyu-app-alpha.vercel.app/")!
    private var window: NSWindow?
    private var web: WKWebView?

    func show() {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 760, height: 560), styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
            w.title = "Moyu"; w.minSize = NSSize(width: 340, height: 320); w.isReleasedWhenClosed = false
            let view = WKWebView(); view.navigationDelegate = self; w.contentView = view
            w.center(); _ = w.setFrameAutosaveName("MoyuWindow")
            window = w; web = view
        }
        NSApp.activate(ignoringOtherApps: true); window?.makeKeyAndOrderFront(nil)
        if web?.url == nil { web?.load(URLRequest(url: home)) }
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        let url = action.request.url
        let internalURL = url?.scheme == "https" && url?.host == home.host && (url?.port ?? 443) == 443
        if !internalURL, action.navigationType == .linkActivated, let url = url, url.scheme == "https" { NSWorkspace.shared.open(url) }
        decisionHandler(internalURL ? .allow : .cancel)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { failed(error) }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { failed(error) }
    private func failed(_ error: Error) {
        guard (error as NSError).code != NSURLErrorCancelled, let w = window, w.isVisible, w.attachedSheet == nil else { return }
        let alert = NSAlert(); alert.messageText = "Moyu couldn’t load"; alert.informativeText = "Your pet still works offline. Check your connection and try again."; alert.addButton(withTitle: "Retry"); alert.addButton(withTitle: "Cancel")
        alert.beginSheetModal(for: w) { [weak self] answer in if answer == .alertFirstButtonReturn, let self = self { self.web?.load(URLRequest(url: self.home)) } }
    }
}
