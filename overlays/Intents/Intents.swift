// Copyright (C) 2026 Darling Developers
//
// INFocusStatus.isFocused as an optional Bool over the Objective-C NSNumber property, which the Intents headers
// refine for Swift.

@_exported import Intents
import Foundation

extension INFocusStatus {
	public var isFocused: Bool? {
		return __isFocused?.boolValue
	}
}
