#import "MadnessMenuView.h"
#import "MADSW.h"
#import "MenuWidgets.h"
#import "MadnessMascotData.h"
#import <QuartzCore/QuartzCore.h>
#import "DSTheme.h"

static const CGFloat kMadnessPanelW = 500.0f;
static const CGFloat kMadnessPanelH = 272.0f;
static const CGFloat kMadnessSidebarExpandedW = 104.0f;
static const CGFloat kMadnessSidebarCollapsedW = 48.0f;
static const CGFloat kMadnessHeaderH = 52.0f;

static inline UIColor *DSLiquidAccent(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithRed:0.36 green:0.88 blue:1.0 alpha:1.0]; });
    return c;
}
static inline UIColor *DSLiquidAccentAlpha(CGFloat a) {
    return [UIColor colorWithRed:0.36 green:0.88 blue:1.0 alpha:a];
}

@interface MadnessMenuView () <UIGestureRecognizerDelegate>
@property (nonatomic, strong) UIButton *panel;
@property (nonatomic, strong) UIVisualEffectView *glassBlurView;
@property (nonatomic, strong) UIView *glassTintView;
@property (nonatomic, strong) CAGradientLayer *glassSheenLayer;
@property (nonatomic, strong) CAGradientLayer *glassAmbientGlow;
@property (nonatomic, strong) UIView *glassTopSpecular;

@property (nonatomic, strong) UIView *titleBox;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIImageView *mascotView;
@property (nonatomic, strong) UIPanGestureRecognizer *panGesture;

// Header top bar items
@property (nonatomic, strong) UIButton *btnEng;
@property (nonatomic, strong) UIButton *btnVie;
@property (nonatomic, copy) NSString *currentLang;
@property (nonatomic, strong) UIButton *contactBtn;
@property (nonatomic, strong) UILabel *handleMajed;
@property (nonatomic, strong) UILabel *handleChan;

// Subheader line items
@property (nonatomic, strong) UILabel *clockLabel;
@property (nonatomic, strong) UILabel *batteryLabel;
@property (nonatomic, strong) UILabel *sloganLabel;

// Left Sidebar (2 tabs: ESP / LOOT + collapse arrow)
@property (nonatomic, strong) UIView *sidebarView;
@property (nonatomic, strong) UIView *sidebarDivider;
@property (nonatomic, strong) UIView *sidebarIndicator;
@property (nonatomic, strong) UIButton *sidebarToggleBtn;
@property (nonatomic, assign) BOOL sidebarExpanded;
@property (nonatomic, strong) NSArray<UIButton *> *tabButtons;
@property (nonatomic, strong) NSArray<NSString *> *tabTitles;
@property (nonatomic, strong) NSArray<UIView *> *tabPages;
@property (nonatomic, assign) NSUInteger selectedTabIndex;

// Scrolling & toggling
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) UIButton *handle;
@property (nonatomic, strong) UIVisualEffectView *handleBlurView;
@property (nonatomic, strong) UIImageView *handleIcon;
@property (nonatomic, strong) UITapGestureRecognizer *handleTap;
@property (nonatomic, strong) UILongPressGestureRecognizer *handleLong;
@property (nonatomic, strong) NSDateFormatter *ttime;
@property (nonatomic, strong) NSTimer *clockTimer;
@property (nonatomic, assign) NSInteger lastBatteryPct;

// Circular Radar HUD
@property (nonatomic, strong) CAShapeLayer *radarBgLayer;
@property (nonatomic, strong) CAShapeLayer *radarDotsLayer;
@property (nonatomic, strong) CAShapeLayer *radarKnockedDotsLayer;
@property (nonatomic, strong) CAShapeLayer *triangleMaskLayer;
@property (nonatomic, strong) CAShapeLayer *radacircle;
@property (nonatomic, strong) CAShapeLayer *radacircle2;
@property (nonatomic, strong) CAShapeLayer *radacircle3;
@property (nonatomic, strong) CAShapeLayer *ViewLine;
@property (nonatomic, strong) UIButton *dragMap;
@property (nonatomic) BOOL asize;
@property (nonatomic, strong) UIImpactFeedbackGenerator *haptic;

// Tab 0: ESP widgets
@property (nonatomic, strong) UILabel *headerEsp;
@property (nonatomic, strong) MenuToggleButton *btnEspEnable;
@property (nonatomic, strong) MenuToggleButton *btnLine;
@property (nonatomic, strong) MenuToggleButton *btnEnemyNum;
@property (nonatomic, strong) MenuToggleButton *btnHealth;
@property (nonatomic, strong) MenuToggleButton *btnBone;
@property (nonatomic, strong) MenuToggleButton *btnRadar;
@property (nonatomic, strong) MenuToggleButton *btnName;
@property (nonatomic, strong) MenuToggleButton *btnDist;
@property (nonatomic, strong) MenuToggleButton *btn3D;
@property (nonatomic, strong) MenuToggleButton *btnArrow;
@property (nonatomic, strong) MenuToggleButton *btnTeam;
@property (nonatomic, strong) MenuToggleButton *btnFlag;
@property (nonatomic, strong) MenuSliderRow *sliderEspDist;
@property (nonatomic, strong) MenuToggleButton *btnResetAll;

// Tab 1: Material / Loot widgets
@property (nonatomic, strong) UILabel *headerMaterial;
@property (nonatomic, strong) UILabel *headerWeapons;
@property (nonatomic, strong) MenuToggleButton *btnMatEnable;
@property (nonatomic, strong) MenuToggleButton *btnVeh;
@property (nonatomic, strong) MenuToggleButton *btnGrenade;
@property (nonatomic, strong) MenuToggleButton *btnLootBox;
@property (nonatomic, strong) MenuToggleButton *btnFlareGun;
@property (nonatomic, strong) MenuToggleButton *btnAirdrop;
@property (nonatomic, strong) MenuToggleButton *btnAccessory;
@property (nonatomic, strong) MenuToggleButton *btnDrug;
@property (nonatomic, strong) MenuToggleButton *btnWeaponAR;
@property (nonatomic, strong) MenuToggleButton *btnWeaponSMG;
@property (nonatomic, strong) MenuToggleButton *btnWeaponShotgun;
@property (nonatomic, strong) MenuToggleButton *btnWeaponSniper;
@property (nonatomic, strong) MenuToggleButton *btnArmorLv1;
@property (nonatomic, strong) MenuToggleButton *btnArmorLv2;
@property (nonatomic, strong) MenuToggleButton *btnArmorLv3;
@property (nonatomic, strong) MenuToggleButton *btnAmmo;
@property (nonatomic, strong) MenuSliderRow *sliderItemDist;

@end

@implementation MadnessMenuView

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.backgroundColor = UIColor.clearColor;
    self.userInteractionEnabled = YES;
    self.haptic = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];

    // Load persisted settings
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    if ([defaults objectForKey:@"pubg_box"] != nil) g_pubgEspBox = [defaults boolForKey:@"pubg_box"];
    if ([defaults objectForKey:@"pubg_skeleton"] != nil) g_pubgEspSkeleton = [defaults boolForKey:@"pubg_skeleton"];
    if ([defaults objectForKey:@"pubg_line"] != nil) g_pubgEspLine = [defaults boolForKey:@"pubg_line"];
    if ([defaults objectForKey:@"pubg_health"] != nil) g_pubgEspHealth = [defaults boolForKey:@"pubg_health"];
    if ([defaults objectForKey:@"pubg_name"] != nil) g_pubgEspName = [defaults boolForKey:@"pubg_name"];
    if ([defaults objectForKey:@"pubg_dist"] != nil) g_pubgEspDist = [defaults boolForKey:@"pubg_dist"];
    g_pubgEspBot = YES;
    [defaults setBool:YES forKey:@"pubg_bot"];
    if ([defaults objectForKey:@"pubg_enemy_num"] != nil) g_pubgEspEnemyNumber = [defaults boolForKey:@"pubg_enemy_num"];
    if ([defaults objectForKey:@"pubg_radar"] != nil) g_pubgEspRadar = [defaults boolForKey:@"pubg_radar"];
    if ([defaults objectForKey:@"pubg_team"] != nil) g_pubgEspTeam = [defaults boolForKey:@"pubg_team"];
    if ([defaults objectForKey:@"pubg_flag"] != nil) g_pubgEspFlag = [defaults boolForKey:@"pubg_flag"];
    if ([defaults objectForKey:@"pubg_arrow"] != nil) g_pubgEspArrow = [defaults boolForKey:@"pubg_arrow"];
    if ([defaults objectForKey:@"pubg_grenade"] != nil) g_pubgEspGrenade = [defaults boolForKey:@"pubg_grenade"];
    if ([defaults objectForKey:@"pubg_vehicle"] != nil) g_pubgEspVehicle = [defaults boolForKey:@"pubg_vehicle"];
    if ([defaults objectForKey:@"pubg_vehicle_hp"] != nil) g_pubgEspVehicleHp = [defaults boolForKey:@"pubg_vehicle_hp"];
    if ([defaults objectForKey:@"pubg_vehicle_fuel"] != nil) g_pubgEspVehicleFuel = [defaults boolForKey:@"pubg_vehicle_fuel"];
    if ([defaults objectForKey:@"pubg_weapon"] != nil) g_pubgEspWeapon = [defaults boolForKey:@"pubg_weapon"];
    if ([defaults objectForKey:@"pubg_armor"] != nil) g_pubgEspArmor = [defaults boolForKey:@"pubg_armor"];
    if ([defaults objectForKey:@"pubg_bag"] != nil) g_pubgEspBag = [defaults boolForKey:@"pubg_bag"];
    if ([defaults objectForKey:@"pubg_scope"] != nil) g_pubgEspScope = [defaults boolForKey:@"pubg_scope"];
    if ([defaults objectForKey:@"pubg_crate"] != nil) g_pubgEspCrate = [defaults boolForKey:@"pubg_crate"];
    if ([defaults objectForKey:@"pubg_flaregun"] != nil) g_pubgEspFlareGun = [defaults boolForKey:@"pubg_flaregun"];
    if ([defaults objectForKey:@"pubg_drug"] != nil) g_pubgEspDrug = [defaults boolForKey:@"pubg_drug"];
    if ([defaults objectForKey:@"pubg_weapon_ar"] != nil) g_pubgEspWeaponAR = [defaults boolForKey:@"pubg_weapon_ar"];
    if ([defaults objectForKey:@"pubg_weapon_smg"] != nil) g_pubgEspWeaponSMG = [defaults boolForKey:@"pubg_weapon_smg"];
    if ([defaults objectForKey:@"pubg_weapon_shotgun"] != nil) g_pubgEspWeaponShotgun = [defaults boolForKey:@"pubg_weapon_shotgun"];
    if ([defaults objectForKey:@"pubg_weapon_sniper"] != nil) g_pubgEspWeaponSniper = [defaults boolForKey:@"pubg_weapon_sniper"];
    if ([defaults objectForKey:@"pubg_armor_lv1"] != nil) g_pubgEspArmorLv1 = [defaults boolForKey:@"pubg_armor_lv1"];
    if ([defaults objectForKey:@"pubg_armor_lv2"] != nil) g_pubgEspArmorLv2 = [defaults boolForKey:@"pubg_armor_lv2"];
    if ([defaults objectForKey:@"pubg_armor_lv3"] != nil) g_pubgEspArmorLv3 = [defaults boolForKey:@"pubg_armor_lv3"];
    if ([defaults objectForKey:@"pubg_ammo"] != nil) g_pubgEspAmmo = [defaults boolForKey:@"pubg_ammo"];
    if ([defaults objectForKey:@"pubg_zoom_dist"] != nil) g_dspubgMaxDistance = [defaults floatForKey:@"pubg_zoom_dist"];
    if ([defaults objectForKey:@"pubg_item_dist"] != nil) g_pubgItemMaxDistance = [defaults floatForKey:@"pubg_item_dist"];
    if ([defaults objectForKey:@"pubg_thickness"] != nil) {
        g_pubgEspThickness = [defaults floatForKey:@"pubg_thickness"];
        if (g_pubgEspThickness < 0.8f) g_pubgEspThickness = 0.8f;
        if (g_pubgEspThickness > 3.5f) g_pubgEspThickness = 3.5f;
    }

    id savedSidebar = [defaults objectForKey:@"madness_sidebar_expanded"];
    self.sidebarExpanded = savedSidebar ? [savedSidebar boolValue] : YES;

    [self buildChrome];
    [self buildRadarHUD];
    [self buildSidebar];
    [self buildTabPages];
    [self applySidebarStateAnimated:NO];
    [self selectTabIndex:0 animated:NO];
    [self updateLanguage:self.currentLang];
    [self startClock];
    return self;
}

#pragma mark - Helpers

- (MenuToggleButton *)btn:(NSString *)t frame:(CGRect)f inView:(UIView *)p italic:(BOOL)it {
    MenuToggleButton *b = [[MenuToggleButton alloc] initWithTitle:t frame:f italic:it];
    [p addSubview:b];
    return b;
}

- (UILabel *)addSectionHeader:(NSString *)title atY:(CGFloat)y inView:(UIView *)parent {
    UIView *pill = [[UIView alloc] initWithFrame:CGRectMake(6, y + 3, 3, 12)];
    pill.backgroundColor = DSLiquidAccent();
    pill.layer.cornerRadius = 1.5;
    pill.layer.shadowColor = DSLiquidAccent().CGColor;
    pill.layer.shadowOpacity = 0.7;
    pill.layer.shadowRadius = 3.0;
    pill.layer.shadowOffset = CGSizeZero;
    [parent addSubview:pill];

    UILabel *tit = [[UILabel alloc] initWithFrame:CGRectMake(15, y, 280, 18)];
    tit.text = title;
    tit.textColor = [UIColor colorWithWhite:0.96 alpha:0.95];
    tit.font = [UIFont systemFontOfSize:11.0 weight:UIFontWeightBold];
    tit.textAlignment = NSTextAlignmentLeft;
    [parent addSubview:tit];
    return tit;
}

- (UIButton *)makeSidebarTabButtonWithTitle:(NSString *)title
                                 symbolName:(NSString *)symbolName
                                        tag:(NSInteger)tag
                                      frame:(CGRect)frame {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
    btn.frame = frame;
    btn.tag = tag;
    btn.backgroundColor = UIColor.clearColor;
    btn.layer.cornerRadius = 11.0;
    btn.layer.cornerCurve = kCACornerCurveContinuous;

    UIImageSymbolConfiguration *cfg =
        [UIImageSymbolConfiguration configurationWithPointSize:13.0 weight:UIImageSymbolWeightSemibold];
    UIImage *icon = [UIImage systemImageNamed:symbolName withConfiguration:cfg];
    [btn setImage:icon forState:UIControlStateNormal];
    [btn setTitle:[NSString stringWithFormat:@"  %@", title] forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightBold];
    btn.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    btn.contentEdgeInsets = UIEdgeInsetsMake(0, 12, 0, 8);
    btn.tintColor = [UIColor colorWithWhite:0.86 alpha:0.78];
    [btn setTitleColor:[UIColor colorWithWhite:0.86 alpha:0.78] forState:UIControlStateNormal];
    [btn addTarget:self action:@selector(sidebarTabTapped:) forControlEvents:UIControlEventTouchUpInside];
    return btn;
}

#pragma mark - Chrome (Liquid Glass Header & Panel)

- (void)buildChrome {
    CGFloat startX = 60.0;
    CGFloat startY = 15.0;
    id sx = [NSUserDefaults.standardUserDefaults objectForKey:@"madness_menu_x"];
    id sy = [NSUserDefaults.standardUserDefaults objectForKey:@"madness_menu_y"];
    if (sx && sy) {
        CGFloat x = [sx floatValue];
        CGFloat y = [sy floatValue];
        if (x > 20 && x < 1500 && y > 10 && y < 1000) {
            startX = x - 16.0;
            startY = y - 16.0;
        }
    }

    // Panel container: start collapsed as compact Liquid Glass orb (32 x 32)
    self.panel = [UIButton buttonWithType:UIButtonTypeCustom];
    self.panel.frame = CGRectMake(startX, startY, 32, 32);
    self.panel.backgroundColor = UIColor.clearColor;
    self.panel.layer.cornerRadius = 16.0;
    self.panel.layer.cornerCurve = kCACornerCurveContinuous;
    self.panel.clipsToBounds = YES;
    [self addSubview:self.panel];

    // Liquid Glass backdrop layers (shown when expanded)
    UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark];
    self.glassBlurView = [[UIVisualEffectView alloc] initWithEffect:blur];
    self.glassBlurView.frame = self.panel.bounds;
    self.glassBlurView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.glassBlurView.userInteractionEnabled = NO;
    self.glassBlurView.hidden = YES;
    [self.panel addSubview:self.glassBlurView];

    self.glassTintView = [[UIView alloc] initWithFrame:self.panel.bounds];
    self.glassTintView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.glassTintView.backgroundColor = [UIColor colorWithRed:0.05 green:0.09 blue:0.16 alpha:0.38];
    self.glassTintView.userInteractionEnabled = NO;
    self.glassTintView.hidden = YES;
    [self.panel addSubview:self.glassTintView];

    // Subtle iridescent ambient glow inside the glass
    self.glassAmbientGlow = [CAGradientLayer layer];
    self.glassAmbientGlow.colors = @[
        (id)[UIColor colorWithRed:0.25 green:0.80 blue:1.0 alpha:0.16].CGColor,
        (id)[UIColor colorWithRed:0.45 green:0.40 blue:1.0 alpha:0.08].CGColor,
        (id)[UIColor colorWithRed:0.10 green:0.65 blue:0.95 alpha:0.05].CGColor,
    ];
    self.glassAmbientGlow.startPoint = CGPointMake(0.0, 0.0);
    self.glassAmbientGlow.endPoint = CGPointMake(1.0, 1.0);
    [self.glassTintView.layer addSublayer:self.glassAmbientGlow];

    // Specular glass sheen
    self.glassSheenLayer = [CAGradientLayer layer];
    self.glassSheenLayer.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:0.20].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.03].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.00].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.08].CGColor,
    ];
    self.glassSheenLayer.locations = @[@0.0, @0.28, @0.72, @1.0];
    self.glassSheenLayer.startPoint = CGPointMake(0.1, 0.0);
    self.glassSheenLayer.endPoint = CGPointMake(0.9, 1.0);
    [self.glassTintView.layer addSublayer:self.glassSheenLayer];

    // Top specular glass highlight edge
    self.glassTopSpecular = [[UIView alloc] initWithFrame:CGRectZero];
    self.glassTopSpecular.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.38];
    self.glassTopSpecular.userInteractionEnabled = NO;
    self.glassTopSpecular.hidden = YES;
    [self.panel addSubview:self.glassTopSpecular];

    self.panGesture = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePanelPan:)];
    self.panGesture.delegate = self;
    self.panGesture.cancelsTouchesInView = NO;
    [self.panel addGestureRecognizer:self.panGesture];

    // Collapse / Expand handle button (Liquid Glass orb)
    self.handle = [UIButton buttonWithType:UIButtonTypeCustom];
    self.handle.frame = CGRectMake(2, 2, 28, 28);
    self.handle.backgroundColor = [UIColor colorWithRed:0.08 green:0.14 blue:0.22 alpha:0.55];
    self.handle.layer.cornerRadius = 14.0;
    self.handle.layer.cornerCurve = kCACornerCurveContinuous;
    self.handle.layer.masksToBounds = YES;
    self.handle.layer.borderWidth = 1.1;
    self.handle.layer.borderColor = [UIColor colorWithRed:0.60 green:0.93 blue:1.0 alpha:0.70].CGColor;
    [self.panel addSubview:self.handle];

    self.handleBlurView = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark]];
    self.handleBlurView.frame = self.handle.bounds;
    self.handleBlurView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.handleBlurView.userInteractionEnabled = NO;
    [self.handle insertSubview:self.handleBlurView atIndex:0];

    self.handleTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTapped:)];
    [self.handleTap requireGestureRecognizerToFail:self.panGesture];
    [self.handle addGestureRecognizer:self.handleTap];
    self.handleLong = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
    self.handleLong.minimumPressDuration = 0.5;
    [self.handle addGestureRecognizer:self.handleLong];

    self.handleIcon = [[UIImageView alloc] initWithFrame:self.handle.bounds];
    self.handleIcon.contentMode = UIViewContentModeCenter;
    self.handleIcon.tintColor = DSLiquidAccent();
    self.handleIcon.userInteractionEnabled = NO;
    self.handleIcon.image = [UIImage systemImageNamed:@"chevron.right"
                                    withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:12.0
                                                                                                      weight:UIImageSymbolWeightBold]];
    [self.handle addSubview:self.handleIcon];

    // Top Liquid Glass Header Capsule Bar (hidden when collapsed)
    self.titleBox = [[UIView alloc] initWithFrame:CGRectMake(40, 6, 120, 26)];
    self.titleBox.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.09];
    self.titleBox.layer.cornerRadius = 13.0;
    self.titleBox.layer.cornerCurve = kCACornerCurveContinuous;
    self.titleBox.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.22].CGColor;
    self.titleBox.layer.borderWidth = 0.9;
    self.titleBox.clipsToBounds = YES;
    self.titleBox.userInteractionEnabled = YES;
    self.titleBox.hidden = YES;
    [self.panel addSubview:self.titleBox];

    UITapGestureRecognizer *titleTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(titleBoxTapped:)];
    [self.titleBox addGestureRecognizer:titleTap];

    // 1. Title: DARKSWORD
    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(10, 4, 82, 18)];
    self.titleLabel.text = @"DARKSWORD";
    self.titleLabel.textColor = DSLiquidAccent();
    self.titleLabel.font = [UIFont fontWithName:@"AvenirNextCondensed-HeavyItalic" size:12.5]
                           ?: [UIFont boldSystemFontOfSize:12.5];
    self.titleLabel.textAlignment = NSTextAlignmentLeft;
    self.titleLabel.lineBreakMode = NSLineBreakByClipping;
    self.titleLabel.numberOfLines = 1;
    self.titleLabel.userInteractionEnabled = NO;
    [self.titleBox addSubview:self.titleLabel];

    // 2. Mascot icon
    self.mascotView = [[UIImageView alloc] initWithFrame:CGRectMake(92, 2, 22, 22)];
    self.mascotView.image = MadnessMascotImage();
    self.mascotView.contentMode = UIViewContentModeScaleAspectFit;
    self.mascotView.userInteractionEnabled = NO;
    [self.titleBox addSubview:self.mascotView];

    // 3. Language Selector: [ ENG ] [ VIE ]
    self.btnEng = [UIButton buttonWithType:UIButtonTypeCustom];
    self.btnEng.frame = CGRectMake(120, 4, 30, 18);
    self.btnEng.layer.cornerRadius = 6.0;
    self.btnEng.clipsToBounds = YES;
    [self.btnEng setTitle:@"ENG" forState:UIControlStateNormal];
    self.btnEng.titleLabel.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightSemibold];
    [self.btnEng addTarget:self action:@selector(selectEng) forControlEvents:UIControlEventTouchUpInside];
    self.btnEng.hidden = YES;
    [self.titleBox addSubview:self.btnEng];

    self.btnVie = [UIButton buttonWithType:UIButtonTypeCustom];
    self.btnVie.frame = CGRectMake(154, 4, 28, 18);
    self.btnVie.layer.cornerRadius = 6.0;
    self.btnVie.clipsToBounds = YES;
    [self.btnVie setTitle:@"VIE" forState:UIControlStateNormal];
    self.btnVie.titleLabel.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightSemibold];
    [self.btnVie addTarget:self action:@selector(selectVie) forControlEvents:UIControlEventTouchUpInside];
    self.btnVie.hidden = YES;
    [self.titleBox addSubview:self.btnVie];

    // 4. Contact button: [ Dũng Lê ]
    self.contactBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    self.contactBtn.frame = CGRectMake(188, 4, 56, 18);
    self.contactBtn.backgroundColor = DSLiquidAccentAlpha(0.88);
    self.contactBtn.layer.cornerRadius = 9.0;
    self.contactBtn.clipsToBounds = YES;
    [self.contactBtn setTitle:@"Dũng Lê" forState:UIControlStateNormal];
    [self.contactBtn setTitleColor:[UIColor colorWithRed:0.04 green:0.10 blue:0.16 alpha:1.0] forState:UIControlStateNormal];
    self.contactBtn.titleLabel.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightBold];
    [self.contactBtn addTarget:self action:@selector(contactTapped) forControlEvents:UIControlEventTouchUpInside];
    self.contactBtn.hidden = YES;
    [self.titleBox addSubview:self.contactBtn];

    // 5. Handles
    self.handleMajed = [[UILabel alloc] initWithFrame:CGRectMake(250, 4, 72, 18)];
    self.handleMajed.text = @"Dũng Lê";
    self.handleMajed.textColor = [UIColor colorWithWhite:0.95 alpha:0.92];
    self.handleMajed.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightMedium];
    self.handleMajed.textAlignment = NSTextAlignmentLeft;
    self.handleMajed.hidden = YES;
    [self.titleBox addSubview:self.handleMajed];

    self.handleChan = [[UILabel alloc] initWithFrame:CGRectMake(328, 4, 130, 18)];
    self.handleChan.text = @"DARKSWORD~KERNEL";
    self.handleChan.textColor = [UIColor colorWithRed:0.75 green:0.94 blue:1.0 alpha:0.85];
    self.handleChan.font = [UIFont systemFontOfSize:8.5 weight:UIFontWeightSemibold];
    self.handleChan.textAlignment = NSTextAlignmentLeft;
    self.handleChan.hidden = YES;
    [self.titleBox addSubview:self.handleChan];

    // Load persisted language (default VIE)
    NSString *savedLang = [NSUserDefaults.standardUserDefaults stringForKey:@"madness_lang"];
    if (!savedLang || (![savedLang isEqualToString:@"ENG"] && ![savedLang isEqualToString:@"VIE"])) {
        savedLang = @"VIE";
    }
    self.currentLang = savedLang;
    [self updateLanguageDisplayOnly];

    // Subheader Line
    self.clockLabel = [[UILabel alloc] initWithFrame:CGRectMake(12, 35, 145, 14)];
    self.clockLabel.backgroundColor = UIColor.clearColor;
    self.clockLabel.textColor = [UIColor colorWithWhite:0.90 alpha:0.85];
    self.clockLabel.font = [UIFont systemFontOfSize:10.0 weight:UIFontWeightMedium];
    self.clockLabel.textAlignment = NSTextAlignmentLeft;
    self.clockLabel.userInteractionEnabled = NO;
    self.clockLabel.hidden = YES;
    [self.panel addSubview:self.clockLabel];

    self.batteryLabel = [[UILabel alloc] initWithFrame:CGRectMake(160, 35, 36, 14)];
    self.batteryLabel.backgroundColor = UIColor.clearColor;
    self.batteryLabel.textColor = DSLiquidAccent();
    self.batteryLabel.font = [UIFont systemFontOfSize:10.0 weight:UIFontWeightBold];
    self.batteryLabel.textAlignment = NSTextAlignmentLeft;
    self.batteryLabel.userInteractionEnabled = NO;
    self.batteryLabel.hidden = YES;
    [self.panel addSubview:self.batteryLabel];

    self.sloganLabel = [[UILabel alloc] initWithFrame:CGRectMake(200, 35, 288, 14)];
    self.sloganLabel.backgroundColor = UIColor.clearColor;
    self.sloganLabel.text = @"DARKSWORD KERNEL • CHÚC BẠN CHƠI VUI VẺ ;)";
    self.sloganLabel.textColor = [UIColor colorWithRed:0.78 green:0.94 blue:1.0 alpha:0.85];
    self.sloganLabel.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightMedium];
    self.sloganLabel.textAlignment = NSTextAlignmentRight;
    self.sloganLabel.userInteractionEnabled = NO;
    self.sloganLabel.hidden = YES;
    [self.panel addSubview:self.sloganLabel];

    // Right Content Scroll View
    CGFloat sidebarW = self.sidebarExpanded ? kMadnessSidebarExpandedW : kMadnessSidebarCollapsedW;
    CGFloat contentX = sidebarW + 14.0f;
    CGFloat contentW = kMadnessPanelW - contentX - 8.0f;
    self.scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(contentX, kMadnessHeaderH, contentW, kMadnessPanelH - kMadnessHeaderH - 8.0f)];
    self.scroll.contentSize = CGSizeMake(contentW, 300.0f);
    self.scroll.alwaysBounceVertical = YES;
    self.scroll.showsHorizontalScrollIndicator = NO;
    self.scroll.showsVerticalScrollIndicator = YES;
    self.scroll.indicatorStyle = UIScrollViewIndicatorStyleWhite;
    self.scroll.directionalLockEnabled = YES;
    self.scroll.delaysContentTouches = NO;
    self.scroll.backgroundColor = UIColor.clearColor;
    self.scroll.clipsToBounds = YES;
    self.scroll.hidden = YES;
    [self.panel addSubview:self.scroll];

    self.ttime = [[NSDateFormatter alloc] init];
    self.ttime.dateFormat = @"yyyy/MM/dd • HH:mm:ss";
}

#pragma mark - Left Sidebar (ESP / LOOT + Collapsible Arrow)

- (CGFloat)currentSidebarWidth {
    return self.sidebarExpanded ? kMadnessSidebarExpandedW : kMadnessSidebarCollapsedW;
}

- (void)buildSidebar {
    CGFloat sideW = [self currentSidebarWidth];
    CGFloat bodyH = kMadnessPanelH - kMadnessHeaderH - 8.0f;

    self.sidebarView = [[UIView alloc] initWithFrame:CGRectMake(8, kMadnessHeaderH, sideW, bodyH)];
    self.sidebarView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.06];
    self.sidebarView.layer.cornerRadius = 14.0;
    self.sidebarView.layer.cornerCurve = kCACornerCurveContinuous;
    self.sidebarView.layer.borderWidth = 0.9;
    self.sidebarView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.16].CGColor;
    self.sidebarView.clipsToBounds = YES;
    self.sidebarView.hidden = YES;
    [self.panel addSubview:self.sidebarView];

    self.sidebarDivider = [[UIView alloc] initWithFrame:CGRectMake(sideW + 11.0f, kMadnessHeaderH + 6.0f, 0.8f, bodyH - 12.0f)];
    self.sidebarDivider.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.14];
    self.sidebarDivider.hidden = YES;
    [self.panel addSubview:self.sidebarDivider];

    // Animated sliding glass indicator behind active tab
    self.sidebarIndicator = [[UIView alloc] initWithFrame:CGRectMake(6, 8, sideW - 12, 42)];
    self.sidebarIndicator.backgroundColor = DSLiquidAccentAlpha(0.24);
    self.sidebarIndicator.layer.cornerRadius = 11.0;
    self.sidebarIndicator.layer.cornerCurve = kCACornerCurveContinuous;
    self.sidebarIndicator.layer.borderWidth = 1.0;
    self.sidebarIndicator.layer.borderColor = [UIColor colorWithRed:0.55 green:0.93 blue:1.0 alpha:0.85].CGColor;
    self.sidebarIndicator.layer.shadowColor = DSLiquidAccent().CGColor;
    self.sidebarIndicator.layer.shadowOpacity = 0.40;
    self.sidebarIndicator.layer.shadowRadius = 7.0;
    self.sidebarIndicator.layer.shadowOffset = CGSizeZero;
    self.sidebarIndicator.userInteractionEnabled = NO;
    [self.sidebarView addSubview:self.sidebarIndicator];

    const CGFloat btnW = sideW - 12.0f;
    const CGFloat btnH = 42.0f;
    const CGFloat gap = 6.0f;
    const CGFloat topY = 8.0f;

    self.tabTitles = @[@"ESP", @"LOOT"];

    UIButton *tabEsp = [self makeSidebarTabButtonWithTitle:@"ESP"
                                                symbolName:@"eye.fill"
                                                       tag:0
                                                     frame:CGRectMake(6, topY + 0 * (btnH + gap), btnW, btnH)];
    UIButton *tabLoot = [self makeSidebarTabButtonWithTitle:@"LOOT"
                                                 symbolName:@"shippingbox.fill"
                                                        tag:1
                                                      frame:CGRectMake(6, topY + 1 * (btnH + gap), btnW, btnH)];

    [self.sidebarView addSubview:tabEsp];
    [self.sidebarView addSubview:tabLoot];
    self.tabButtons = @[tabEsp, tabLoot];

    // Bottom arrow button to expand / collapse sidebar labels
    self.sidebarToggleBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    self.sidebarToggleBtn.frame = CGRectMake(6, bodyH - 34.0f, btnW, 28.0f);
    self.sidebarToggleBtn.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    self.sidebarToggleBtn.layer.cornerRadius = 9.0;
    self.sidebarToggleBtn.layer.cornerCurve = kCACornerCurveContinuous;
    self.sidebarToggleBtn.layer.borderWidth = 0.8;
    self.sidebarToggleBtn.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.18].CGColor;
    self.sidebarToggleBtn.tintColor = DSLiquidAccent();
    [self.sidebarToggleBtn addTarget:self action:@selector(sidebarToggleTapped:) forControlEvents:UIControlEventTouchUpInside];
    [self.sidebarView addSubview:self.sidebarToggleBtn];
}

- (void)sidebarToggleTapped:(UIButton *)sender {
    (void)sender;
    [self.haptic impactOccurred];
    self.sidebarExpanded = !self.sidebarExpanded;
    [NSUserDefaults.standardUserDefaults setBool:self.sidebarExpanded forKey:@"madness_sidebar_expanded"];
    [self applySidebarStateAnimated:YES];
}

- (void)layoutTabPagesForWidth:(CGFloat)pageW {
    const CGFloat pad = 6.0f;
    const CGFloat gap = 10.0f;
    const CGFloat colW = MAX(60.0f, (pageW - pad * 2.0f - gap) * 0.5f);
    const CGFloat x0 = pad;
    const CGFloat x1 = pad + colW + gap;
    const CGFloat btnH = 30.0f;
    const CGFloat fullW = MAX(120.0f, pageW - pad * 2.0f);

    if (self.tabPages.count >= 2) {
        self.tabPages[0].frame = CGRectMake(0, 0, pageW, 324.0f);
        self.tabPages[1].frame = CGRectMake(0, 0, pageW, 396.0f);
    }

    // Tab 0: ESP (12 toggles + distance slider + reset button)
    self.btnEspEnable.frame = CGRectMake(x0, 26, colW, btnH);
    self.btnLine.frame = CGRectMake(x1, 26, colW, btnH);
    self.btnEnemyNum.frame = CGRectMake(x0, 62, colW, btnH);
    self.btnHealth.frame = CGRectMake(x1, 62, colW, btnH);
    self.btnBone.frame = CGRectMake(x0, 98, colW, btnH);
    self.btnRadar.frame = CGRectMake(x1, 98, colW, btnH);
    self.btnName.frame = CGRectMake(x0, 134, colW, btnH);
    self.btnDist.frame = CGRectMake(x1, 134, colW, btnH);
    self.btn3D.frame = CGRectMake(x0, 170, colW, btnH);
    self.btnArrow.frame = CGRectMake(x1, 170, colW, btnH);
    self.btnTeam.frame = CGRectMake(x0, 206, colW, btnH);
    self.btnFlag.frame = CGRectMake(x1, 206, colW, btnH);
    self.sliderEspDist.frame = CGRectMake(x0, 244, fullW, 28);
    self.btnResetAll.frame = CGRectMake(x0, 280, fullW, btnH);

    // Tab 1: LOOT (8 material toggles + 8 weapon/armor toggles + item distance slider)
    self.btnMatEnable.frame = CGRectMake(x0, 26, colW, btnH);
    self.btnVeh.frame = CGRectMake(x1, 26, colW, btnH);
    self.btnGrenade.frame = CGRectMake(x0, 62, colW, btnH);
    self.btnLootBox.frame = CGRectMake(x1, 62, colW, btnH);
    self.btnFlareGun.frame = CGRectMake(x0, 98, colW, btnH);
    self.btnAirdrop.frame = CGRectMake(x1, 98, colW, btnH);
    self.btnAccessory.frame = CGRectMake(x0, 134, colW, btnH);
    self.btnDrug.frame = CGRectMake(x1, 134, colW, btnH);

    self.btnWeaponAR.frame = CGRectMake(x0, 198, colW, btnH);
    self.btnWeaponSMG.frame = CGRectMake(x1, 198, colW, btnH);
    self.btnWeaponShotgun.frame = CGRectMake(x0, 234, colW, btnH);
    self.btnWeaponSniper.frame = CGRectMake(x1, 234, colW, btnH);
    self.btnArmorLv1.frame = CGRectMake(x0, 270, colW, btnH);
    self.btnArmorLv2.frame = CGRectMake(x1, 270, colW, btnH);
    self.btnArmorLv3.frame = CGRectMake(x0, 306, colW, btnH);
    self.btnAmmo.frame = CGRectMake(x1, 306, colW, btnH);
    self.sliderItemDist.frame = CGRectMake(x0, 346, fullW, 28);
}

- (void)applySidebarStateAnimated:(BOOL)animated {
    CGFloat sideW = [self currentSidebarWidth];
    CGFloat panelW = self.asize ? self.panel.bounds.size.width : kMadnessPanelW;
    CGFloat panelH = self.asize ? self.panel.bounds.size.height : kMadnessPanelH;
    if (panelW < 200.0f) panelW = kMadnessPanelW;
    if (panelH < 150.0f) panelH = kMadnessPanelH;

    CGFloat bodyH = MAX(140.0f, panelH - kMadnessHeaderH - 8.0f);
    CGFloat contentX = sideW + 14.0f;
    CGFloat contentW = MAX(160.0f, panelW - contentX - 8.0f);

    const CGFloat btnW = sideW - 12.0f;
    const CGFloat btnH = 42.0f;
    const CGFloat gap = 6.0f;
    const CGFloat topY = 8.0f;

    NSString *arrowName = self.sidebarExpanded ? @"chevron.left" : @"chevron.right";
    UIImageSymbolConfiguration *arrowCfg =
        [UIImageSymbolConfiguration configurationWithPointSize:11.5 weight:UIImageSymbolWeightBold];
    [self.sidebarToggleBtn setImage:[UIImage systemImageNamed:arrowName withConfiguration:arrowCfg]
                           forState:UIControlStateNormal];

    for (NSUInteger i = 0; i < self.tabButtons.count; i++) {
        UIButton *b = self.tabButtons[i];
        if (self.sidebarExpanded) {
            NSString *t = (i < self.tabTitles.count) ? self.tabTitles[i] : @"";
            [b setTitle:[NSString stringWithFormat:@"  %@", t] forState:UIControlStateNormal];
            b.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
            b.contentEdgeInsets = UIEdgeInsetsMake(0, 12, 0, 8);
        } else {
            [b setTitle:@"" forState:UIControlStateNormal];
            b.contentHorizontalAlignment = UIControlContentHorizontalAlignmentCenter;
            b.contentEdgeInsets = UIEdgeInsetsZero;
        }
    }

    void (^layoutBlock)(void) = ^{
        self.sidebarView.frame = CGRectMake(8, kMadnessHeaderH, sideW, bodyH);
        self.sidebarDivider.frame = CGRectMake(sideW + 11.0f, kMadnessHeaderH + 6.0f, 0.8f, MAX(20, bodyH - 12.0f));
        for (NSUInteger i = 0; i < self.tabButtons.count; i++) {
            self.tabButtons[i].frame = CGRectMake(6, topY + i * (btnH + gap), btnW, btnH);
        }
        if (self.selectedTabIndex < self.tabButtons.count) {
            self.sidebarIndicator.frame = self.tabButtons[self.selectedTabIndex].frame;
        }
        self.sidebarToggleBtn.frame = CGRectMake(6, bodyH - 34.0f, btnW, 28.0f);

        self.scroll.frame = CGRectMake(contentX, kMadnessHeaderH, contentW, bodyH);
        [self layoutTabPagesForWidth:contentW];
        if (self.selectedTabIndex < self.tabPages.count) {
            UIView *activePage = self.tabPages[self.selectedTabIndex];
            self.scroll.contentSize = CGSizeMake(contentW, MAX(activePage.frame.size.height, bodyH));
        }
        [self.scroll layoutIfNeeded];
    };

    if (animated) {
        [UIView animateWithDuration:0.28
                              delay:0
             usingSpringWithDamping:0.82
              initialSpringVelocity:0.5
                            options:UIViewAnimationOptionAllowUserInteraction
                         animations:layoutBlock
                         completion:nil];
    } else {
        layoutBlock();
    }
}

- (void)sidebarTabTapped:(UIButton *)sender {
    [self.haptic impactOccurred];
    [self selectTabIndex:(NSUInteger)sender.tag animated:YES];
}

- (void)selectTabIndex:(NSUInteger)index animated:(BOOL)animated {
    if (index >= self.tabButtons.count) index = 0;
    self.selectedTabIndex = index;

    UIButton *activeBtn = self.tabButtons[index];
    CGRect targetIndicatorFrame = activeBtn.frame;

    void (^updateTabStyles)(void) = ^{
        self.sidebarIndicator.frame = targetIndicatorFrame;
        for (NSUInteger i = 0; i < self.tabButtons.count; i++) {
            UIButton *b = self.tabButtons[i];
            BOOL selected = (i == index);
            UIColor *col = selected ? UIColor.whiteColor : [UIColor colorWithWhite:0.84 alpha:0.68];
            b.tintColor = selected ? DSLiquidAccent() : col;
            [b setTitleColor:col forState:UIControlStateNormal];
        }
    };

    if (animated) {
        [UIView animateWithDuration:0.32
                              delay:0
             usingSpringWithDamping:0.78
              initialSpringVelocity:0.6
                            options:UIViewAnimationOptionAllowUserInteraction
                         animations:updateTabStyles
                         completion:nil];
    } else {
        updateTabStyles();
    }

    // Show selected page with subtle glass fade + slide animation
    for (NSUInteger i = 0; i < self.tabPages.count; i++) {
        UIView *page = self.tabPages[i];
        BOOL show = (i == index);
        if (show) {
            page.hidden = NO;
            if (animated) {
                page.alpha = 0.0;
                page.transform = CGAffineTransformMakeTranslation(0, 8.0);
                [UIView animateWithDuration:0.22
                                      delay:0
                                    options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionAllowUserInteraction
                                 animations:^{
                    page.alpha = 1.0;
                    page.transform = CGAffineTransformIdentity;
                } completion:nil];
            } else {
                page.alpha = 1.0;
                page.transform = CGAffineTransformIdentity;
            }
            self.scroll.contentSize = CGSizeMake(self.scroll.bounds.size.width, MAX(page.frame.size.height, self.scroll.bounds.size.height));
            [self.scroll setContentOffset:CGPointZero animated:NO];
        } else {
            page.hidden = YES;
            page.alpha = 0.0;
        }
    }
}

#pragma mark - Circular Radar HUD (DRAW SRADAR)

- (void)buildRadarHUD {
    CGFloat rx = 47.0f, ry = 47.0f;
    self.dragMap = [UIButton buttonWithType:UIButtonTypeCustom];

    CGFloat startX = 520.0f;
    CGFloat startY = 220.0f;
    id rxSaved = [NSUserDefaults.standardUserDefaults objectForKey:@"madness_radar_x"];
    id rySaved = [NSUserDefaults.standardUserDefaults objectForKey:@"madness_radar_y"];
    if (rxSaved && rySaved) {
        startX = [rxSaved floatValue] - rx;
        startY = [rySaved floatValue] - ry;
    }
    self.dragMap.frame = CGRectMake(startX, startY, 94.0f, 94.0f);
    self.dragMap.backgroundColor = UIColor.clearColor;
    self.dragMap.layer.cornerRadius = 47.0f;
    self.dragMap.clipsToBounds = NO;
    self.dragMap.hidden = !g_pubgEspRadar;
    [self addSubview:self.dragMap];

    UIPanGestureRecognizer *radarPan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleRadarPan:)];
    [self.dragMap addGestureRecognizer:radarPan];

    self.radarBgLayer = [CAShapeLayer layer];
    self.radarBgLayer.path = [UIBezierPath bezierPathWithArcCenter:CGPointMake(rx, ry) radius:47.0f startAngle:0 endAngle:(CGFloat)(2*M_PI) clockwise:YES].CGPath;
    self.radarBgLayer.fillColor = [UIColor colorWithRed:0.04f green:0.06f blue:0.08f alpha:0.55f].CGColor;
    self.radarBgLayer.strokeColor = [UIColor clearColor].CGColor;
    [self.dragMap.layer addSublayer:self.radarBgLayer];

    UIBezierPath *line = [UIBezierPath bezierPath];
    [line moveToPoint:CGPointMake(rx, ry)];
    [line addLineToPoint:CGPointMake(rx - 33.0f, ry - 33.0f)];
    [line moveToPoint:CGPointMake(rx, ry)];
    [line addLineToPoint:CGPointMake(rx + 33.0f, ry - 33.0f)];
    self.ViewLine = [CAShapeLayer layer];
    self.ViewLine.path = line.CGPath;
    self.ViewLine.strokeColor = [UIColor colorWithWhite:1.0 alpha:0.6].CGColor;
    self.ViewLine.lineWidth = 1.0f;
    [self.dragMap.layer addSublayer:self.ViewLine];

    self.radacircle = [CAShapeLayer layer];
    self.radacircle.path = [UIBezierPath bezierPathWithArcCenter:CGPointMake(rx, ry) radius:17.0f startAngle:0 endAngle:(CGFloat)(2*M_PI) clockwise:YES].CGPath;
    self.radacircle.strokeColor = DSColorDanger().CGColor;
    self.radacircle.fillColor = UIColor.clearColor.CGColor;
    self.radacircle.lineWidth = 1.0f;
    [self.dragMap.layer addSublayer:self.radacircle];

    self.radacircle2 = [CAShapeLayer layer];
    self.radacircle2.path = [UIBezierPath bezierPathWithArcCenter:CGPointMake(rx, ry) radius:32.0f startAngle:0 endAngle:(CGFloat)(2*M_PI) clockwise:YES].CGPath;
    self.radacircle2.strokeColor = DSColorWarning().CGColor;
    self.radacircle2.fillColor = UIColor.clearColor.CGColor;
    self.radacircle2.lineWidth = 1.0f;
    [self.dragMap.layer addSublayer:self.radacircle2];

    self.radacircle3 = [CAShapeLayer layer];
    self.radacircle3.path = [UIBezierPath bezierPathWithArcCenter:CGPointMake(rx, ry) radius:47.0f startAngle:0 endAngle:(CGFloat)(2*M_PI) clockwise:YES].CGPath;
    self.radacircle3.strokeColor = DSColorAccent().CGColor;
    self.radacircle3.fillColor = UIColor.clearColor.CGColor;
    self.radacircle3.lineWidth = 1.0f;
    [self.dragMap.layer addSublayer:self.radacircle3];

    NSDictionary *noAnim = @{@"path": NSNull.null, @"hidden": NSNull.null};

    self.radarDotsLayer = [CAShapeLayer layer];
    self.radarDotsLayer.actions = noAnim;
    self.radarDotsLayer.fillColor = [UIColor colorWithRed:1.0f green:0.12f blue:0.12f alpha:1.0f].CGColor;
    self.radarDotsLayer.strokeColor = [UIColor whiteColor].CGColor;
    self.radarDotsLayer.lineWidth = 0.8f;
    [self.dragMap.layer addSublayer:self.radarDotsLayer];

    self.radarKnockedDotsLayer = [CAShapeLayer layer];
    self.radarKnockedDotsLayer.actions = noAnim;
    self.radarKnockedDotsLayer.fillColor = [UIColor colorWithRed:1.0f green:0.55f blue:0.0f alpha:1.0f].CGColor;
    self.radarKnockedDotsLayer.strokeColor = [UIColor blackColor].CGColor;
    self.radarKnockedDotsLayer.lineWidth = 0.8f;
    [self.dragMap.layer addSublayer:self.radarKnockedDotsLayer];

    UIBezierPath *tri = [UIBezierPath bezierPath];
    [tri moveToPoint:CGPointMake(rx - 5.0f, ry + 5.0f)];
    [tri addLineToPoint:CGPointMake(rx + 5.0f, ry + 5.0f)];
    [tri addLineToPoint:CGPointMake(rx, ry - 5.0f)];
    [tri closePath];
    self.triangleMaskLayer = [CAShapeLayer layer];
    self.triangleMaskLayer.path = tri.CGPath;
    self.triangleMaskLayer.strokeColor = DSColorAccent().CGColor;
    self.triangleMaskLayer.fillColor = DSColorAccent().CGColor;
    [self.dragMap.layer addSublayer:self.triangleMaskLayer];
}

- (void)updateRadarWithPlayers:(nullable const void *)players count:(int)count {
    if (!self.dragMap || self.dragMap.hidden || !g_pubgEspRadar || !players || count <= 0) {
        if ((self.radarDotsLayer && self.radarDotsLayer.path != nil) ||
            (self.radarKnockedDotsLayer && self.radarKnockedDotsLayer.path != nil)) {
            [CATransaction begin];
            [CATransaction setDisableActions:YES];
            if (self.radarDotsLayer && self.radarDotsLayer.path != nil) self.radarDotsLayer.path = nil;
            if (self.radarKnockedDotsLayer && self.radarKnockedDotsLayer.path != nil) self.radarKnockedDotsLayer.path = nil;
            [CATransaction commit];
        }
        return;
    }

    const DSPUBGProjectedPlayer *playerList = (const DSPUBGProjectedPlayer *)players;
    const CGFloat rx = 47.0f;
    const CGFloat ry = 47.0f;
    const CGFloat maxRadius = 43.5f;
    const CGFloat scale = 43.5f / 150.0f;
    const CGFloat dotRadius = 2.8f;
    const CGFloat dotDiameter = dotRadius * 2.0f;

    CGMutablePathRef alivePath = CGPathCreateMutable();
    CGMutablePathRef knockedPath = CGPathCreateMutable();
    int aliveCount = 0;
    int knockedCount = 0;

    for (int i = 0; i < count; i++) {
        const DSPUBGProjectedPlayer &p = playerList[i];
        if (p.isDead) continue;

        float relX = p.camRelX * 0.01f;
        float relZ = p.camRelZ * 0.01f;

        if (isnan(relX) || isnan(relZ) || isinf(relX) || isinf(relZ)) continue;

        float ox = relX * scale;
        float oy = -relZ * scale;

        float dist = hypotf(ox, oy);
        if (dist > maxRadius) {
            if (dist > 0.001f) {
                ox = (ox / dist) * maxRadius;
                oy = (oy / dist) * maxRadius;
            } else {
                continue;
            }
        }

        CGFloat dotX = (CGFloat)(roundf((float)(rx + ox) * 2.0f) * 0.5f);
        CGFloat dotY = (CGFloat)(roundf((float)(ry + oy) * 2.0f) * 0.5f);
        CGRect r = CGRectMake(dotX - dotRadius, dotY - dotRadius, dotDiameter, dotDiameter);

        if (p.isKnocked) {
            CGPathAddEllipseInRect(knockedPath, NULL, r);
            knockedCount++;
        } else {
            CGPathAddEllipseInRect(alivePath, NULL, r);
            aliveCount++;
        }
    }

    CGPathRef targetAlive = (aliveCount > 0) ? alivePath : NULL;
    CGPathRef targetKnocked = (knockedCount > 0) ? knockedPath : NULL;
    BOOL updateAlive = self.radarDotsLayer &&
        ((targetAlive == NULL) != (self.radarDotsLayer.path == NULL) ||
         (targetAlive && self.radarDotsLayer.path && !CGPathEqualToPath(self.radarDotsLayer.path, targetAlive)));
    BOOL updateKnocked = self.radarKnockedDotsLayer &&
        ((targetKnocked == NULL) != (self.radarKnockedDotsLayer.path == NULL) ||
         (targetKnocked && self.radarKnockedDotsLayer.path && !CGPathEqualToPath(self.radarKnockedDotsLayer.path, targetKnocked)));

    if (updateAlive || updateKnocked) {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        if (updateAlive) self.radarDotsLayer.path = targetAlive;
        if (updateKnocked) self.radarKnockedDotsLayer.path = targetKnocked;
        [CATransaction commit];
    }
    CGPathRelease(alivePath);
    CGPathRelease(knockedPath);
}

#pragma mark - Tab Pages Content

- (void)buildTabPages {
    __weak typeof(self) weakSelf = self;

    const CGFloat sideW = [self currentSidebarWidth];
    const CGFloat pageW = kMadnessPanelW - (sideW + 14.0f) - 8.0f;
    const CGFloat pad = 6.0f;
    const CGFloat gap = 10.0f;
    const CGFloat colW = (pageW - pad * 2.0f - gap) * 0.5f;
    const CGFloat x0 = pad;
    const CGFloat x1 = pad + colW + gap;
    const CGFloat btnH = 30.0f;
    const CGFloat fullW = pageW - pad * 2.0f;

    // =========================================================================
    // TAB 0: ESP
    // =========================================================================
    UIView *pageEsp = [[UIView alloc] initWithFrame:CGRectMake(0, 0, pageW, 324.0f)];
    pageEsp.backgroundColor = UIColor.clearColor;
    [self.scroll addSubview:pageEsp];

    self.headerEsp = [self addSectionHeader:@"ESP PANEL" atY:4.0 inView:pageEsp];

    self.btnEspEnable = [self btn:@"ENABLE" frame:CGRectMake(x0, 26, colW, btnH) inView:pageEsp italic:NO];
    self.btnEspEnable.on = ds_hosted_esp_enabled();
    self.btnEspEnable.onToggle = ^(BOOL isOn) {
        ds_hosted_esp_set_enabled(isOn);
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedEspEnabledKey];
    };

    self.btnLine = [self btn:@"DRAW LINE" frame:CGRectMake(x1, 26, colW, btnH) inView:pageEsp italic:NO];
    self.btnLine.on = g_pubgEspLine;
    self.btnLine.onToggle = ^(BOOL isOn) {
        g_pubgEspLine = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_line"];
    };

    self.btnEnemyNum = [self btn:@"ENEMY NUMBER" frame:CGRectMake(x0, 62, colW, btnH) inView:pageEsp italic:NO];
    self.btnEnemyNum.on = g_pubgEspEnemyNumber;
    self.btnEnemyNum.onToggle = ^(BOOL isOn) {
        g_pubgEspEnemyNumber = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_enemy_num"];
    };

    self.btnHealth = [self btn:@"PLAYER HEALTH" frame:CGRectMake(x1, 62, colW, btnH) inView:pageEsp italic:NO];
    self.btnHealth.on = g_pubgEspHealth;
    self.btnHealth.onToggle = ^(BOOL isOn) {
        g_pubgEspHealth = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_health"];
    };

    self.btnBone = [self btn:@"DRAW BONE" frame:CGRectMake(x0, 98, colW, btnH) inView:pageEsp italic:NO];
    self.btnBone.on = g_pubgEspSkeleton;
    self.btnBone.onToggle = ^(BOOL isOn) {
        g_pubgEspSkeleton = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_skeleton"];
    };

    self.btnRadar = [self btn:@"DRAW SRADAR" frame:CGRectMake(x1, 98, colW, btnH) inView:pageEsp italic:NO];
    self.btnRadar.on = g_pubgEspRadar;
    self.btnRadar.onToggle = ^(BOOL isOn) {
        g_pubgEspRadar = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_radar"];
        weakSelf.dragMap.hidden = !isOn;
    };

    self.btnName = [self btn:@"PLAYER NAME" frame:CGRectMake(x0, 134, colW, btnH) inView:pageEsp italic:NO];
    self.btnName.on = g_pubgEspName;
    self.btnName.onToggle = ^(BOOL isOn) {
        g_pubgEspName = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_name"];
    };

    self.btnDist = [self btn:@"PLAYER DIS" frame:CGRectMake(x1, 134, colW, btnH) inView:pageEsp italic:NO];
    self.btnDist.on = g_pubgEspDist;
    self.btnDist.onToggle = ^(BOOL isOn) {
        g_pubgEspDist = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_dist"];
    };

    self.btn3D = [self btn:@"3D BOX" frame:CGRectMake(x0, 170, colW, btnH) inView:pageEsp italic:NO];
    self.btn3D.on = g_pubgEspBox;
    self.btn3D.onToggle = ^(BOOL isOn) {
        g_pubgEspBox = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_box"];
    };

    self.btnArrow = [self btn:@"ARROW 360" frame:CGRectMake(x1, 170, colW, btnH) inView:pageEsp italic:NO];
    self.btnArrow.on = g_pubgEspArrow;
    self.btnArrow.onToggle = ^(BOOL isOn) {
        g_pubgEspArrow = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_arrow"];
    };

    self.btnTeam = [self btn:@"PLAYER TEAM" frame:CGRectMake(x0, 206, colW, btnH) inView:pageEsp italic:NO];
    self.btnTeam.on = g_pubgEspTeam;
    self.btnTeam.onToggle = ^(BOOL isOn) {
        g_pubgEspTeam = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_team"];
    };

    self.btnFlag = [self btn:@"PLAYER FLAG" frame:CGRectMake(x1, 206, colW, btnH) inView:pageEsp italic:NO];
    self.btnFlag.on = g_pubgEspFlag;
    self.btnFlag.onToggle = ^(BOOL isOn) {
        g_pubgEspFlag = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_flag"];
    };

    self.sliderEspDist = [[MenuSliderRow alloc] initWithFrame:CGRectMake(x0, 244, fullW, 28) min:50 max:500 value:g_dspubgMaxDistance name:@"DISTANCE"];
    self.sliderEspDist.displayMode = MenuSliderDisplayRaw;
    self.sliderEspDist.onChange = ^(float v) {
        g_dspubgMaxDistance = v;
    };
    self.sliderEspDist.onCommit = ^(float v) {
        g_dspubgMaxDistance = v;
        [NSUserDefaults.standardUserDefaults setFloat:v forKey:@"pubg_zoom_dist"];
    };
    [pageEsp addSubview:self.sliderEspDist];

    self.btnResetAll = [self btn:@"RESET ALL" frame:CGRectMake(x0, 280, fullW, btnH) inView:pageEsp italic:NO];
    self.btnResetAll.on = NO;
    self.btnResetAll.onToggle = ^(BOOL isOn) {
        (void)isOn;
        [weakSelf resetToDefaults];
        weakSelf.btnResetAll.on = NO;
    };

    // =========================================================================
    // TAB 1: LOOT / MATERIAL
    // =========================================================================
    UIView *pageLoot = [[UIView alloc] initWithFrame:CGRectMake(0, 0, pageW, 396.0f)];
    pageLoot.backgroundColor = UIColor.clearColor;
    [self.scroll addSubview:pageLoot];

    self.headerMaterial = [self addSectionHeader:@"MATERIAL PANEL" atY:4.0 inView:pageLoot];

    self.btnMatEnable = [self btn:@"ENABLE" frame:CGRectMake(x0, 26, colW, btnH) inView:pageLoot italic:NO];
    self.btnMatEnable.on = (g_pubgEspWeaponAR || g_pubgEspWeaponSMG || g_pubgEspWeaponShotgun ||
                            g_pubgEspWeaponSniper || g_pubgEspArmorLv1 || g_pubgEspArmorLv2 ||
                            g_pubgEspArmorLv3 || g_pubgEspScope || g_pubgEspVehicle ||
                            g_pubgEspCrate || g_pubgEspDrug || g_pubgEspFlareGun || g_pubgEspAmmo);
    self.btnMatEnable.onToggle = ^(BOOL isOn) {
        weakSelf.btnVeh.on = isOn;
        weakSelf.btnGrenade.on = isOn;
        weakSelf.btnLootBox.on = isOn;
        weakSelf.btnFlareGun.on = isOn;
        weakSelf.btnAirdrop.on = isOn;
        weakSelf.btnAccessory.on = isOn;
        weakSelf.btnDrug.on = isOn;
        weakSelf.btnWeaponAR.on = isOn;
        weakSelf.btnWeaponSMG.on = isOn;
        weakSelf.btnWeaponShotgun.on = isOn;
        weakSelf.btnWeaponSniper.on = isOn;
        weakSelf.btnArmorLv1.on = isOn;
        weakSelf.btnArmorLv2.on = isOn;
        weakSelf.btnArmorLv3.on = isOn;
        weakSelf.btnAmmo.on = isOn;

        g_pubgEspWeapon = isOn;
        g_pubgEspArmor = isOn;
        g_pubgEspBag = isOn;
        g_pubgEspScope = isOn;
        g_pubgEspCrate = isOn;
        g_pubgEspVehicle = isOn;
        g_pubgEspVehicleHp = isOn;
        g_pubgEspVehicleFuel = isOn;
        g_pubgEspGrenade = isOn;
        g_pubgEspFlareGun = isOn;
        g_pubgEspDrug = isOn;
        g_pubgEspWeaponAR = isOn;
        g_pubgEspWeaponSMG = isOn;
        g_pubgEspWeaponShotgun = isOn;
        g_pubgEspWeaponSniper = isOn;
        g_pubgEspArmorLv1 = isOn;
        g_pubgEspArmorLv2 = isOn;
        g_pubgEspArmorLv3 = isOn;
        g_pubgEspAmmo = isOn;

        NSUserDefaults *def = NSUserDefaults.standardUserDefaults;
        [def setBool:isOn forKey:@"pubg_weapon"];
        [def setBool:isOn forKey:@"pubg_armor"];
        [def setBool:isOn forKey:@"pubg_scope"];
        [def setBool:isOn forKey:@"pubg_bag"];
        [def setBool:isOn forKey:@"pubg_crate"];
        [def setBool:isOn forKey:@"pubg_vehicle"];
        [def setBool:isOn forKey:@"pubg_grenade"];
        [def setBool:isOn forKey:@"pubg_flaregun"];
        [def setBool:isOn forKey:@"pubg_drug"];
        [def setBool:isOn forKey:@"pubg_weapon_ar"];
        [def setBool:isOn forKey:@"pubg_weapon_smg"];
        [def setBool:isOn forKey:@"pubg_weapon_shotgun"];
        [def setBool:isOn forKey:@"pubg_weapon_sniper"];
        [def setBool:isOn forKey:@"pubg_armor_lv1"];
        [def setBool:isOn forKey:@"pubg_armor_lv2"];
        [def setBool:isOn forKey:@"pubg_armor_lv3"];
        [def setBool:isOn forKey:@"pubg_ammo"];
    };

    self.btnVeh = [self btn:@"VEHICLE" frame:CGRectMake(x1, 26, colW, btnH) inView:pageLoot italic:NO];
    self.btnVeh.on = g_pubgEspVehicle;
    self.btnVeh.onToggle = ^(BOOL isOn) {
        g_pubgEspVehicle = isOn;
        g_pubgEspVehicleHp = isOn;
        g_pubgEspVehicleFuel = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_vehicle"];
    };

    self.btnGrenade = [self btn:@"GRENADE WARN" frame:CGRectMake(x0, 62, colW, btnH) inView:pageLoot italic:NO];
    self.btnGrenade.on = g_pubgEspGrenade;
    self.btnGrenade.onToggle = ^(BOOL isOn) {
        g_pubgEspGrenade = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_grenade"];
    };

    self.btnLootBox = [self btn:@"LOOT BOX" frame:CGRectMake(x1, 62, colW, btnH) inView:pageLoot italic:NO];
    self.btnLootBox.on = g_pubgEspCrate;
    self.btnLootBox.onToggle = ^(BOOL isOn) {
        g_pubgEspCrate = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_crate"];
    };

    self.btnFlareGun = [self btn:@"FLARE GUN" frame:CGRectMake(x0, 98, colW, btnH) inView:pageLoot italic:NO];
    self.btnFlareGun.on = g_pubgEspFlareGun;
    self.btnFlareGun.onToggle = ^(BOOL isOn) {
        g_pubgEspFlareGun = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_flaregun"];
    };

    self.btnAirdrop = [self btn:@"AIRDROP" frame:CGRectMake(x1, 98, colW, btnH) inView:pageLoot italic:NO];
    self.btnAirdrop.on = g_pubgEspCrate;
    self.btnAirdrop.onToggle = ^(BOOL isOn) {
        g_pubgEspCrate = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_crate"];
    };

    self.btnAccessory = [self btn:@"ACCESSORY" frame:CGRectMake(x0, 134, colW, btnH) inView:pageLoot italic:NO];
    self.btnAccessory.on = g_pubgEspScope;
    self.btnAccessory.onToggle = ^(BOOL isOn) {
        g_pubgEspScope = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_scope"];
    };

    self.btnDrug = [self btn:@"DRUG" frame:CGRectMake(x1, 134, colW, btnH) inView:pageLoot italic:NO];
    self.btnDrug.on = g_pubgEspDrug;
    self.btnDrug.onToggle = ^(BOOL isOn) {
        g_pubgEspDrug = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_drug"];
    };

    self.headerWeapons = [self addSectionHeader:@"WEAPONS & ARMOR" atY:176.0 inView:pageLoot];

    self.btnWeaponAR = [self btn:@"AR" frame:CGRectMake(x0, 198, colW, btnH) inView:pageLoot italic:NO];
    self.btnWeaponAR.on = g_pubgEspWeaponAR;
    self.btnWeaponAR.onToggle = ^(BOOL isOn) {
        g_pubgEspWeaponAR = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_weapon_ar"];
    };

    self.btnWeaponSMG = [self btn:@"SMG" frame:CGRectMake(x1, 198, colW, btnH) inView:pageLoot italic:NO];
    self.btnWeaponSMG.on = g_pubgEspWeaponSMG;
    self.btnWeaponSMG.onToggle = ^(BOOL isOn) {
        g_pubgEspWeaponSMG = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_weapon_smg"];
    };

    self.btnWeaponShotgun = [self btn:@"SHOTGUN" frame:CGRectMake(x0, 234, colW, btnH) inView:pageLoot italic:NO];
    self.btnWeaponShotgun.on = g_pubgEspWeaponShotgun;
    self.btnWeaponShotgun.onToggle = ^(BOOL isOn) {
        g_pubgEspWeaponShotgun = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_weapon_shotgun"];
    };

    self.btnWeaponSniper = [self btn:@"SNIPER" frame:CGRectMake(x1, 234, colW, btnH) inView:pageLoot italic:NO];
    self.btnWeaponSniper.on = g_pubgEspWeaponSniper;
    self.btnWeaponSniper.onToggle = ^(BOOL isOn) {
        g_pubgEspWeaponSniper = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_weapon_sniper"];
    };

    self.btnArmorLv1 = [self btn:@"LEVEL 1" frame:CGRectMake(x0, 270, colW, btnH) inView:pageLoot italic:NO];
    self.btnArmorLv1.on = g_pubgEspArmorLv1;
    self.btnArmorLv1.onToggle = ^(BOOL isOn) {
        g_pubgEspArmorLv1 = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_armor_lv1"];
    };

    self.btnArmorLv2 = [self btn:@"LEVEL 2" frame:CGRectMake(x1, 270, colW, btnH) inView:pageLoot italic:NO];
    self.btnArmorLv2.on = g_pubgEspArmorLv2;
    self.btnArmorLv2.onToggle = ^(BOOL isOn) {
        g_pubgEspArmorLv2 = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_armor_lv2"];
    };

    self.btnArmorLv3 = [self btn:@"LEVEL 3" frame:CGRectMake(x0, 306, colW, btnH) inView:pageLoot italic:NO];
    self.btnArmorLv3.on = g_pubgEspArmorLv3;
    self.btnArmorLv3.onToggle = ^(BOOL isOn) {
        g_pubgEspArmorLv3 = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_armor_lv3"];
    };

    self.btnAmmo = [self btn:@"AMMO" frame:CGRectMake(x1, 306, colW, btnH) inView:pageLoot italic:NO];
    self.btnAmmo.on = g_pubgEspAmmo;
    self.btnAmmo.onToggle = ^(BOOL isOn) {
        g_pubgEspAmmo = isOn;
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:@"pubg_ammo"];
    };

    self.sliderItemDist = [[MenuSliderRow alloc] initWithFrame:CGRectMake(x0, 346, fullW, 28) min:50 max:500 value:g_pubgItemMaxDistance name:@"DISTANCE"];
    self.sliderItemDist.displayMode = MenuSliderDisplayRaw;
    self.sliderItemDist.onChange = ^(float v) {
        g_pubgItemMaxDistance = v;
    };
    self.sliderItemDist.onCommit = ^(float v) {
        g_pubgItemMaxDistance = v;
        [NSUserDefaults.standardUserDefaults setFloat:v forKey:@"pubg_item_dist"];
    };
    [pageLoot addSubview:self.sliderItemDist];

    self.tabPages = @[pageEsp, pageLoot];
}

#pragma mark - Clock & Contact

- (void)startClock {
    self.lastBatteryPct = -1;
    [UIDevice currentDevice].batteryMonitoringEnabled = YES;
    self.clockTimer = [NSTimer scheduledTimerWithTimeInterval:1.0 target:self selector:@selector(tickClock) userInfo:nil repeats:YES];
    self.clockTimer.tolerance = 0.25;
}

- (void)willMoveToSuperview:(UIView *)newSuperview {
    [super willMoveToSuperview:newSuperview];
    if (!newSuperview) {
        [self.clockTimer invalidate];
        self.clockTimer = nil;
    }
}

- (void)dealloc {
    [self.clockTimer invalidate];
    self.clockTimer = nil;
}

- (void)tickClock {
    if (!self.asize) return;
    NSString *ds = [self.ttime stringFromDate:[NSDate date]];
    self.clockLabel.text = ds ?: @"";
    float lvl = [UIDevice currentDevice].batteryLevel;
    if (lvl < 0) lvl = 1.0f;
    NSInteger pct = (NSInteger)llroundf(lvl * 100.0f);
    if (pct != self.lastBatteryPct) {
        self.lastBatteryPct = pct;
        self.batteryLabel.text = [NSString stringWithFormat:@"%ld%%", (long)pct];
    }
}

- (void)contactTapped {
    [self.haptic impactOccurred];
    NSURL *u = [NSURL URLWithString:@"https://t.me/DLX07"];
    if ([[UIApplication sharedApplication] canOpenURL:u]) {
        [[UIApplication sharedApplication] openURL:u options:@{} completionHandler:nil];
    }
}

- (void)selectEng {
    if ([self.currentLang isEqualToString:@"ENG"]) return;
    [self.haptic impactOccurred];
    [self updateLanguage:@"ENG"];
}

- (void)selectVie {
    if ([self.currentLang isEqualToString:@"VIE"]) return;
    [self.haptic impactOccurred];
    [self updateLanguage:@"VIE"];
}

- (void)updateLanguageDisplayOnly {
    BOOL isVie = [self.currentLang isEqualToString:@"VIE"];
    UIColor *darkText = [UIColor colorWithRed:0.04 green:0.10 blue:0.16 alpha:1.0];
    if (isVie) {
        self.btnVie.backgroundColor = DSLiquidAccent();
        [self.btnVie setTitleColor:darkText forState:UIControlStateNormal];
        self.btnEng.backgroundColor = UIColor.clearColor;
        [self.btnEng setTitleColor:[UIColor colorWithWhite:0.90 alpha:0.85] forState:UIControlStateNormal];
    } else {
        self.btnEng.backgroundColor = DSLiquidAccent();
        [self.btnEng setTitleColor:darkText forState:UIControlStateNormal];
        self.btnVie.backgroundColor = UIColor.clearColor;
        [self.btnVie setTitleColor:[UIColor colorWithWhite:0.90 alpha:0.85] forState:UIControlStateNormal];
    }
}

- (void)updateLanguage:(NSString *)lang {
    self.currentLang = lang;
    [NSUserDefaults.standardUserDefaults setObject:lang forKey:@"madness_lang"];
    [self updateLanguageDisplayOnly];

    BOOL isVie = [lang isEqualToString:@"VIE"];
    if (isVie) {
        if (self.headerEsp) self.headerEsp.text = @"BẢNG ESP NGƯỜI CHƠI";
        if (self.headerMaterial) self.headerMaterial.text = @"BẢNG HIỆN VẬT PHẨM";
        if (self.headerWeapons) self.headerWeapons.text = @"VŨ KHÍ & GIÁP";
        if (self.sloganLabel) self.sloganLabel.text = @"DARKSWORD KERNEL • CHÚC BẠN CHƠI VUI VẺ ;)";

        [self.btnEspEnable setTitle:@"BẬT ESP" forState:UIControlStateNormal];
        [self.btnLine setTitle:@"ĐƯỜNG KẺ" forState:UIControlStateNormal];
        [self.btnEnemyNum setTitle:@"SỐ LƯỢNG ĐỊCH" forState:UIControlStateNormal];
        [self.btnHealth setTitle:@"THANH MÁU" forState:UIControlStateNormal];
        [self.btnBone setTitle:@"KHUNG XƯƠNG" forState:UIControlStateNormal];
        [self.btnRadar setTitle:@"RADAR MINI" forState:UIControlStateNormal];
        [self.btnName setTitle:@"TÊN ĐỊCH" forState:UIControlStateNormal];
        [self.btnDist setTitle:@"KHOẢNG CÁCH" forState:UIControlStateNormal];
        [self.btn3D setTitle:@"HỘP 3D" forState:UIControlStateNormal];
        [self.btnArrow setTitle:@"MŨI TÊN 360" forState:UIControlStateNormal];
        [self.btnTeam setTitle:@"SỐ ĐỘI" forState:UIControlStateNormal];
        [self.btnFlag setTitle:@"QUỐC KỲ" forState:UIControlStateNormal];
        [self.btnResetAll setTitle:@"MẶC ĐỊNH" forState:UIControlStateNormal];

        if (self.sliderEspDist) self.sliderEspDist.name = @"KHOẢNG CÁCH";

        [self.btnMatEnable setTitle:@"BẬT VẬT PHẨM" forState:UIControlStateNormal];
        [self.btnVeh setTitle:@"XE CỘ" forState:UIControlStateNormal];
        [self.btnGrenade setTitle:@"CẢNH BÁO LỰU" forState:UIControlStateNormal];
        [self.btnLootBox setTitle:@"HÒM XÁC" forState:UIControlStateNormal];
        [self.btnFlareGun setTitle:@"THÍNH ĐỎ" forState:UIControlStateNormal];
        [self.btnAirdrop setTitle:@"HÒM THÍNH" forState:UIControlStateNormal];
        [self.btnAccessory setTitle:@"PHỤ KIỆN" forState:UIControlStateNormal];
        [self.btnDrug setTitle:@"HỒI MÁU" forState:UIControlStateNormal];

        [self.btnWeaponAR setTitle:@"SÚNG AR" forState:UIControlStateNormal];
        [self.btnWeaponSMG setTitle:@"SÚNG SMG" forState:UIControlStateNormal];
        [self.btnWeaponShotgun setTitle:@"SHOTGUN" forState:UIControlStateNormal];
        [self.btnWeaponSniper setTitle:@"SÚNG NGẮM" forState:UIControlStateNormal];

        [self.btnArmorLv1 setTitle:@"GIÁP 1" forState:UIControlStateNormal];
        [self.btnArmorLv2 setTitle:@"GIÁP 2" forState:UIControlStateNormal];
        [self.btnArmorLv3 setTitle:@"GIÁP 3" forState:UIControlStateNormal];
        [self.btnAmmo setTitle:@"ĐẠN DƯỢC" forState:UIControlStateNormal];

        if (self.sliderItemDist) self.sliderItemDist.name = @"KHOẢNG CÁCH";
    } else {
        if (self.headerEsp) self.headerEsp.text = @"ESP PANEL";
        if (self.headerMaterial) self.headerMaterial.text = @"MATERIAL PANEL";
        if (self.headerWeapons) self.headerWeapons.text = @"WEAPONS & ARMOR";
        if (self.sloganLabel) self.sloganLabel.text = @"DARKSWORD KERNEL • ENJOY THE GAME ;)";

        [self.btnEspEnable setTitle:@"ENABLE" forState:UIControlStateNormal];
        [self.btnLine setTitle:@"DRAW LINE" forState:UIControlStateNormal];
        [self.btnEnemyNum setTitle:@"ENEMY NUMBER" forState:UIControlStateNormal];
        [self.btnHealth setTitle:@"PLAYER HEALTH" forState:UIControlStateNormal];
        [self.btnBone setTitle:@"DRAW BONE" forState:UIControlStateNormal];
        [self.btnRadar setTitle:@"DRAW SRADAR" forState:UIControlStateNormal];
        [self.btnName setTitle:@"PLAYER NAME" forState:UIControlStateNormal];
        [self.btnDist setTitle:@"PLAYER DIS" forState:UIControlStateNormal];
        [self.btn3D setTitle:@"3D BOX" forState:UIControlStateNormal];
        [self.btnArrow setTitle:@"ARROW 360" forState:UIControlStateNormal];
        [self.btnTeam setTitle:@"PLAYER TEAM" forState:UIControlStateNormal];
        [self.btnFlag setTitle:@"PLAYER FLAG" forState:UIControlStateNormal];
        [self.btnResetAll setTitle:@"RESET ALL" forState:UIControlStateNormal];

        if (self.sliderEspDist) self.sliderEspDist.name = @"DISTANCE";

        [self.btnMatEnable setTitle:@"ENABLE" forState:UIControlStateNormal];
        [self.btnVeh setTitle:@"VEHICLE" forState:UIControlStateNormal];
        [self.btnGrenade setTitle:@"GRENADE WARN" forState:UIControlStateNormal];
        [self.btnLootBox setTitle:@"LOOT BOX" forState:UIControlStateNormal];
        [self.btnFlareGun setTitle:@"FLARE GUN" forState:UIControlStateNormal];
        [self.btnAirdrop setTitle:@"AIRDROP" forState:UIControlStateNormal];
        [self.btnAccessory setTitle:@"ACCESSORY" forState:UIControlStateNormal];
        [self.btnDrug setTitle:@"DRUG" forState:UIControlStateNormal];

        [self.btnWeaponAR setTitle:@"AR" forState:UIControlStateNormal];
        [self.btnWeaponSMG setTitle:@"SMG" forState:UIControlStateNormal];
        [self.btnWeaponShotgun setTitle:@"SHOTGUN" forState:UIControlStateNormal];
        [self.btnWeaponSniper setTitle:@"SNIPER" forState:UIControlStateNormal];

        [self.btnArmorLv1 setTitle:@"ARMOR LV1" forState:UIControlStateNormal];
        [self.btnArmorLv2 setTitle:@"ARMOR LV2" forState:UIControlStateNormal];
        [self.btnArmorLv3 setTitle:@"ARMOR LV3" forState:UIControlStateNormal];
        [self.btnAmmo setTitle:@"AMMO" forState:UIControlStateNormal];

        if (self.sliderItemDist) self.sliderItemDist.name = @"DISTANCE";
    }
}

#pragma mark - Reset to Defaults

- (void)resetToDefaults {
    [self.haptic impactOccurred];
    g_pubgEspBox = YES;
    g_pubgEspLine = YES;
    g_pubgEspSkeleton = YES;
    g_pubgEspName = YES;
    g_pubgEspDist = YES;
    g_pubgEspHealth = YES;
    g_pubgEspBot = YES;
    g_pubgEspEnemyNumber = YES;
    g_pubgEspRadar = YES;
    g_pubgEspTeam = YES;
    g_pubgEspFlag = YES;
    g_pubgEspArrow = YES;
    g_pubgEspGrenade = YES;
    g_dspubgMaxDistance = 400.0f;

    g_pubgEspWeapon = YES;
    g_pubgEspArmor = YES;
    g_pubgEspBag = YES;
    g_pubgEspScope = YES;
    g_pubgEspCrate = YES;
    g_pubgEspFlareGun = YES;
    g_pubgEspDrug = YES;
    g_pubgEspWeaponAR = YES;
    g_pubgEspWeaponSMG = YES;
    g_pubgEspWeaponShotgun = YES;
    g_pubgEspWeaponSniper = YES;
    g_pubgEspArmorLv1 = YES;
    g_pubgEspArmorLv2 = YES;
    g_pubgEspArmorLv3 = YES;
    g_pubgEspAmmo = YES;
    g_pubgItemMaxDistance = 150.0f;
    g_pubgEspVehicle = YES;
    g_pubgEspVehicleHp = YES;
    g_pubgEspVehicleFuel = YES;

    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults setBool:YES forKey:@"pubg_box"];
    [defaults setBool:YES forKey:@"pubg_line"];
    [defaults setBool:YES forKey:@"pubg_skeleton"];
    [defaults setBool:YES forKey:@"pubg_name"];
    [defaults setBool:YES forKey:@"pubg_dist"];
    [defaults setBool:YES forKey:@"pubg_health"];
    [defaults setBool:YES forKey:@"pubg_bot"];
    [defaults setBool:YES forKey:@"pubg_enemy_num"];
    [defaults setBool:YES forKey:@"pubg_radar"];
    [defaults setBool:YES forKey:@"pubg_team"];
    [defaults setBool:YES forKey:@"pubg_flag"];
    [defaults setBool:YES forKey:@"pubg_arrow"];
    [defaults setBool:YES forKey:@"pubg_grenade"];
    [defaults setFloat:400.0f forKey:@"pubg_zoom_dist"];
    [defaults setBool:YES forKey:@"pubg_weapon"];
    [defaults setBool:YES forKey:@"pubg_armor"];
    [defaults setBool:YES forKey:@"pubg_bag"];
    [defaults setBool:YES forKey:@"pubg_scope"];
    [defaults setBool:YES forKey:@"pubg_crate"];
    [defaults setBool:YES forKey:@"pubg_flaregun"];
    [defaults setBool:YES forKey:@"pubg_drug"];
    [defaults setBool:YES forKey:@"pubg_weapon_ar"];
    [defaults setBool:YES forKey:@"pubg_weapon_smg"];
    [defaults setBool:YES forKey:@"pubg_weapon_shotgun"];
    [defaults setBool:YES forKey:@"pubg_weapon_sniper"];
    [defaults setBool:YES forKey:@"pubg_armor_lv1"];
    [defaults setBool:YES forKey:@"pubg_armor_lv2"];
    [defaults setBool:YES forKey:@"pubg_armor_lv3"];
    [defaults setBool:YES forKey:@"pubg_ammo"];
    [defaults setFloat:150.0f forKey:@"pubg_item_dist"];
    [defaults setBool:YES forKey:@"pubg_vehicle"];
    [defaults setBool:YES forKey:@"pubg_vehicle_hp"];
    [defaults setBool:YES forKey:@"pubg_vehicle_fuel"];

    self.btnEspEnable.on = YES;
    self.btnLine.on = YES;
    self.btnEnemyNum.on = YES;
    self.btnHealth.on = YES;
    self.btnBone.on = YES;
    self.btnRadar.on = YES;
    self.btnName.on = YES;
    self.btnDist.on = YES;
    self.btn3D.on = YES;
    self.btnArrow.on = YES;
    self.btnTeam.on = YES;
    self.btnFlag.on = YES;
    self.dragMap.hidden = NO;
    [self.sliderEspDist setSliderValue:400.0f];

    self.btnMatEnable.on = YES;
    self.btnVeh.on = YES;
    self.btnGrenade.on = YES;
    self.btnLootBox.on = YES;
    self.btnFlareGun.on = YES;
    self.btnAirdrop.on = YES;
    self.btnAccessory.on = YES;
    self.btnDrug.on = YES;
    self.btnWeaponAR.on = YES;
    self.btnWeaponSMG.on = YES;
    self.btnWeaponShotgun.on = YES;
    self.btnWeaponSniper.on = YES;
    self.btnArmorLv1.on = YES;
    self.btnArmorLv2.on = YES;
    self.btnArmorLv3.on = YES;
    self.btnAmmo.on = YES;
    [self.sliderItemDist setSliderValue:150.0f];
}

#pragma mark - Open / Close (Liquid Glass spring animation)

- (void)controllview {
    [self.haptic impactOccurred];
    [self setExpanded:YES animated:YES];
}

- (void)controllview1 {
    [self.haptic impactOccurred];
    [self setExpanded:NO animated:YES];
}

- (void)setExpanded:(BOOL)expanded animated:(BOOL)animated {
    if (expanded) {
        self.asize = YES;
        self.isShowMenu = YES;
        g_hostedMenuExpanded = YES;

        CGFloat maxW = self.superview ? self.superview.bounds.size.width : [UIScreen mainScreen].bounds.size.width;
        CGFloat maxH = self.superview ? self.superview.bounds.size.height : [UIScreen mainScreen].bounds.size.height;
        if (maxW < maxH) { CGFloat tmp = maxW; maxW = maxH; maxH = tmp; }
        CGFloat targetW = MIN(kMadnessPanelW, maxW - 20.0f);
        CGFloat targetH = MIN(kMadnessPanelH, maxH - 20.0f);

        CGRect pf = self.panel.frame;
        if (pf.origin.x + targetW > maxW) pf.origin.x = MAX(10.0f, maxW - targetW - 10.0f);
        if (pf.origin.y + targetH > maxH) pf.origin.y = MAX(10.0f, maxH - targetH - 10.0f);

        self.glassBlurView.hidden = NO;
        self.glassTintView.hidden = NO;
        self.glassTopSpecular.hidden = NO;
        self.titleBox.hidden = NO;
        self.clockLabel.hidden = NO;
        self.batteryLabel.hidden = NO;
        self.sloganLabel.hidden = NO;
        self.sidebarView.hidden = NO;
        self.sidebarDivider.hidden = NO;
        self.scroll.hidden = NO;
        [self tickClock];

        self.panel.backgroundColor = UIColor.clearColor;
        self.panel.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.34].CGColor;
        self.panel.layer.borderWidth = 1.1;
        self.panel.layer.cornerRadius = 22.0;
        self.panel.layer.cornerCurve = kCACornerCurveContinuous;

        self.handle.frame = CGRectMake(8, 6, 26, 26);
        self.handle.layer.cornerRadius = 13.0;
        self.handleIcon.frame = self.handle.bounds;
        self.handleIcon.image = [UIImage systemImageNamed:@"xmark"
                                        withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:11.0
                                                                                                          weight:UIImageSymbolWeightBold]];

        self.titleBox.frame = CGRectMake(40, 6, targetW - 48, 26);
        const CGFloat maxRight = self.titleBox.bounds.size.width - 8.0f;
        const CGFloat chipGap = 6.0f;
        const CGFloat wEng = 28.0f, wVie = 26.0f, wContact = 56.0f;
        const CGFloat wHandle = 54.0f, wKernel = 112.0f;

        CGFloat cursor = 118.0f;

        BOOL showLang = (cursor + wEng + 3.0f + wVie <= maxRight);
        self.btnEng.hidden = !showLang;
        self.btnVie.hidden = !showLang;
        if (showLang) {
            self.btnEng.frame = CGRectMake(cursor, 4, wEng, 18);
            self.btnVie.frame = CGRectMake(cursor + wEng + 3.0f, 4, wVie, 18);
            cursor += wEng + 3.0f + wVie + chipGap;
        }

        BOOL showContact = showLang && (cursor + wContact <= maxRight);
        self.contactBtn.hidden = !showContact;
        if (showContact) {
            self.contactBtn.frame = CGRectMake(cursor, 4, wContact, 18);
            cursor += wContact + chipGap;
        }

        BOOL showHandle = showContact && (cursor + wHandle <= maxRight);
        self.handleMajed.hidden = !showHandle;
        if (showHandle) {
            self.handleMajed.frame = CGRectMake(cursor, 4, wHandle, 18);
            cursor += wHandle + chipGap;
        }

        BOOL showKernel = showHandle && (cursor + wKernel <= maxRight);
        self.handleChan.hidden = !showKernel;
        if (showKernel) {
            self.handleChan.frame = CGRectMake(maxRight - wKernel, 4, wKernel, 18);
            self.handleChan.textAlignment = NSTextAlignmentRight;
        }

        CGFloat sideW = [self currentSidebarWidth];
        CGFloat contentX = sideW + 14.0f;
        CGFloat contentW = targetW - contentX - 8.0f;
        CGFloat bodyH = targetH - kMadnessHeaderH - 8.0f;

        void (^applyOpen)(void) = ^{
            self.panel.frame = CGRectMake(pf.origin.x, pf.origin.y, targetW, targetH);
            self.glassTopSpecular.frame = CGRectMake(24, 0.5, targetW - 48, 1.0);
            self.sloganLabel.frame = CGRectMake(200, 35, MAX(100, targetW - 212), 14);
            self.sidebarView.frame = CGRectMake(8, kMadnessHeaderH, sideW, bodyH);
            self.sidebarDivider.frame = CGRectMake(sideW + 11.0f, kMadnessHeaderH + 6.0f, 0.8f, MAX(20, bodyH - 12.0f));
            self.sidebarToggleBtn.frame = CGRectMake(6, bodyH - 34.0f, sideW - 12.0f, 28.0f);
            self.scroll.frame = CGRectMake(contentX, kMadnessHeaderH, contentW, bodyH);
            [self layoutTabPagesForWidth:contentW];
        };

        if (animated) {
            [UIView animateWithDuration:0.30
                                  delay:0
                 usingSpringWithDamping:0.82
                  initialSpringVelocity:0.5
                                options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                             animations:applyOpen
                             completion:nil];
        } else {
            applyOpen();
        }

        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        self.glassAmbientGlow.frame = CGRectMake(0, 0, targetW, targetH);
        self.glassSheenLayer.frame = CGRectMake(0, 0, targetW, targetH);
        [CATransaction commit];

        [self applySidebarStateAnimated:NO];
        [self selectTabIndex:self.selectedTabIndex animated:NO];
    } else {
        self.asize = NO;
        self.isShowMenu = NO;
        g_hostedMenuExpanded = NO;

        CGRect pf = self.panel.frame;
        self.glassBlurView.hidden = YES;
        self.glassTintView.hidden = YES;
        self.glassTopSpecular.hidden = YES;
        self.scroll.hidden = YES;
        self.sidebarView.hidden = YES;
        self.sidebarDivider.hidden = YES;
        self.clockLabel.hidden = YES;
        self.batteryLabel.hidden = YES;
        self.sloganLabel.hidden = YES;

        self.titleBox.hidden = YES;
        self.btnEng.hidden = YES;
        self.btnVie.hidden = YES;
        self.contactBtn.hidden = YES;
        self.handleMajed.hidden = YES;
        self.handleChan.hidden = YES;

        self.panel.backgroundColor = UIColor.clearColor;
        self.panel.layer.borderWidth = 0.0;
        self.panel.layer.cornerRadius = 16.0;

        void (^applyClose)(void) = ^{
            self.panel.frame = CGRectMake(pf.origin.x, pf.origin.y, 32, 32);
            self.handle.frame = CGRectMake(2, 2, 28, 28);
            self.handle.layer.cornerRadius = 14.0;
            self.handleIcon.frame = self.handle.bounds;
        };

        if (animated) {
            [UIView animateWithDuration:0.22
                                  delay:0
                                options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionCurveEaseInOut | UIViewAnimationOptionAllowUserInteraction
                             animations:applyClose
                             completion:nil];
        } else {
            applyClose();
        }

        self.handleIcon.image = [UIImage systemImageNamed:@"chevron.right"
                                        withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:12.0
                                                                                                          weight:UIImageSymbolWeightBold]];
    }
}

- (void)titleBoxTapped:(UITapGestureRecognizer *)gr {
    (void)gr;
    if (!self.asize) {
        [self controllview];
    }
}

- (void)handleTapped:(UIButton *)sender {
    (void)sender;
    if (self.asize) [self controllview1]; else [self controllview];
}

- (void)handleLongPress:(UILongPressGestureRecognizer *)gr {
    if (gr.state != UIGestureRecognizerStateBegan) return;
    if (self.asize) [self controllview1]; else [self controllview];
}

#pragma mark - UIGestureRecognizerDelegate & Pan Dragging

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
    if (gestureRecognizer == self.panGesture) {
        if (!self.asize) return YES;
        if ([touch.view isDescendantOfView:self.handle]) return NO;
        if ([touch.view isDescendantOfView:self.contactBtn]) return NO;
        if ([touch.view isDescendantOfView:self.btnEng] || [touch.view isDescendantOfView:self.btnVie]) return NO;
        CGPoint loc = [touch locationInView:self.panel];
        return loc.y < kMadnessHeaderH;
    }
    return YES;
}

- (void)handlePanelPan:(UIPanGestureRecognizer *)pan {
    UIView *superView = self.panel.superview ?: self;
    CGPoint translation = [pan translationInView:superView];
    CGPoint c = self.panel.center;
    c.x += translation.x;
    c.y += translation.y;

    CGFloat halfW = self.panel.bounds.size.width * 0.5f;
    CGFloat halfH = self.panel.bounds.size.height * 0.5f;
    CGFloat maxW = superView.bounds.size.width;
    CGFloat maxH = superView.bounds.size.height;
    if (maxW > 100 && maxH > 100) {
        c.x = MIN(MAX(c.x, halfW), maxW - halfW);
        c.y = MIN(MAX(c.y, halfH), maxH - halfH);
    }
    self.panel.center = c;
    [pan setTranslation:CGPointZero inView:superView];

    if (pan.state == UIGestureRecognizerStateEnded || pan.state == UIGestureRecognizerStateCancelled) {
        [NSUserDefaults.standardUserDefaults setDouble:c.x forKey:@"madness_menu_x"];
        [NSUserDefaults.standardUserDefaults setDouble:c.y forKey:@"madness_menu_y"];
    }
}

- (void)handleRadarPan:(UIPanGestureRecognizer *)pan {
    UIView *superView = self.dragMap.superview ?: self;
    CGPoint translation = [pan translationInView:superView];
    CGPoint c = self.dragMap.center;
    c.x += translation.x;
    c.y += translation.y;

    CGFloat halfW = self.dragMap.bounds.size.width * 0.5f;
    CGFloat halfH = self.dragMap.bounds.size.height * 0.5f;
    CGFloat maxW = superView.bounds.size.width;
    CGFloat maxH = superView.bounds.size.height;
    if (maxW > 100 && maxH > 100) {
        c.x = MIN(MAX(c.x, halfW), maxW - halfW);
        c.y = MIN(MAX(c.y, halfH), maxH - halfH);
    }
    self.dragMap.center = c;
    [pan setTranslation:CGPointZero inView:superView];

    if (pan.state == UIGestureRecognizerStateEnded || pan.state == UIGestureRecognizerStateCancelled) {
        [NSUserDefaults.standardUserDefaults setDouble:c.x forKey:@"madness_radar_x"];
        [NSUserDefaults.standardUserDefaults setDouble:c.y forKey:@"madness_radar_y"];
    }
}

#pragma mark - Preview hooks

- (void)previewResetUIState { [self resetToDefaults]; }
- (void)previewOpen { [self setExpanded:YES animated:NO]; }
- (void)previewClose { [self setExpanded:NO animated:NO]; }
- (void)previewSelectTab:(NSUInteger)index { [self selectTabIndex:index animated:NO]; }
- (void)previewLongPressToggle { if (self.asize) [self controllview1]; else [self controllview]; }
- (void)previewNudgePanel:(CGPoint)delta {
    CGPoint c = self.panel.center;
    self.panel.center = CGPointMake(c.x + delta.x, c.y + delta.y);
}
- (UIView *)menuPanel { return self.panel; }
- (id)previewPageSwitch { return self.sidebarView; }
- (UIScrollView *)previewScroll { return self.scroll; }
- (void)previewSetScrollOffset:(CGPoint)o { self.scroll.contentOffset = o; }
- (void)previewToggleFirstButton {
    [self.btnEspEnable sendActionsForControlEvents:UIControlEventTouchUpInside];
}
- (void)previewNudgeSlider {
    [self.sliderEspDist setSliderValue:250];
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    if (hit == self) return nil;
    return hit;
}

+ (instancetype)attachToWindow:(UIWindow *)window {
    for (UIView *sub in window.subviews) {
        if ([sub isKindOfClass:[MadnessMenuView class]]) return (MadnessMenuView *)sub;
    }
    MadnessMenuView *v = [[MadnessMenuView alloc] initWithFrame:window.bounds];
    v.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [window addSubview:v];
    return v;
}
- (void)loadMenu {}

@end
