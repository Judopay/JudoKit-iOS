#import <UIKit/UIKit.h>

/// A button that swaps its title for a spinner while a request is in flight.
@interface LoadingButton : UIButton

@property (nonatomic, assign, readonly) BOOL isLoading;

- (void)startLoading;
- (void)stopLoading;

@end
