import Foundation

var failures = 0
func check<T: Equatable>(_ actual: T, _ expected: T, _ name: String) {
    if actual != expected {
        print("FAIL: \(name): got \(actual), expected \(expected)")
        failures += 1
    }
}

let enUS = Locale(identifier: "en_US")
let deDE = Locale(identifier: "de_DE")
let distance = Measurement(value: 1234.5, unit: UnitLength.kilometers)

check(distance.formatted(.measurement(width: .abbreviated, usage: .asProvided).locale(enUS)), "1,234.5 km", "abbreviated")
check(distance.formatted(.measurement(width: .narrow, usage: .asProvided).locale(enUS)), "1,234.5km", "narrow")
check(distance.formatted(.measurement(width: .abbreviated, usage: .asProvided).locale(deDE)), "1.234,5 km", "de_DE number")

let rounded = FloatingPointFormatStyle<Double>().precision(.fractionLength(0))
check(distance.formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: rounded).locale(enUS)),
      "1,234 km", "numberFormatStyle")

let style = Measurement<UnitTemperature>.FormatStyle(width: .abbreviated, locale: enUS, usage: .asProvided)
check(style.format(Measurement(value: 21, unit: UnitTemperature.celsius)), "21 °C", "FormatStyle.format")
check(style.usage, .asProvided, "usage")
check(style.locale(deDE).locale, deDE, "locale(_:)")
check(MeasurementFormatUnitUsage<UnitLength>.general == .asProvided, false, "usages differ")
check(Measurement<UnitLength>.FormatStyle.UnitWidth.wide == .abbreviated, false, "widths differ")

check(try? JSONDecoder().decode(Measurement<UnitTemperature>.FormatStyle.self, from: JSONEncoder().encode(style)), style,
      "Codable round trip")

print(failures == 0 ? "ALL PASSED" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
