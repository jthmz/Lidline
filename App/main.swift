import Cocoa
import WebKit

let smoke = CommandLine.arguments.contains("--smoke-test")

struct Reading: Encodable {
    var enabled = false, active = false, busy = false, conflict = false
    var ac: Bool? = nil
    var closed: Bool? = nil
    var battery: Int? = nil
    var sleepOverride = false
    var welcomed = UserDefaults.standard.bool(forKey: "welcomed")
    var error = ""
    enum CodingKeys: String, CodingKey {
        case enabled, active, busy, conflict, ac, closed, battery, error, welcomed
        case sleepOverride = "override"
    }
}

func command(_ path: String, _ args: [String]) -> String? {
    let task = Process(), pipe = Pipe()
    task.executableURL = URL(fileURLWithPath: path)
    task.arguments = args
    task.standardOutput = pipe
    task.standardError = FileHandle.nullDevice
    task.environment = ["LC_ALL": "C", "PATH": "/usr/bin:/bin:/usr/sbin:/sbin"]
    do { try task.run() } catch { return nil }
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    task.waitUntilExit()
    return task.terminationStatus == 0 ? String(data: data, encoding: .utf8) : nil
}

func readState() -> Reading {
    var s = Reading()
    s.enabled = FileManager.default.fileExists(atPath: "/Library/LaunchDaemons/app.lidline.power.plist")
    let info = command("/usr/bin/pmset", ["-g", "batt"]) ?? ""
    if info.contains("'AC Power'") { s.ac = true }
    if info.contains("'Battery Power'") { s.ac = false }
    if let row = info.components(separatedBy:"\n").first(where: { $0.contains("InternalBattery") }),
       let range = row.range(of: #"[0-9]{1,3}%"#, options: .regularExpression) {
        s.battery = Int(row[range].dropLast())
    }
    let sensor = command("/usr/sbin/ioreg", ["-r","-k","AppleClamshellState","-d","1"]) ?? ""
    if sensor.contains("\"AppleClamshellState\" = Yes") { s.closed = true }
    if sensor.contains("\"AppleClamshellState\" = No") { s.closed = false }
    let status = command("/usr/bin/pmset", ["-g"]) ?? ""
    s.sleepOverride = status.range(of: #"SleepDisabled\s+1\b"#, options: .regularExpression) != nil
    s.conflict = !s.enabled && s.sleepOverride
    if s.enabled {
        let state = command("/bin/launchctl", ["print","system/app.lidline.power"]) ?? ""
        s.active = state.contains("state = running") && s.sleepOverride
    }
    return s
}

// Input is always one of two scripts embedded at build time. Web content cannot supply shell text.
func authorize(_ install: Bool) -> Bool {
    let script = install ? installScript : removeScript
    let source = """
    on run argv
        do shell script (item 1 of argv) with administrator privileges
    end run
    """
    return command("/usr/bin/osascript", ["-e",source,script]) != nil
}

final class Lidline: NSObject, NSApplicationDelegate, WKScriptMessageHandler, WKNavigationDelegate {
    var window: NSWindow!
    var web: WKWebView!
    var timer: Timer?
    let worker = DispatchQueue(label:"app.lidline.readings",qos:.utility)
    var updating=false, ready=false
    var last = Reading()
    var message = ""

    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu=NSMenu(), appItem=NSMenuItem(), actions=NSMenu()
        menu.addItem(appItem)
        actions.addItem(withTitle:"About Lidline",action:#selector(NSApplication.orderFrontStandardAboutPanel(_:)),keyEquivalent:"")
        actions.addItem(.separator())
        actions.addItem(withTitle:"Quit Lidline",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        appItem.submenu=actions
        NSApp.mainMenu=menu
        let config=WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.userContentController.add(self,name:"lidline")
        web=WKWebView(frame:.zero,configuration:config)
        web.navigationDelegate=self
        window=NSWindow(contentRect:NSRect(x:0,y:0,width:800,height:629),
                        styleMask:[.titled,.closable,.miniaturizable,.resizable],
                        backing:.buffered,defer:false)
        window.title="Lidline"
        window.appearance=NSAppearance(named:.darkAqua)
        window.isReleasedWhenClosed=false
        window.contentMinSize=NSSize(width:625,height:595)
        window.contentView=web
        window.center()
        if smoke {
            DispatchQueue.main.asyncAfter(deadline:.now()+25) {
                print("Timed out waiting for native and WebKit bridge")
                exit(1)
            }
        }
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps:true)
        web.loadHTMLString(page,baseURL:nil)
        timer=Timer.scheduledTimer(withTimeInterval:4,repeats:true){[weak self] _ in self?.refresh()}
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication) -> Bool { true }

    func webView(_ webView:WKWebView, decidePolicyFor navigationAction:WKNavigationAction,
                 decisionHandler:@escaping (WKNavigationActionPolicy)->Void) {
        let url=navigationAction.request.url?.absoluteString
        decisionHandler(url=="about:blank" && !ready ? .allow : .cancel)
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive event:WKScriptMessage) {
        guard event.frameInfo.isMainFrame, let action=event.body as? String else {return}
        if action=="ready" { ready=true; refresh(); return }
        if action=="welcomed" && !smoke { UserDefaults.standard.set(true,forKey:"welcomed"); return }
        guard !smoke, ready, !updating, action=="install" || action=="remove" else {return}
        let install = action=="install"
        guard last.enabled != install else {return}
        if install && (last.conflict || last.ac != true || (last.battery ?? 0)<15) {return}
        let alert=NSAlert()
        alert.messageText = install ? "Enable closed-lid mode?" : "Restore normal sleep?"
        alert.informativeText = install ?
            "Lidline installs a system helper for all users. While plugged in with 15% charge or more, the Mac stays awake even after you quit the app. Lock your screen and keep the Mac ventilated. Turn this off before packing it away." :
            "The helper will be removed. Your Mac can sleep immediately if the lid is closed."
        alert.addButton(withTitle:install ? "Enable" : "Remove helper")
        alert.addButton(withTitle:"Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else {return}
        updating=true
        last.busy=true
        message=""
        publish()
        worker.async {
            let ok=authorize(install)
            let value=readState()
            DispatchQueue.main.async {
                self.updating=false
                self.last=value
                if !ok || value.enabled != install {
                    self.message="Change canceled or unsuccessful. Check administrator approval and power, then retry."
                }
                self.publish()
            }
        }
    }

    func refresh() {
        guard ready, !updating else {return}
        worker.async {
            let value=readState()
            DispatchQueue.main.async {
                if !self.updating { self.last=value; self.publish() }
            }
        }
    }
    func publish() {
        last.error=message
        guard let data=try? JSONEncoder().encode(last), let json=String(data:data,encoding:.utf8) else {return}
        web.evaluateJavaScript("window.report(\(json))",completionHandler:nil)
        if smoke {
            web.evaluateJavaScript("""
            (document.getElementById('platform').textContent === 'This Mac' &&
             document.getElementById('simulate').hidden &&
             document.getElementById('headline').textContent.length > 0 &&
             document.getElementById('sky').getContext('2d').getImageData(10,10,1,1).data[3] > 0)
            """) { value, error in
                guard error == nil, value as? Bool == true else { exit(2) }
                print("Native window, local readings and WebKit panel loaded.")
                exit(0)
            }
        }
    }
}
let app=NSApplication.shared
let delegate=Lidline()
app.delegate=delegate
app.setActivationPolicy(.regular)
app.run()
