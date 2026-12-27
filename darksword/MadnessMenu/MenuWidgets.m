#import "MenuWidgets.h"
#import "DSTheme.h"

/* Liquid Glass surface tokens (translucent frosted glass + aqua/ice-blue specular accents). */
static inline UIColor *DSGlassAccent(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithRed:0.36 green:0.88 blue:1.0 alpha:1.0]; });
    return c;
}
static inline UIColor *DSGlassAccentSoft(CGFloat alpha) {
    return [UIColor colorWithRed:0.34 green:0.84 blue:1.0 alpha:alpha];
}

UIColor *MADPanelFill(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithRed:0.06 green:0.09 blue:0.15 alpha:0.42]; });
    return c;
}
UIColor *MADCardFill(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithWhite:1.0 alpha:0.09]; });
    return c;
}
UIColor *MADFieldYellow(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = DSGlassAccentSoft(0.26); });
    return c;
}
UIColor *MADBlack50(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithWhite:1.0 alpha:0.08]; });
    return c;
}
UIFont *MADBtnFont(void) {
    static UIFont *f = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ f = [UIFont systemFontOfSize:11.5 weight:UIFontWeightSemibold]; });
    return f;
}
UIFont *MADItalicFont(CGFloat size) {
    static NSMutableDictionary<NSNumber *, UIFont *> *cache = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ cache = [NSMutableDictionary dictionary]; });
    NSNumber *key = @(size);
    UIFont *cached = cache[key];
    if (!cached) {
        cached = [UIFont systemFontOfSize:size weight:UIFontWeightSemibold] ?: [UIFont boldSystemFontOfSize:size];
        cache[key] = cached;
    }
    return cached;
}

static UIImpactFeedbackGenerator *MADSharedLightHaptic(void) {
    static UIImpactFeedbackGenerator *g = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        g = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    });
    return g;
}

@interface MenuToggleButton ()
@property (nonatomic, strong) UIView *led;
@property (nonatomic, strong) CAGradientLayer *sheenLayer;
@end

@implementation MenuToggleButton
- (instancetype)initWithTitle:(NSString *)title frame:(CGRect)frame {
    return [self initWithTitle:title frame:frame italic:NO];
}
- (instancetype)initWithTitle:(NSString *)title frame:(CGRect)frame italic:(BOOL)italic {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.backgroundColor = MADBlack50();
    self.layer.cornerRadius = 11.0;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.layer.borderWidth = 1.0;
    self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.20].CGColor;
    self.clipsToBounds = NO;

    self.sheenLayer = [CAGradientLayer layer];
    self.sheenLayer.frame = self.bounds;
    self.sheenLayer.cornerRadius = 11.0;
    self.sheenLayer.cornerCurve = kCACornerCurveContinuous;
    self.sheenLayer.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:0.18].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.02].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.06].CGColor,
    ];
    self.sheenLayer.startPoint = CGPointMake(0.0, 0.0);
    self.sheenLayer.endPoint = CGPointMake(1.0, 1.0);
    [self.layer insertSublayer:self.sheenLayer atIndex:0];

    self.led = [[UIView alloc] initWithFrame:CGRectMake(10.0, (frame.size.height - 7.0) * 0.5, 7.0, 7.0)];
    self.led.layer.cornerRadius = 3.5;
    self.led.userInteractionEnabled = NO;
    [self addSubview:self.led];

    [self setTitle:title forState:UIControlStateNormal];
    [self setTitleColor:[UIColor colorWithWhite:0.96 alpha:1.0] forState:UIControlStateNormal];
    self.titleLabel.font = italic ? MADItalicFont(11.0) : MADBtnFont();
    self.titleLabel.adjustsFontSizeToFitWidth = YES;
    self.titleLabel.minimumScaleFactor = 0.65;
    self.titleLabel.textAlignment = NSTextAlignmentLeft;
    self.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    self.titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;

    [self addTarget:self action:@selector(tap) forControlEvents:UIControlEventTouchUpInside];
    [self applyStateAnimated:NO];
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (!CGRectEqualToRect(self.sheenLayer.frame, self.bounds)) {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        self.sheenLayer.frame = self.bounds;
        [CATransaction commit];
    }
    self.led.frame = CGRectMake(10.0, (self.bounds.size.height - 7.0) * 0.5, 7.0, 7.0);
}

- (CGRect)titleRectForContentRect:(CGRect)contentRect {
    return CGRectMake(24.0, 0.0, MAX(0.0, contentRect.size.width - 32.0), contentRect.size.height);
}

- (void)applyStateAnimated:(BOOL)animated {
    void (^updates)(void) = ^{
        if (self.on) {
            self.backgroundColor = DSGlassAccentSoft(0.24);
            self.layer.borderColor = [UIColor colorWithRed:0.55 green:0.93 blue:1.0 alpha:0.85].CGColor;
            self.layer.borderWidth = 1.1;
            self.led.backgroundColor = DSGlassAccent();
            self.led.layer.shadowColor = DSGlassAccent().CGColor;
            self.led.layer.shadowOpacity = 0.95;
            self.led.layer.shadowRadius = 4.5;
            self.led.layer.shadowOffset = CGSizeZero;
            [self setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        } else {
            self.backgroundColor = MADBlack50();
            self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.20].CGColor;
            self.layer.borderWidth = 0.9;
            self.led.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.30];
            self.led.layer.shadowOpacity = 0.0;
            [self setTitleColor:[UIColor colorWithWhite:0.88 alpha:0.92] forState:UIControlStateNormal];
        }
    };
    if (animated) {
        [UIView animateWithDuration:0.16
                              delay:0
                            options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionAllowUserInteraction
                         animations:updates
                         completion:nil];
    } else {
        updates();
    }
}

- (void)setOn:(BOOL)on {
    if (_on == on) return;
    _on = on;
    [self applyStateAnimated:(self.window != nil)];
}

- (void)setHighlighted:(BOOL)highlighted {
    if (self.highlighted == highlighted) {
        [super setHighlighted:highlighted];
        return;
    }
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:(highlighted ? 0.10 : 0.14)
                          delay:0
                        options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        self.transform = highlighted ? CGAffineTransformMakeScale(0.965, 0.965) : CGAffineTransformIdentity;
        self.alpha = highlighted ? 0.88 : 1.0;
    } completion:nil];
}

- (void)tap {
    self.on = !self.on;
    [MADSharedLightHaptic() impactOccurred];
    if (self.onToggle) self.onToggle(self.on);
}
@end

@implementation MenuSliderRow {
    UISlider *_s;
    UILabel *_bubble;
    UILabel *_name;
    NSInteger _lastDisplayInt;
    float _lastDecimalVal;
}
- (instancetype)initWithFrame:(CGRect)frame min:(float)min max:(float)max value:(float)value name:(NSString *)name {
    if (!(self = [super initWithFrame:frame])) return nil;
    _displayMode = MenuSliderDisplayRaw;
    _lastDisplayInt = NSIntegerMin;
    _lastDecimalVal = -9999.0f;

    self.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.07];
    self.layer.cornerRadius = 11.0;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.layer.borderWidth = 0.9;
    self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.18].CGColor;

    CGFloat padX = 10.0f;
    CGFloat nameW = 78.0f;
    CGFloat sliderW = MAX(60.0f, frame.size.width - nameW - padX * 2.0f - 8.0f);

    _s = [[UISlider alloc] initWithFrame:CGRectMake(padX, (frame.size.height - 20.0) * 0.5, sliderW, 20.0)];
    _s.minimumValue = min;
    _s.maximumValue = max;
    _s.value = value;
    _s.minimumTrackTintColor = DSGlassAccent();
    _s.maximumTrackTintColor = [UIColor colorWithWhite:1.0 alpha:0.24];
    _s.thumbTintColor = UIColor.clearColor;
    _s.continuous = YES;
    [_s addTarget:self action:@selector(changed) forControlEvents:UIControlEventValueChanged];
    [_s addTarget:self action:@selector(committed) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    [self addSubview:_s];

    _bubble = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 38, 17)];
    _bubble.backgroundColor = [UIColor colorWithRed:0.46 green:0.91 blue:1.0 alpha:0.95];
    _bubble.textColor = [UIColor colorWithRed:0.04 green:0.10 blue:0.16 alpha:1.0];
    _bubble.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightBold];
    _bubble.textAlignment = NSTextAlignmentCenter;
    _bubble.layer.cornerRadius = 8.5;
    _bubble.layer.cornerCurve = kCACornerCurveContinuous;
    _bubble.clipsToBounds = YES;
    _bubble.userInteractionEnabled = NO;
    [self addSubview:_bubble];

    _name = [[UILabel alloc] initWithFrame:CGRectMake(frame.size.width - nameW - padX, (frame.size.height - 16.0) * 0.5, nameW, 16.0)];
    _name.text = name;
    _name.textColor = [UIColor colorWithRed:0.78 green:0.95 blue:1.0 alpha:0.95];
    _name.font = [UIFont systemFontOfSize:10.0 weight:UIFontWeightSemibold];
    _name.textAlignment = NSTextAlignmentRight;
    _name.adjustsFontSizeToFitWidth = YES;
    _name.minimumScaleFactor = 0.7;
    [self addSubview:_name];
    [self syncBubble];
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat padX = 10.0f;
    CGFloat nameW = 78.0f;
    CGFloat sliderW = MAX(60.0f, self.bounds.size.width - nameW - padX * 2.0f - 8.0f);
    _s.frame = CGRectMake(padX, (self.bounds.size.height - 20.0) * 0.5, sliderW, 20.0);
    _name.frame = CGRectMake(self.bounds.size.width - nameW - padX, (self.bounds.size.height - 16.0) * 0.5, nameW, 16.0);
    [self syncBubble];
}
- (NSString *)name { return _name.text; }
- (void)setName:(NSString *)name { _name.text = name; }
- (int)displayInt {
    float v = _s.value;
    switch (_displayMode) {
        case MenuSliderDisplayTimes001: return (int)(v * 0.001f);
        case MenuSliderDisplayMinus80:  return (int)(v - 80.0f);
        default: return (int)v;
    }
}
- (void)syncBubble {
    if (_displayMode == MenuSliderDisplayDecimal1) {
        float rounded = roundf(_s.value * 10.0f) * 0.1f;
        if (fabsf(rounded - _lastDecimalVal) > 0.01f) {
            _lastDecimalVal = rounded;
            _bubble.text = [NSString stringWithFormat:@"%.1fx", rounded];
        }
    } else {
        int d = [self displayInt];
        if (_lastDisplayInt != d) {
            _lastDisplayInt = d;
            _bubble.text = [NSString stringWithFormat:@"%d", d];
        }
    }
    CGFloat trackW = MAX(1.0, _s.bounds.size.width - 36.0);
    CGFloat t = (_s.maximumValue > _s.minimumValue) ? ((_s.value - _s.minimumValue) / (_s.maximumValue - _s.minimumValue)) : 0;
    _bubble.center = CGPointMake(CGRectGetMinX(_s.frame) + 18.0 + t * trackW, _s.center.y);
}
- (void)changed { [self syncBubble]; if (self.onChange) self.onChange(_s.value); }
- (void)committed { if (self.onCommit) self.onCommit(_s.value); }
- (void)setSliderValue:(float)v { _s.value = v; [self syncBubble]; }
- (void)setDisplayMode:(MenuSliderDisplay)displayMode {
    _displayMode = displayMode;
    _lastDisplayInt = NSIntegerMin;
    _lastDecimalVal = -9999.0f;
    [self syncBubble];
}
@end

@implementation MenuYellowField
- (instancetype)initWithFrame:(CGRect)frame placeholder:(NSString *)ph {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.borderStyle = UITextBorderStyleNone;
    self.backgroundColor = MADFieldYellow();
    self.textColor = UIColor.whiteColor;
    self.font = MADItalicFont(12.0);
    self.layer.cornerRadius = 10.0;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.layer.borderWidth = 1.0;
    self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.25].CGColor;
    self.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 10, 1)];
    self.leftViewMode = UITextFieldViewModeAlways;
    self.attributedPlaceholder = [[NSAttributedString alloc] initWithString:ph
                                                                 attributes:@{
        NSForegroundColorAttributeName: [UIColor colorWithWhite:1.0 alpha:0.65],
        NSFontAttributeName: MADItalicFont(12.0),
    }];
    self.autocapitalizationType = UITextAutocapitalizationTypeAllCharacters;
    self.clearButtonMode = UITextFieldViewModeWhileEditing;
    return self;
}
@end

@implementation MenuSectionHeader
- (instancetype)initWithTitle:(NSString *)title origin:(CGPoint)origin {
    if (!(self = [super initWithFrame:CGRectMake(origin.x, origin.y, 240, 22)])) return nil;
    UIView *bar = [[UIView alloc] initWithFrame:CGRectMake(0, 4, 3, 14)];
    bar.backgroundColor = DSGlassAccent();
    bar.layer.cornerRadius = 1.5;
    [self addSubview:bar];

    UILabel *tit = [[UILabel alloc] initWithFrame:CGRectMake(10, 1, 220, 20)];
    tit.text = title;
    tit.textColor = [UIColor colorWithWhite:0.95 alpha:0.95];
    tit.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightBold];
    tit.adjustsFontSizeToFitWidth = YES;
    tit.minimumScaleFactor = 0.8;
    [self addSubview:tit];
    return self;
}
@end
