// AttributeScopes.AppKitAttributes: converting NSAttributedString to and from AttributedString with \.appKit, and
// naming AppKit attributes through dynamic member lookup, under Darling.
import AppKit

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

let font = NSFont.systemFont(ofSize: 13)
let color = NSColor.red
let ns = NSMutableAttributedString(string: "ab")
ns.addAttribute(NSAttributedString.Key(rawValue: "NSFont"), value: font, range: NSRange(location: 0, length: 1))
ns.addAttribute(NSAttributedString.Key(rawValue: "NSColor"), value: color, range: NSRange(location: 1, length: 1))
ns.addAttribute(NSAttributedString.Key(rawValue: "NSKern"), value: 1.5, range: NSRange(location: 0, length: 2))

let converted = try AttributedString(ns, including: \.appKit)
let runs = Array(converted.runs)
check(runs.count == 2, "one run per attribute change")
check(runs.first?.appKit.font == font && runs.first?.appKit.foregroundColor == nil, "font converts")
check(runs.last?.appKit.foregroundColor == color && runs.last?.font == nil, "foreground color converts")
check(runs.allSatisfy { $0.appKit.kern == 1.5 }, "kern converts from NSNumber")
check(try AttributedString(ns, including: \.foundation).runs.count == 1, "the Foundation scope drops AppKit attributes")

var container = AttributeContainer()
container.appKit.toolTip = "tip"
container.appKit.superscript = 1
let back = NSAttributedString(AttributedString("x", attributes: container))
check(back.attribute(NSAttributedString.Key(rawValue: "NSToolTip"), at: 0, effectiveRange: nil) as? String == "tip",
      "tool tip converts back")
check(back.attribute(NSAttributedString.Key(rawValue: "NSSuperScript"), at: 0, effectiveRange: nil) as? Int == 1,
      "superscript converts back")

exit(failures == 0 ? 0 : 1)
