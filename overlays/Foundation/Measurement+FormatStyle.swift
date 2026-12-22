// Measurement.FormatStyle and MeasurementFormatUnitUsage of the macOS 12 SDK, written for Darling
// (https://developer.apple.com/documentation/foundation/measurement/formatstyle).
//
// The value is formatted with FloatingPointFormatStyle in the style's locale, the unit with its symbol. Unit names
// for the wide width and conversion to the locale's preferred unit for a usage need CLDR unit data that this
// Foundation does not have yet, so every width shows the symbol and every usage keeps the provided unit.

@available(macOS 12.0, *)
public struct MeasurementFormatUnitUsage<UnitType: Dimension>: Codable, Hashable, Sendable {
    let usage: String

    /// The unit the locale prefers for the dimension in general.
    public static var general: Self { Self(usage: "default") }

    /// The unit the measurement already has.
    public static var asProvided: Self { Self(usage: "asProvided") }
}

@available(macOS 12.0, *)
extension Measurement where UnitType: Dimension {
    public struct FormatStyle: Foundation.FormatStyle, Sendable {
        public struct UnitWidth: Codable, Hashable, Sendable {
            let width: String

            /// The full unit name, such as "kilometers".
            public static var wide: Self { Self(width: "wide") }

            /// The abbreviated unit, such as "km".
            public static var abbreviated: Self { Self(width: "abbreviated") }

            /// The shortest form of the unit, such as "km" without a space before it.
            public static var narrow: Self { Self(width: "narrow") }
        }

        public var width: UnitWidth
        public var locale: Locale
        public var usage: MeasurementFormatUnitUsage<UnitType>?
        public var numberFormatStyle: FloatingPointFormatStyle<Double>?
        public var hidesScaleName: Bool = false

        public init(width: UnitWidth, locale: Locale = .autoupdatingCurrent,
                    usage: MeasurementFormatUnitUsage<UnitType> = .general,
                    numberFormatStyle: FloatingPointFormatStyle<Double>? = nil) {
            self.width = width
            self.locale = locale
            self.usage = usage
            self.numberFormatStyle = numberFormatStyle
        }

        public func format(_ measurement: Measurement<UnitType>) -> String {
            let number = (numberFormatStyle ?? FloatingPointFormatStyle<Double>()).locale(locale).format(measurement.value)
            let symbol = measurement.unit.symbol
            if symbol.isEmpty {
                return number
            }

            return width == .narrow ? number + symbol : number + " " + symbol
        }

        public func locale(_ locale: Locale) -> Self {
            var style = self
            style.locale = locale
            return style
        }
    }

    public func formatted<S: Foundation.FormatStyle>(_ style: S) -> S.FormatOutput where S.FormatInput == Measurement<UnitType> {
        style.format(self)
    }

    public func formatted() -> String {
        FormatStyle(width: .abbreviated).format(self)
    }
}

@available(macOS 12.0, *)
extension FormatStyle {
    public static func measurement<UnitType>(width: Measurement<UnitType>.FormatStyle.UnitWidth,
                                             usage: MeasurementFormatUnitUsage<UnitType> = .general,
                                             numberFormatStyle: FloatingPointFormatStyle<Double>? = nil) -> Self
    where Self == Measurement<UnitType>.FormatStyle {
        Measurement<UnitType>.FormatStyle(width: width, usage: usage, numberFormatStyle: numberFormatStyle)
    }
}
