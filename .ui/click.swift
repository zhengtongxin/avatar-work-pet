import CoreGraphics
import Foundation
// click x y [option] : top-left coordinates
let a = CommandLine.arguments, p = CGPoint(x: Double(a[1])!, y: Double(a[2])!)
let opt = a.count > 3 && a[3] == "option"
if opt == false && a.count > 3 && a[3] == "key" { for d in [true, false] { CGEvent(keyboardEventSource: nil, virtualKey: 36, keyDown: d)!.post(tap: .cghidEventTap); usleep(80000) }; exit(0) }
func post(_ t: CGEventType, _ q: CGPoint) { let e = CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: q, mouseButton: .left)!; if opt { e.flags = .maskAlternate }; e.post(tap: .cghidEventTap); usleep(120000) }
post(.mouseMoved, p); post(.leftMouseDown, p)
if a.count > 5 && a[3] == "drag" { let q = CGPoint(x: p.x + Double(a[4])!, y: p.y + Double(a[5])!); for i in 1...8 { post(.leftMouseDragged, CGPoint(x: p.x + (q.x-p.x)*Double(i)/8, y: p.y + (q.y-p.y)*Double(i)/8)) }; post(.leftMouseUp, q) }
else { post(.leftMouseUp, p) }
