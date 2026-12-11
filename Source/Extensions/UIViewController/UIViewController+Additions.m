//
//  UIViewController+Additions.m
//  JudoKit_iOS
//
//  Copyright (c) 2019 Alternative Payments Ltd
//
//  Permission is hereby granted, free of charge, to any person obtaining a copy
//  of this software and associated documentation files (the "Software"), to deal
//  in the Software without restriction, including without limitation the rights
//  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
//  copies of the Software, and to permit persons to whom the Software is
//  furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included in all
//  copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
//  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
//  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
//  SOFTWARE.
//

#import "NSString+Additions.h"
#import "UIApplication+Additions.h"
#import "UIViewController+Additions.h"
#import <CoreHaptics/CoreHaptics.h>

@implementation UIViewController (Additions)

- (UIViewController *)_jp_parentController {
    UIViewController *parentController = UIApplication._jp_keyWindow.rootViewController;
    while (parentController.presentedViewController && parentController != parentController.presentedViewController) {
        parentController = parentController.presentedViewController;
    }
    return parentController;
}

- (void)_jp_connectButton:(UIButton *)button withSelector:(SEL)selector {
    [button removeTarget:nil action:nil forControlEvents:UIControlEventAllEvents];
    [button addTarget:self action:selector forControlEvents:UIControlEventTouchUpInside];
}

- (void)_jp_addTapGestureForView:(UIView *)view withSelector:(SEL)selector {
    UIGestureRecognizer *tapGesture;
    tapGesture = [[UITapGestureRecognizer alloc] initWithTarget:self action:selector];
    [view addGestureRecognizer:tapGesture];
}

- (void)_jp_displayAlertWithTitle:(NSString *)title andError:(NSError *)error {
    UIAlertController *controller = [UIAlertController alertControllerWithTitle:title
                                                                        message:error.localizedDescription
                                                                 preferredStyle:UIAlertControllerStyleAlert];

    UIAlertAction *okAction = [UIAlertAction actionWithTitle:@"jp_ok"._jp_localized.uppercaseString
                                                       style:UIAlertActionStyleDefault
                                                     handler:nil];
    [controller addAction:okAction];
    [self._jp_parentController presentViewController:controller animated:YES completion:nil];
}

- (void)_jp_triggerNotificationFeedbackWithType:(UINotificationFeedbackType)type {
    if (CHHapticEngine.capabilitiesForHardware.supportsHaptics) {
        UINotificationFeedbackGenerator *feedbackGenerator = [UINotificationFeedbackGenerator new];
        [feedbackGenerator prepare];
        [feedbackGenerator notificationOccurred:type];
    }
}

- (void)_jp_registerKeyboardObservers {
    NSNotificationCenter *notificationCenter = [NSNotificationCenter defaultCenter];

    [notificationCenter addObserver:self
                           selector:@selector(_jp_keyboardWillShow:)
                               name:UIKeyboardWillShowNotification
                             object:nil];

    [notificationCenter addObserver:self
                           selector:@selector(_jp_keyboardWillHide:)
                               name:UIKeyboardWillHideNotification
                             object:nil];
}

- (void)_jp_removeKeyboardObservers {
    NSNotificationCenter *notificationCenter = [NSNotificationCenter defaultCenter];
    [notificationCenter removeObserver:self];
}

- (void)_jp_keyboardWillShow:(NSNotification *)notification {
}

- (void)_jp_keyboardWillHide:(NSNotification *)notification {
}

- (CGFloat)_jp_topBarHeight {
    CGFloat statusBarHeight = UIApplication._jp_keyWindow.windowScene.statusBarManager.statusBarFrame.size.height;
    CGFloat navigationBarHeight = self.navigationController.navigationBar.frame.size.height;
    return statusBarHeight + navigationBarHeight;
}

- (BOOL)_jp_canPresentViewController {
    // 1. View must be in a window (attached to the hierarchy)
    if (self.isViewLoaded == NO || self.view.window == nil) {
        return NO;
    }

    // 2. Must not already be presenting something
    if (self.presentedViewController != nil) {
        return NO;
    }

    // 3. Must not be being dismissed
    if (self.isBeingDismissed) {
        return NO;
    }

    return YES;
}

@end
