// The part of AVFoundation's Objective-C API the AVFoundation overlay uses, declared as the public headers declare it.
// Darling's AVFoundation headers have no Clang module.
#import <Foundation/Foundation.h>
#import <CoreMedia/CoreMedia.h>

typedef NS_ENUM(NSInteger, AVKeyValueStatus) {
	AVKeyValueStatusUnknown,
	AVKeyValueStatusLoading,
	AVKeyValueStatusLoaded,
	AVKeyValueStatusFailed,
	AVKeyValueStatusCancelled
};

@protocol AVAsynchronousKeyValueLoading
- (AVKeyValueStatus)statusOfValueForKey:(NSString *)key error:(NSError **)outError;
- (void)loadValuesAsynchronouslyForKeys:(NSArray<NSString *> *)keys completionHandler:(void (^)(void))handler;
@end

@interface AVAsset : NSObject <AVAsynchronousKeyValueLoading>
@end

@interface AVAssetTrack : NSObject <AVAsynchronousKeyValueLoading>
@end

@interface NSValue (AVFoundationOverlayShims)
@property (readonly) CMTimeRange CMTimeRangeValue;
@end
