// AttributeScopes.AppKitAttributes: AppKit's NSAttributedString attributes as AttributedString keys, so that
// `\.appKit` selects them when converting between NSAttributedString and AttributedString, and
// `AttributeContainer().appKit.font` and the like name them. Written for Darling from the public API.
//
// Each name is the raw value of the matching NSAttributedString.Key constant of Darling's AppKit (pinned by
// cocotron's tests/appkit-attribute-key-values.m). underlineStyle and strikethroughStyle are missing: their
// value type, NSUnderlineStyle, is not a named type in Darling's AppKit headers.

import Foundation

@available(macOS 12, *)
extension AttributeScopes {
    public var appKit: AppKitAttributes.Type { AppKitAttributes.self }

    public struct AppKitAttributes: AttributeScope {
        public let font: FontAttribute
        public let paragraphStyle: ParagraphStyleAttribute
        public let foregroundColor: ForegroundColorAttribute
        public let backgroundColor: BackgroundColorAttribute
        public let ligature: LigatureAttribute
        public let kern: KernAttribute
        public let strokeColor: StrokeColorAttribute
        public let strokeWidth: StrokeWidthAttribute
        public let shadow: ShadowAttribute
        public let attachment: AttachmentAttribute
        public let baselineOffset: BaselineOffsetAttribute
        public let underlineColor: UnderlineColorAttribute
        public let strikethroughColor: StrikethroughColorAttribute
        public let obliqueness: ObliquenessAttribute
        public let expansion: ExpansionAttribute
        public let toolTip: ToolTipAttribute
        public let superscript: SuperscriptAttribute
        public let cursor: CursorAttribute
        public let foundation: FoundationAttributes
    }
}

@available(macOS 12, *)
extension AttributeScopes.AppKitAttributes {
    public enum FontAttribute: AttributedStringKey {
        public typealias Value = NSFont
        public static let name = "NSFont"
    }

    public enum ParagraphStyleAttribute: AttributedStringKey {
        public typealias Value = NSParagraphStyle
        public static let name = "NSParagraphStyle"
    }

    public enum ForegroundColorAttribute: AttributedStringKey {
        public typealias Value = NSColor
        public static let name = "NSColor"
    }

    public enum BackgroundColorAttribute: AttributedStringKey {
        public typealias Value = NSColor
        public static let name = "NSBackgroundColor"
    }

    public enum LigatureAttribute: AttributedStringKey {
        public typealias Value = Int
        public static let name = "NSLigature"
    }

    public enum KernAttribute: AttributedStringKey {
        public typealias Value = Double
        public static let name = "NSKern"
    }

    public enum StrokeColorAttribute: AttributedStringKey {
        public typealias Value = NSColor
        public static let name = "NSStrokeColor"
    }

    public enum StrokeWidthAttribute: AttributedStringKey {
        public typealias Value = Double
        public static let name = "NSStrokeWidth"
    }

    public enum ShadowAttribute: AttributedStringKey {
        public typealias Value = NSShadow
        public static let name = "NSShadow"
    }

    public enum AttachmentAttribute: AttributedStringKey {
        public typealias Value = NSTextAttachment
        public static let name = "NSAttachment"
    }

    public enum BaselineOffsetAttribute: AttributedStringKey {
        public typealias Value = Double
        public static let name = "NSBaselineOffset"
    }

    public enum UnderlineColorAttribute: AttributedStringKey {
        public typealias Value = NSColor
        public static let name = "NSUnderlineColor"
    }

    public enum StrikethroughColorAttribute: AttributedStringKey {
        public typealias Value = NSColor
        public static let name = "NSStrikethroughColor"
    }

    public enum ObliquenessAttribute: AttributedStringKey {
        public typealias Value = Double
        public static let name = "NSObliqueness"
    }

    public enum ExpansionAttribute: AttributedStringKey {
        public typealias Value = Double
        public static let name = "NSExpansion"
    }

    public enum ToolTipAttribute: AttributedStringKey {
        public typealias Value = String
        public static let name = "NSToolTip"
    }

    public enum SuperscriptAttribute: AttributedStringKey {
        public typealias Value = Int
        public static let name = "NSSuperScript"
    }

    public enum CursorAttribute: AttributedStringKey {
        public typealias Value = NSCursor
        public static let name = "NSCursor"
    }
}

@available(macOS 12, *)
extension AttributeDynamicLookup {
    public subscript<T: AttributedStringKey>(
        dynamicMember keyPath: KeyPath<AttributeScopes.AppKitAttributes, T>
    ) -> T {
        return self[T.self]
    }
}
