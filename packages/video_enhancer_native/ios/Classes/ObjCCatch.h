#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Runs `block` and returns the Objective-C exception it threw, or nil.
/// AVFoundation reports bad values (out-of-range exposure, zoom, white balance) by throwing,
/// which Swift cannot catch and which would otherwise close the app.
FOUNDATION_EXPORT NSException *_Nullable VECatchException(NS_NOESCAPE void (^block)(void));

NS_ASSUME_NONNULL_END
