#import "LoadingButton.h"

@interface LoadingButton ()
@property (nonatomic, strong) UIActivityIndicatorView *activityIndicator;
@property (nonatomic, copy) NSString *buttonTitle;
@end

@implementation LoadingButton

- (instancetype)initWithCoder:(NSCoder *)coder {
    if (self = [super initWithCoder:coder]) {
        [self setupActivityIndicator];
    }
    return self;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (self = [super initWithFrame:frame]) {
        [self setupActivityIndicator];
    }
    return self;
}

- (void)setupActivityIndicator {
    self.activityIndicator = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    self.activityIndicator.color = UIColor.whiteColor;
    self.activityIndicator.hidesWhenStopped = YES;
    self.activityIndicator.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:self.activityIndicator];
    [NSLayoutConstraint activateConstraints:@[
        [self.activityIndicator.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
        [self.activityIndicator.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
    ]];
}

- (BOOL)isLoading {
    return self.activityIndicator.isAnimating;
}

- (void)startLoading {
    self.buttonTitle = self.titleLabel.text;
    [self setTitle:@"" forState:UIControlStateNormal];
    [self.activityIndicator startAnimating];
}

- (void)stopLoading {
    [self setTitle:self.buttonTitle forState:UIControlStateNormal];
    [self.activityIndicator stopAnimating];
}

@end
