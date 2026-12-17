# Copyright (C) 2026 Lubos Dolezel
#
# Swift overlays for SDK frameworks (IOKit, CoreAudio, AppKit, ...), built from the sources of the Swift 5.2.2 release
# (apple/swift tag swift-5.2.2-RELEASE, stdlib/public/Darwin/<Framework>). Included from the parent CMakeLists.txt
# when the Swift toolchain was found, so ${OVERLAYS} and ${overlay_shims} are set.

add_darling_swift_library(IOKit
	SOURCES "${OVERLAYS}/IOKit/IOReturn.swift"
	MODULES Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LIBRARIES IOKit)

add_darling_swift_library(CoreAudio
	SOURCES "${OVERLAYS}/CoreAudio/CoreAudio.swift" "${OVERLAYS}/CoreAudio/AudioChannelLayout.swift"
	MODULES Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LIBRARIES CoreAudio)

# AppKit: the 5.2.2 overlay sources (AppKit.swift, AppKit_FoundationExtensions.swift, NSError.swift, NSEvent.swift,
# NSGraphics.swift, NSOpenGL.swift), unmodified. They compile against the declarations, API notes and module map of
# Darling's AppKit headers (nested type names, typed enums, the `__`-prefixed refined functions).
file(GLOB APPKIT_OVERLAY_SOURCES "${OVERLAYS}/AppKit/*.swift")
add_darling_swift_library(AppKit
	SOURCES ${APPKIT_OVERLAY_SOURCES}
	MODULES Foundation CoreGraphics Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LIBRARIES AppKit Foundation)

add_darling_swift_library(Compression
	SOURCES "${OVERLAYS}/Compression/Compression.swift"
	MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LIBRARIES compression)

# CoreText: AttributedString.AdaptiveImageGlyph and the CTAdaptiveImageGlyph conversions, written for Darling from the
# documented API. The CoreText Clang module comes from the SDK; the private CTAdaptiveImageGlyph class is declared by
# overlays/CoreText/shims. The conversion has package access (exported under its macOS mangled name), hence
# -package-name.
add_darling_swift_library(CoreText
	SOURCES "${OVERLAYS}/CoreText/CoreText.swift"
	MODULES Foundation CoreGraphics Dispatch CoreFoundation ObjectiveC Darwin
	WEAK_MODULES Combine
	FLAGS ${overlay_shims} -package-name swift-coretext
		-Xcc -fmodule-map-file=${OVERLAYS}/CoreText/shims/module.modulemap
	LIBRARIES CoreText Foundation)

# CoreMedia: CMTime and CMTimeRange arithmetic and validity, CMSyncProtocol and the CMSampleBuffer accessors over the
# framework's C API. Written for Darling; it replaces the prebuilt 5.2.2 overlay and keeps its exported names.
add_darling_swift_library(CoreMedia
	SOURCES "${OVERLAYS}/CoreMedia/CoreMedia.swift"
	MODULES CoreAudio Foundation CoreGraphics Dispatch CoreFoundation ObjectiveC Darwin
	WEAK_MODULES Combine
	FLAGS ${overlay_shims}
	LIBRARIES CoreMedia Foundation)

# AVFoundation: the asynchronously loaded property keys (AVAsyncProperty) over the Objective-C key-value loading API,
# written for Darling, with overlays/AVFoundation/shims declaring the Objective-C API it uses. It re-exports the
# prebuilt 5.2.2 overlay (installed as libswiftAVFoundation-5.2.2.dylib by prebuilt_install.cmake) for the older names.
add_darling_swift_library(AVFoundation
	SOURCES "${OVERLAYS}/AVFoundation/AsyncProperty.swift"
	MODULES CoreMedia CoreAudio Foundation CoreGraphics Dispatch CoreFoundation ObjectiveC Darwin
	WEAK_MODULES Combine
	FLAGS ${overlay_shims} -Xcc -fmodule-map-file=${OVERLAYS}/AVFoundation/shims/module.modulemap
	LINK_FLAGS -Wl,-reexport_library,${CMAKE_CURRENT_BINARY_DIR}/prebuilt/libswiftAVFoundation-5.2.2.dylib
	LIBRARIES AVFAudio AVFoundation Foundation)
add_dependencies(swiftAVFoundation swift_prebuilt_rewritten)

# Intents: INFocusStatus.isFocused over the framework's Objective-C property, written for Darling. It re-exports the
# prebuilt 5.2.2 overlay (installed as libswiftIntents-5.2.2.dylib by prebuilt_install.cmake) for the older names.
add_darling_swift_library(Intents
	SOURCES "${OVERLAYS}/Intents/Intents.swift"
	MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LINK_FLAGS -Wl,-reexport_library,${CMAKE_CURRENT_BINARY_DIR}/prebuilt/libswiftIntents-5.2.2.dylib
	LIBRARIES Intents Foundation)
add_dependencies(swiftIntents swift_prebuilt_rewritten)

# UniformTypeIdentifiers: UTType and UTTagClass over the framework's Objective-C UTType
# (imported as UTTypeReference through the framework's Clang module and API notes in the SDK). Written for Darling.
add_darling_swift_library(UniformTypeIdentifiers
	SOURCES "${OVERLAYS}/UniformTypeIdentifiers/UniformTypeIdentifiers.swift"
	MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin
	WEAK_MODULES Combine
	FLAGS ${overlay_shims}
	LIBRARIES UniformTypeIdentifiers Foundation)

# Network: NWConnection, NWListener, NWPath and the other Swift types over the nw_* C API of libnetwork. It imports the
# shim module _SwiftNetworkOverlayShims (overlays/shims/NetworkOverlayShims.h, part of ${overlay_shims}) and needs the
# SDK's Network Clang module. Network.framework re-exports this library (src/frameworks/Network), so it links Network's
# firstpass, which has the same install name and also re-exports libnetwork.
file(GLOB NETWORK_SOURCES "${OVERLAYS}/Network/*.swift")
add_darling_swift_library(Network
	SOURCES ${NETWORK_SOURCES}
	MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LIBRARIES Network_firstpass Security)

# CoreData: NSManagedObjectContext.fetch(_:) and count(for:) for NSFetchRequest<T> (typed results), the CocoaError
# codes of CoreData and the NSFetchRequestResult conformances of NSNumber, NSDictionary, NSManagedObject and
# NSManagedObjectID. CocoaError.swift and CoreData.mm are the 5.2.2 sources (stdlib/public/Darwin/CoreData),
# unmodified; NSManagedObjectContext.swift is described in overlays/README.md. The generic methods call
# -executeFetchRequest:error: and -countForFetchRequest:error: through overlays/shims/CoreDataOverlayShims.h.
add_darling_swift_library(CoreData
	SOURCES "${OVERLAYS}/CoreData/CocoaError.swift" "${OVERLAYS}/CoreData/NSManagedObjectContext.swift"
	MODULES Foundation CoreGraphics Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	NATIVE_SOURCES "${OVERLAYS}/CoreData/CoreData.mm"
	LIBRARIES CoreData Foundation)

# WebKit: WKWebView's Swift-refined script and find methods, written for Darling over the Objective-C methods of
# Darling's WebKit (src/frameworks/WebKit), which overlays/WebKit/shims exposes as a Clang module.
add_darling_swift_library(WebKit
	SOURCES "${OVERLAYS}/WebKit/WebKit.swift"
	MODULES AppKit Foundation CoreGraphics Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims} -Xcc -I${DARLING_TOP_DIRECTORY}/src/frameworks/WebKit/include
		-Xcc -fmodule-map-file=${OVERLAYS}/WebKit/shims/module.modulemap
	LIBRARIES WebKit Foundation)
