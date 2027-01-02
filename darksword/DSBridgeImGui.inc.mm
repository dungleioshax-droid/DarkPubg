// DSBridgeImGui.inc.mm — Metal + Dear ImGui renderer for PUBG ESP overlay and Menu.
// Included by DSBridgeESP.inc.mm.

#import <Metal/Metal.h>
#import <QuartzCore/CAMetalLayer.h>
#include <unistd.h>
#include <math.h>
#include <stdio.h>
#include <string.h>
#include "imgui.h"
#include "imgui_impl_metal.h"

#pragma mark - Shared Metal Device & Queue

static id<MTLDevice> ds_imgui_metal_device(void) {
    static id<MTLDevice> s_device = nil;
    static dispatch_once_t s_once;
    dispatch_once(&s_once, ^{
        s_device = MTLCreateSystemDefaultDevice();
    });
    return s_device;
}

static id<MTLCommandQueue> ds_imgui_metal_queue(void) {
    static id<MTLCommandQueue> s_queue = nil;
    static dispatch_once_t s_once;
    dispatch_once(&s_once, ^{
        id<MTLDevice> dev = ds_imgui_metal_device();
        if (dev) {
            s_queue = [dev newCommandQueue];
        }
    });
    return s_queue;
}

#pragma mark - Persistent PUBG Defaults Loader

static void ds_imgui_load_pubg_defaults_once(void) {
    static dispatch_once_t s_once;
    dispatch_once(&s_once, ^{
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        if ([defaults objectForKey:@"pubg_box"] != nil) g_pubgEspBox = [defaults boolForKey:@"pubg_box"];
        if ([defaults objectForKey:@"pubg_skeleton"] != nil) g_pubgEspSkeleton = [defaults boolForKey:@"pubg_skeleton"];
        if ([defaults objectForKey:@"pubg_line"] != nil) g_pubgEspLine = [defaults boolForKey:@"pubg_line"];
        if ([defaults objectForKey:@"pubg_health"] != nil) g_pubgEspHealth = [defaults boolForKey:@"pubg_health"];
        if ([defaults objectForKey:@"pubg_name"] != nil) g_pubgEspName = [defaults boolForKey:@"pubg_name"];
        if ([defaults objectForKey:@"pubg_dist"] != nil) g_pubgEspDist = [defaults boolForKey:@"pubg_dist"];
        g_pubgEspBot = YES;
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
        if ([defaults objectForKey:@"pubg_language"] != nil) g_pubgLanguage = (int)[defaults integerForKey:@"pubg_language"];
        if ([defaults objectForKey:@"pubg_thickness"] != nil) {
            g_pubgEspThickness = [defaults floatForKey:@"pubg_thickness"];
            if (g_pubgEspThickness < 0.8f) g_pubgEspThickness = 0.8f;
            if (g_pubgEspThickness > 3.5f) g_pubgEspThickness = 3.5f;
        }
    });
}

static void ds_imgui_reset_all_pubg_settings(void) {
    g_pubgEspBox = YES;
    g_pubgEspLine = YES;
    g_pubgEspSkeleton = YES;
    g_pubgEspName = YES;
    g_pubgEspDist = YES;
    g_pubgEspHealth = YES;
    g_pubgEspEnemyNumber = YES;
    g_pubgEspRadar = YES;
    g_pubgEspArrow = YES;
    g_pubgEspTeam = YES;
    g_pubgEspFlag = YES;
    g_pubgEspGrenade = YES;
    g_pubgEspVehicle = YES;
    g_pubgEspCrate = YES;
    g_pubgEspFlareGun = YES;
    g_pubgEspScope = YES;
    g_pubgEspDrug = YES;
    g_pubgEspWeaponAR = YES;
    g_pubgEspWeaponSMG = YES;
    g_pubgEspWeaponShotgun = YES;
    g_pubgEspWeaponSniper = YES;
    g_pubgEspArmorLv1 = YES;
    g_pubgEspArmorLv2 = YES;
    g_pubgEspArmorLv3 = YES;
    g_pubgEspAmmo = YES;
    g_dspubgMaxDistance = 400.0f;
    g_pubgItemMaxDistance = 150.0f;
    g_pubgEspThickness = 1.5f;

    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    [d setBool:YES forKey:@"pubg_box"];
    [d setBool:YES forKey:@"pubg_line"];
    [d setBool:YES forKey:@"pubg_skeleton"];
    [d setBool:YES forKey:@"pubg_name"];
    [d setBool:YES forKey:@"pubg_dist"];
    [d setBool:YES forKey:@"pubg_health"];
    [d setBool:YES forKey:@"pubg_enemy_num"];
    [d setBool:YES forKey:@"pubg_radar"];
    [d setBool:YES forKey:@"pubg_arrow"];
    [d setBool:YES forKey:@"pubg_team"];
    [d setBool:YES forKey:@"pubg_flag"];
    [d setBool:YES forKey:@"pubg_grenade"];
    [d setBool:YES forKey:@"pubg_vehicle"];
    [d setBool:YES forKey:@"pubg_crate"];
    [d setBool:YES forKey:@"pubg_flaregun"];
    [d setBool:YES forKey:@"pubg_scope"];
    [d setBool:YES forKey:@"pubg_drug"];
    [d setBool:YES forKey:@"pubg_weapon_ar"];
    [d setBool:YES forKey:@"pubg_weapon_smg"];
    [d setBool:YES forKey:@"pubg_weapon_shotgun"];
    [d setBool:YES forKey:@"pubg_weapon_sniper"];
    [d setBool:YES forKey:@"pubg_armor_lv1"];
    [d setBool:YES forKey:@"pubg_armor_lv2"];
    [d setBool:YES forKey:@"pubg_armor_lv3"];
    [d setBool:YES forKey:@"pubg_ammo"];
    [d setFloat:g_dspubgMaxDistance forKey:@"pubg_zoom_dist"];
    [d setFloat:g_pubgItemMaxDistance forKey:@"pubg_item_dist"];
    [d setFloat:g_pubgEspThickness forKey:@"pubg_thickness"];
}

#pragma mark - ImGui Style & Font Setup

static void ds_imgui_configure_context(ImGuiContext *ctx, float fontSize) {
    ImGui::SetCurrentContext(ctx);
    ImGuiIO &io = ImGui::GetIO();
    io.IniFilename = nullptr;
    io.LogFilename = nullptr;
    io.ConfigFlags |= ImGuiConfigFlags_IsTouchScreen;

    // Load a crisp iOS system TTF with Vietnamese glyphs if readable, else default font.
    static const char *const kFontPaths[] = {
        "/System/Library/Fonts/Core/SFUI.ttf",
        "/System/Library/Fonts/CoreUI/SFUI.ttf",
        "/System/Library/Fonts/CoreAddition/Arial.ttf",
        "/System/Library/Fonts/Core/Helvetica.ttc",
        "/System/Library/Fonts/Core/HelveticaNeue.ttc",
    };
    bool loadedFont = false;
    for (const char *path : kFontPaths) {
        if (access(path, R_OK) == 0) {
            ImFontConfig cfg;
            cfg.OversampleH = 2;
            cfg.OversampleV = 2;
            cfg.PixelSnapH = true;
            ImFont *f = io.Fonts->AddFontFromFileTTF(path, fontSize, &cfg, io.Fonts->GetGlyphRangesVietnamese());
            if (f) {
                loadedFont = true;
                break;
            }
        }
    }
    if (!loadedFont) {
        ImFontConfig cfg;
        cfg.SizePixels = fontSize;
        io.Fonts->AddFontDefault(&cfg);
    }

    ImGuiStyle &s = ImGui::GetStyle();
    ImGui::StyleColorsDark(&s);
    s.WindowRounding = 12.0f;
    s.ChildRounding = 8.0f;
    s.FrameRounding = 7.0f;
    s.GrabRounding = 7.0f;
    s.PopupRounding = 8.0f;
    s.ScrollbarRounding = 8.0f;
    s.TabRounding = 7.0f;
    s.WindowBorderSize = 1.0f;
    s.FrameBorderSize = 0.0f;
    s.WindowPadding = ImVec2(10.0f, 10.0f);
    s.FramePadding = ImVec2(8.0f, 6.0f);
    s.ItemSpacing = ImVec2(8.0f, 7.0f);
    s.TouchExtraPadding = ImVec2(4.0f, 4.0f);
    s.ScrollbarSize = 14.0f;
    s.GrabMinSize = 16.0f;

    ImVec4 *c = s.Colors;
    c[ImGuiCol_WindowBg]        = ImVec4(0.06f, 0.08f, 0.12f, 0.90f);
    c[ImGuiCol_ChildBg]         = ImVec4(0.08f, 0.10f, 0.15f, 0.65f);
    c[ImGuiCol_Border]          = ImVec4(0.32f, 0.64f, 1.00f, 0.35f);
    c[ImGuiCol_TitleBg]         = ImVec4(0.07f, 0.10f, 0.16f, 0.96f);
    c[ImGuiCol_TitleBgActive]   = ImVec4(0.09f, 0.14f, 0.22f, 0.98f);
    c[ImGuiCol_FrameBg]         = ImVec4(0.14f, 0.18f, 0.26f, 0.85f);
    c[ImGuiCol_FrameBgHovered]  = ImVec4(0.20f, 0.28f, 0.40f, 0.95f);
    c[ImGuiCol_FrameBgActive]   = ImVec4(0.24f, 0.48f, 0.88f, 0.95f);
    c[ImGuiCol_CheckMark]       = ImVec4(0.20f, 0.85f, 1.00f, 1.00f);
    c[ImGuiCol_SliderGrab]      = ImVec4(0.22f, 0.72f, 1.00f, 1.00f);
    c[ImGuiCol_SliderGrabActive]= ImVec4(0.38f, 0.84f, 1.00f, 1.00f);
    c[ImGuiCol_Button]          = ImVec4(0.14f, 0.20f, 0.30f, 0.92f);
    c[ImGuiCol_ButtonHovered]   = ImVec4(0.20f, 0.34f, 0.54f, 0.96f);
    c[ImGuiCol_ButtonActive]    = ImVec4(0.16f, 0.54f, 0.94f, 1.00f);
    c[ImGuiCol_Tab]             = ImVec4(0.10f, 0.14f, 0.21f, 0.90f);
    c[ImGuiCol_TabHovered]      = ImVec4(0.20f, 0.44f, 0.78f, 0.95f);
    c[ImGuiCol_TabSelected]     = ImVec4(0.16f, 0.52f, 0.92f, 1.00f);
    c[ImGuiCol_Header]          = ImVec4(0.16f, 0.44f, 0.78f, 0.75f);
    c[ImGuiCol_HeaderHovered]   = ImVec4(0.22f, 0.54f, 0.92f, 0.88f);
    c[ImGuiCol_HeaderActive]    = ImVec4(0.24f, 0.60f, 1.00f, 1.00f);
    c[ImGuiCol_Text]            = ImVec4(0.95f, 0.97f, 1.00f, 1.00f);
}

#pragma mark - Metal Canvas View & ImGui Context Wrapper

@interface DSMetalCanvasView : UIView
@property (nonatomic, readonly) CAMetalLayer *metalLayer;
@end

@implementation DSMetalCanvasView
+ (Class)layerClass {
    return [CAMetalLayer class];
}
- (CAMetalLayer *)metalLayer {
    return (CAMetalLayer *)self.layer;
}
- (void)configureMetalLayer {
    self.opaque = NO;
    self.backgroundColor = UIColor.clearColor;
    CAMetalLayer *ml = self.metalLayer;
    ml.device = ds_imgui_metal_device();
    ml.pixelFormat = MTLPixelFormatBGRA8Unorm;
    ml.framebufferOnly = YES;
    ml.opaque = NO;
    ml.contentsScale = UIScreen.mainScreen.scale;
    ml.presentsWithTransaction = NO;
}
@end

struct DSImGuiMetalState {
    ImGuiContext *ctx = nullptr;
    double lastTime = 0.0;
    bool initialized = false;
    bool clearedTransparent = false;

    bool ensureInit(float fontSize) {
        if (initialized && ctx) return true;
        id<MTLDevice> dev = ds_imgui_metal_device();
        if (!dev) return false;
        ctx = ImGui::CreateContext();
        if (!ctx) return false;
        ds_imgui_configure_context(ctx, fontSize);
        ImGui::SetCurrentContext(ctx);
        if (!ImGui_ImplMetal_Init(dev)) {
            ImGui::DestroyContext(ctx);
            ctx = nullptr;
            return false;
        }
        lastTime = CACurrentMediaTime();
        initialized = true;
        clearedTransparent = false;
        return true;
    }

    void shutdown() {
        if (initialized && ctx) {
            ImGui::SetCurrentContext(ctx);
            ImGui_ImplMetal_Shutdown();
            ImGui::DestroyContext(ctx);
        }
        ctx = nullptr;
        initialized = false;
        clearedTransparent = false;
    }

    void clearTransparent(CAMetalLayer *metalLayer) {
        if (!metalLayer || clearedTransparent) return;
        id<MTLCommandQueue> queue = ds_imgui_metal_queue();
        if (!queue) return;
        CGSize bsz = metalLayer.bounds.size;
        CGFloat scale = metalLayer.contentsScale > 0 ? metalLayer.contentsScale : UIScreen.mainScreen.scale;
        if (bsz.width < 1.0 || bsz.height < 1.0) return;
        CGSize dsz = CGSizeMake(round(bsz.width * scale), round(bsz.height * scale));
        if (!CGSizeEqualToSize(metalLayer.drawableSize, dsz)) {
            metalLayer.drawableSize = dsz;
        }
        @autoreleasepool {
            id<CAMetalDrawable> drawable = [metalLayer nextDrawable];
            if (!drawable) return;
            MTLRenderPassDescriptor *rpd = [MTLRenderPassDescriptor renderPassDescriptor];
            rpd.colorAttachments[0].texture = drawable.texture;
            rpd.colorAttachments[0].loadAction = MTLLoadActionClear;
            rpd.colorAttachments[0].clearColor = MTLClearColorMake(0.0, 0.0, 0.0, 0.0);
            rpd.colorAttachments[0].storeAction = MTLStoreActionStore;
            id<MTLCommandBuffer> cb = [queue commandBuffer];
            id<MTLRenderCommandEncoder> enc = [cb renderCommandEncoderWithDescriptor:rpd];
            [enc endEncoding];
            [cb presentDrawable:drawable];
            [cb commit];
            clearedTransparent = true;
        }
    }
};

#pragma mark - ImGui Draw Helpers for PUBG ESP

static inline ImU32 ds_imgui_col_rgba(uint32_t rgba) {
    uint8_t r = (uint8_t)((rgba >> 24) & 0xFF);
    uint8_t g = (uint8_t)((rgba >> 16) & 0xFF);
    uint8_t b = (uint8_t)((rgba >> 8) & 0xFF);
    uint8_t a = (uint8_t)(rgba & 0xFF);
    if (a == 0) a = 255;
    return IM_COL32(r, g, b, a);
}

static inline void ds_imgui_text_outlined(ImDrawList *dl, ImFont *font, float fontSize,
                                          ImVec2 pos, ImU32 col, const char *text) {
    if (!text || !text[0]) return;
    const ImU32 shadow = IM_COL32(0, 0, 0, 220);
    dl->AddText(font, fontSize, ImVec2(pos.x + 1.0f, pos.y + 1.0f), shadow, text);
    dl->AddText(font, fontSize, pos, col, text);
}

static inline void ds_imgui_text_centered(ImDrawList *dl, ImFont *font, float fontSize,
                                          float cx, float topY, ImU32 col, const char *text) {
    if (!text || !text[0]) return;
    ImVec2 sz = font->CalcTextSizeA(fontSize, FLT_MAX, 0.0f, text);
    ds_imgui_text_outlined(dl, font, fontSize, ImVec2(cx - sz.x * 0.5f, topY), col, text);
}

static void ds_imgui_draw_radar_arrow(ImDrawList *dl, ImFont *font,
                                      float cx, float cy, float dirX, float dirY,
                                      float distanceMeters) {
    float angle = atan2f(dirY, dirX);
    float cosA = cosf(angle);
    float sinA = sinf(angle);
    float R = 95.0f;
    float arrowLen = 11.0f;
    float halfBase = 6.5f;

    float baseCX = cx + R * cosA;
    float baseCY = cy + R * sinA;
    ImVec2 tip(cx + (R + arrowLen) * cosA, cy + (R + arrowLen) * sinA);
    float normX = -sinA;
    float normY = cosA;
    ImVec2 p1(baseCX + normX * halfBase, baseCY + normY * halfBase);
    ImVec2 p2(baseCX - normX * halfBase, baseCY - normY * halfBase);

    const ImU32 red = IM_COL32(255, 46, 46, 242);
    dl->AddTriangleFilled(tip, p1, p2, IM_COL32(255, 46, 46, 150));
    dl->AddTriangle(tip, p1, p2, red, 1.3f);

    char buf[24];
    snprintf(buf, sizeof(buf), "%.0fm", distanceMeters);
    float textDist = R + arrowLen + 9.0f;
    ds_imgui_text_centered(dl, font, 10.0f, cx + textDist * cosA, cy + textDist * sinA - 5.0f, red, buf);
}

static void ds_imgui_draw_minimap_radar(ImDrawList *dl, float width, float height,
                                        const DSPUBGProjectedPlayer *players, int count) {
    (void)height;
    const float radius = 58.0f;
    const float cx = 18.0f + radius;
    const float cy = 48.0f + radius;

    dl->AddCircleFilled(ImVec2(cx, cy), radius, IM_COL32(10, 14, 22, 165), 40);
    dl->AddCircle(ImVec2(cx, cy), radius, IM_COL32(70, 170, 255, 190), 40, 1.4f);
    dl->AddCircle(ImVec2(cx, cy), radius * 0.5f, IM_COL32(255, 255, 255, 45), 32, 1.0f);
    dl->AddLine(ImVec2(cx - radius, cy), ImVec2(cx + radius, cy), IM_COL32(255, 255, 255, 40), 1.0f);
    dl->AddLine(ImVec2(cx, cy - radius), ImVec2(cx, cy + radius), IM_COL32(255, 255, 255, 40), 1.0f);
    dl->AddCircleFilled(ImVec2(cx, cy), 3.0f, IM_COL32(80, 220, 255, 255), 12);

    const float maxRadarMeters = 180.0f;
    const float scale = (radius - 5.0f) / maxRadarMeters;
    for (int i = 0; i < count; i++) {
        const DSPUBGProjectedPlayer &p = players[i];
        float rx = (p.camRelX * 0.01f) * scale;
        float ry = -(p.camRelZ * 0.01f) * scale;
        float d = hypotf(rx, ry);
        if (d > radius - 4.0f) {
            rx = rx / d * (radius - 4.0f);
            ry = ry / d * (radius - 4.0f);
        }
        ImU32 dotCol = p.isKnocked ? IM_COL32(255, 60, 60, 255)
                     : (p.isAI ? IM_COL32(255, 215, 64, 255) : IM_COL32(0, 255, 110, 255));
        dl->AddCircleFilled(ImVec2(cx + rx, cy + ry), 3.0f, dotCol, 10);
    }
    (void)width;
}

static void ds_imgui_draw_pubg_esp(ImDrawList *dl, float width, float height,
                                   const DSPUBGProjectedPlayer *players, int count,
                                   int totalEnemies, int totalBots,
                                   const DSPUBGProjectedItem *items, int itemCount,
                                   const DSPUBGProjectedGrenade *grenades, int grenadeCount) {
    ImFont *font = ImGui::GetFont();
    const float cx = width * 0.5f;
    const float cy = height * 0.5f;
    const float snapOriginX = cx;
    const float snapOriginY = 26.0f;
    const float thick = g_pubgEspThickness;

    const ImU32 colAlive    = IM_COL32(0, 255, 90, 245);
    const ImU32 colKnocked  = IM_COL32(255, 45, 45, 245);
    const ImU32 colSkelOk   = IM_COL32(255, 255, 255, 245);
    const ImU32 colSkelDown = IM_COL32(255, 45, 45, 245);
    const ImU32 colHpBg     = IM_COL32(25, 25, 25, 210);
    const ImU32 colHpAlive  = IM_COL32(255, 255, 255, 245);
    const ImU32 colHpDown   = IM_COL32(255, 50, 50, 245);
    const ImU32 colBadgeBg  = IM_COL32(12, 16, 24, 205);
    const ImU32 colWhite    = IM_COL32(255, 255, 255, 255);

    // 1. Players
    const int drawCount = (count > 48) ? 48 : count;
    for (int i = 0; i < drawCount; i++) {
        const DSPUBGProjectedPlayer &p = players[i];
        const bool outsideBounds = (p.screenX < -150.0f || p.screenX > width + 150.0f ||
                                    p.screenY < -150.0f || p.screenY > height + 150.0f);
        const bool isOffScreen = (!p.isVisible || outsideBounds || p.boxWidth <= 0.0f || p.boxHeight <= 0.0f);

        if (isOffScreen) {
            if (g_pubgEspArrow && p.camRelZ <= 0.0f) {
                float dirX = p.camRelX;
                float dirY = -p.camRelZ;
                float h = hypotf(dirX, dirY);
                if (h < 0.001f) { dirX = 0.0f; dirY = 1.0f; }
                else { dirX /= h; dirY /= h; }
                ds_imgui_draw_radar_arrow(dl, font, cx, cy, dirX, dirY, p.distanceMeters);
            }
            continue;
        }

        const float centerX = p.screenX + p.boxWidth * 0.5f;
        const float topY = p.screenY;
        const ImU32 boxCol = p.isKnocked ? colKnocked : colAlive;

        // 3D or 2D Box
        if (g_pubgEspBox) {
            if (p.has3DBox) {
                ImVec2 c[8];
                for (int k = 0; k < 8; k++) c[k] = ImVec2((float)p.boxCorners[k].x, (float)p.boxCorners[k].y);
                for (int k = 0; k < 4; k++) {
                    dl->AddLine(c[k], c[(k + 1) & 3], boxCol, thick);
                    dl->AddLine(c[k + 4], c[((k + 1) & 3) + 4], boxCol, thick);
                    dl->AddLine(c[k], c[k + 4], boxCol, thick);
                }
            } else {
                dl->AddRect(ImVec2(p.screenX, p.screenY),
                            ImVec2(p.screenX + p.boxWidth, p.screenY + p.boxHeight),
                            boxCol, 0.0f, 0, thick);
            }
        }

        // Skeleton + Head Ring
        if (g_pubgEspSkeleton && p.hasSkeleton) {
            static const int bonePairs[][2] = {
                {1, 2},
                {1, 3}, {3, 4}, {4, 5},
                {1, 6}, {6, 7}, {7, 8},
                {2, 9}, {9, 10}, {10, 11},
                {2, 12}, {12, 13}, {13, 14}
            };
            const int boneCount = (int)(sizeof(bonePairs) / sizeof(bonePairs[0]));
            const float maxAllowed = fmaxf(fmaxf(p.boxHeight, p.boxWidth) * 0.95f, 28.0f);
            auto validJoint = [](const DSPUBGJoint &j) -> bool {
                return j.valid && isfinite(j.x) && isfinite(j.y) &&
                       fabsf(j.x) < 10000.0f && fabsf(j.y) < 10000.0f;
            };
            const ImU32 sCol = p.isKnocked ? colSkelDown : colSkelOk;
            for (int b = 0; b < boneCount; b++) {
                int u = bonePairs[b][0];
                int v = bonePairs[b][1];
                if (validJoint(p.skeleton[u]) && validJoint(p.skeleton[v])) {
                    float segDist = hypotf(p.skeleton[u].x - p.skeleton[v].x,
                                           p.skeleton[u].y - p.skeleton[v].y);
                    if (segDist <= maxAllowed) {
                        dl->AddLine(ImVec2(p.skeleton[u].x, p.skeleton[u].y),
                                    ImVec2(p.skeleton[v].x, p.skeleton[v].y), sCol, thick);
                    }
                }
            }
            if (validJoint(p.skeleton[0]) || validJoint(p.skeleton[15])) {
                float hcx = validJoint(p.skeleton[0]) ? p.skeleton[0].x : p.skeleton[15].x;
                float hcy = validJoint(p.skeleton[0]) ? p.skeleton[0].y : p.skeleton[15].y;
                float r = p.boxHeight / 18.0f;
                if (validJoint(p.skeleton[15]) && validJoint(p.skeleton[0])) {
                    float d = hypotf(p.skeleton[15].x - p.skeleton[0].x,
                                     p.skeleton[15].y - p.skeleton[0].y) * 1.1f;
                    if (d >= 0.6f && d <= 30.0f) r = d;
                }
                if (r < 2.0f) r = 2.0f;
                if (r > 24.0f) r = 24.0f;

                if (validJoint(p.skeleton[1])) {
                    float nx = p.skeleton[1].x, ny = p.skeleton[1].y;
                    float dx = hcx - nx, dy = hcy - ny;
                    float neckDist = hypotf(dx, dy);
                    if (neckDist <= maxAllowed && neckDist > r + 0.25f) {
                        float rimX = hcx - (dx / neckDist) * r;
                        float rimY = hcy - (dy / neckDist) * r;
                        dl->AddLine(ImVec2(nx, ny), ImVec2(rimX, rimY), sCol, thick);
                    }
                }
                dl->AddCircle(ImVec2(hcx, hcy), r, sCol, 16, thick);
            }
        }

        // Player Info Anchor
        float anchorY = topY;
        if (p.hasSkeleton && p.skeleton[0].valid && p.skeleton[0].y > 0.0f) {
            anchorY = fminf(topY, p.skeleton[0].y - 6.0f);
        }
        if (p.has3DBox) {
            float min3DY = (float)p.boxCorners[4].y;
            for (int c = 5; c < 8; c++) {
                if ((float)p.boxCorners[c].y < min3DY) min3DY = (float)p.boxCorners[c].y;
            }
            anchorY = fminf(anchorY, min3DY - 2.0f);
        }

        // Name / BOT / Nation badge
        bool haveNick = (p.name[0] != '\0' && strncmp(p.name, "Unknown", 7) != 0);
        bool isBot = p.isAI || (haveNick && (strstr(p.name, "ModelTarget") != nullptr ||
                                             strstr(p.name, "Target") != nullptr ||
                                             strstr(p.name, "AI") != nullptr ||
                                             strstr(p.name, "Bot") != nullptr ||
                                             strstr(p.name, "bot") != nullptr));
        char nameBuf[96] = {0};
        const char *baseName = isBot ? "BOT" : (haveNick ? p.name : (g_pubgLanguage == 1 ? "ENEMY" : "DICH"));
        if (!isBot && g_pubgEspFlag && p.nation[0] != '\0') {
            snprintf(nameBuf, sizeof(nameBuf), "%s[%s] %s", p.isKnocked ? "[!] " : "", p.nation, baseName);
        } else {
            snprintf(nameBuf, sizeof(nameBuf), "%s%s", p.isKnocked ? "[!] " : "", baseName);
        }

        const float badgeH = 14.0f;
        const float badgeY = anchorY - badgeH - 3.0f;
        ImVec2 nameSz = font->CalcTextSizeA(10.0f, FLT_MAX, 0.0f, nameBuf);
        const float headerW = fmaxf(74.0f, nameSz.x + 10.0f);
        const float headerX = centerX - headerW * 0.5f;

        if (g_pubgEspName) {
            dl->AddRectFilled(ImVec2(headerX, badgeY), ImVec2(headerX + headerW, badgeY + badgeH), colBadgeBg, 3.0f);
            dl->AddRect(ImVec2(headerX, badgeY), ImVec2(headerX + headerW, badgeY + badgeH),
                        p.isKnocked ? IM_COL32(255, 60, 60, 180) : IM_COL32(255, 255, 255, 55), 3.0f, 0, 0.8f);
            ds_imgui_text_centered(dl, font, 10.0f, centerX, badgeY + 1.5f, colWhite, nameBuf);
        }

        // 3-Segment Health Bar
        bool showHp = (g_pubgEspHealth && p.healthMax > 0.0f && p.health >= 0.0f);
        const float barH = 4.0f;
        const float barY = (g_pubgEspName ? badgeY : anchorY) - barH - 2.0f;
        if (showHp) {
            float hpRatio = p.health / fmaxf(p.healthMax, 1.0f);
            if (hpRatio < 0.0f) hpRatio = 0.0f;
            if (hpRatio > 1.0f) hpRatio = 1.0f;
            float segW = headerW / 3.0f;
            dl->AddRectFilled(ImVec2(headerX, barY), ImVec2(headerX + headerW, barY + barH), colHpBg, 2.0f);
            if (hpRatio > 0.01f) {
                float fillW = fmaxf(barH, headerW * hpRatio);
                dl->AddRectFilled(ImVec2(headerX, barY), ImVec2(headerX + fillW, barY + barH),
                                  p.isKnocked ? colHpDown : colHpAlive, 2.0f);
            }
            dl->AddLine(ImVec2(headerX + segW, barY), ImVec2(headerX + segW, barY + barH), IM_COL32(0, 0, 0, 220), 1.0f);
            dl->AddLine(ImVec2(headerX + segW * 2.0f, barY), ImVec2(headerX + segW * 2.0f, barY + barH), IM_COL32(0, 0, 0, 220), 1.0f);
        }

        // Distance & Team ID
        const float distY = (showHp ? barY : (g_pubgEspName ? badgeY : anchorY)) - 12.0f;
        if (g_pubgEspDist || g_pubgEspTeam) {
            int tId = (p.teamId > 0 && p.teamId <= 99) ? p.teamId : (int)(p.playerKey % 89 + 10);
            char dtBuf[48] = {0};
            if (g_pubgEspDist && g_pubgEspTeam) {
                snprintf(dtBuf, sizeof(dtBuf), "[%.0fM]  [%d]", p.distanceMeters, tId);
            } else if (g_pubgEspDist) {
                snprintf(dtBuf, sizeof(dtBuf), "[%.0fM]", p.distanceMeters);
            } else {
                snprintf(dtBuf, sizeof(dtBuf), "[%d]", tId);
            }
            ds_imgui_text_centered(dl, font, 10.0f, centerX, distY, colWhite, dtBuf);
        }

        // Snapline
        if (g_pubgEspLine) {
            dl->AddLine(ImVec2(snapOriginX, snapOriginY), ImVec2(centerX, distY - 2.0f), boxCol, thick);
        }
    }

    // 2. Mini-Radar
    if (g_pubgEspRadar && count > 0) {
        ds_imgui_draw_minimap_radar(dl, width, height, players, count);
    }

    // 3. Top Enemy / Bot Count
    if (g_pubgEspEnemyNumber && ds_pubg_has_render_source() && (totalEnemies + totalBots > 0)) {
        char topBuf[64];
        snprintf(topBuf, sizeof(topBuf), "PLAYER AROUND [%d]   BOT AROUND [%d]", totalEnemies, totalBots);
        ImVec2 tsz = font->CalcTextSizeA(12.0f, FLT_MAX, 0.0f, topBuf);
        float px = cx - tsz.x * 0.5f - 10.0f;
        float py = 20.0f;
        dl->AddRectFilled(ImVec2(px, py), ImVec2(px + tsz.x + 20.0f, py + tsz.y + 6.0f),
                          IM_COL32(12, 15, 24, 210), 6.0f);
        dl->AddRect(ImVec2(px, py), ImVec2(px + tsz.x + 20.0f, py + tsz.y + 6.0f),
                    IM_COL32(255, 59, 48, 180), 6.0f, 0, 1.0f);
        ds_imgui_text_centered(dl, font, 12.0f, cx, py + 3.0f, IM_COL32(255, 69, 58, 255), topBuf);
    }

    // 4. Loot & Vehicles
    for (int i = 0; i < itemCount; i++) {
        const DSPUBGProjectedItem &it = items[i];
        if (!it.isVisible || !ds_pubg_is_item_type_enabled(it.category, it.name)) continue;
        float maxDist = (it.category == DSPUBGItemCategoryVehicle)
            ? fminf(fmaxf(g_pubgItemMaxDistance * 1.6f, 200.0f), 280.0f)
            : ((it.category == DSPUBGItemCategoryCrate) ? (g_pubgItemMaxDistance * 2.0f) : g_pubgItemMaxDistance);
        if (it.distanceMeters > maxDist) continue;

        char itemBuf[80];
        const char *nm = it.name[0] ? it.name : "Item";
        snprintf(itemBuf, sizeof(itemBuf), "[%s %.0fM]", nm, it.distanceMeters);

        ImU32 itemCol;
        if (it.category == DSPUBGItemCategoryVehicle) {
            itemCol = IM_COL32(255, 255, 255, 255);
        } else if (it.category == DSPUBGItemCategoryWeapon) {
            itemCol = IM_COL32(255, 64, 64, 255);
        } else if (it.category == DSPUBGItemCategoryArmor || it.category == DSPUBGItemCategoryBag) {
            itemCol = IM_COL32(0, 255, 102, 255);
        } else if (it.category == DSPUBGItemCategoryScope) {
            itemCol = IM_COL32(255, 255, 0, 255);
        } else if (it.category == DSPUBGItemCategoryCrate) {
            itemCol = IM_COL32(255, 140, 0, 255);
        } else {
            itemCol = ds_imgui_col_rgba(it.colorRGBA);
        }
        float fSize = (it.category == DSPUBGItemCategoryVehicle || it.isPriority) ? 10.5f : 9.5f;
        ds_imgui_text_centered(dl, font, fSize, it.screenX, it.screenY - fSize * 0.5f, itemCol, itemBuf);
    }

    // 5. Grenades
    if (g_pubgEspGrenade && grenadeCount > 0) {
        for (int i = 0; i < grenadeCount; i++) {
            const DSPUBGProjectedGrenade &g = grenades[i];
            if (g.trajCount >= 2) {
                for (int t = 0; t + 1 < g.trajCount; t++) {
                    dl->AddLine(ImVec2((float)g.trajPoints[t].x, (float)g.trajPoints[t].y),
                                ImVec2((float)g.trajPoints[t + 1].x, (float)g.trajPoints[t + 1].y),
                                IM_COL32(255, 255, 255, 190), 2.0f);
                }
            }
            for (int k = 0; k < g.circlePointCount; k++) {
                int next = (k + 1) % g.circlePointCount;
                if (g.circlePointsValid[k] && g.circlePointsValid[next]) {
                    dl->AddLine(ImVec2((float)g.circlePoints[k].x, (float)g.circlePoints[k].y),
                                ImVec2((float)g.circlePoints[next].x, (float)g.circlePoints[next].y),
                                IM_COL32(240, 255, 60, 230), 1.8f);
                }
            }
            if (g.hasDropLine && g.isVisible) {
                dl->AddLine(ImVec2(g.screenX, g.screenY + 10.0f),
                            ImVec2((float)g.groundPoint.x, (float)g.groundPoint.y),
                            IM_COL32(255, 215, 0, 220), 1.6f);
            }
            if (g.isVisible) {
                ImU32 gCol = IM_COL32(255, 60, 60, 255);
                const char *tag = "FRAG";
                if (g.type == DSPUBGGrenadeTypeSmoke) { gCol = IM_COL32(190, 200, 210, 255); tag = "SMOKE"; }
                else if (g.type == DSPUBGGrenadeTypeBurn) { gCol = IM_COL32(255, 130, 30, 255); tag = "BURN"; }
                else if (g.type == DSPUBGGrenadeTypeStun) { gCol = IM_COL32(255, 240, 120, 255); tag = "STUN"; }

                dl->AddCircleFilled(ImVec2(g.screenX, g.screenY), 7.0f, gCol, 16);
                dl->AddCircle(ImVec2(g.screenX, g.screenY), 7.0f, IM_COL32(255, 255, 255, 230), 16, 1.2f);
                char gBuf[40];
                snprintf(gBuf, sizeof(gBuf), "%s %.0fM", tag, g.distanceMeters);
                ds_imgui_text_centered(dl, font, 10.0f, g.screenX, g.screenY - 20.0f, gCol, gBuf);
            }
        }
    }
}

#pragma mark - Dear ImGui Interactive Menu View (Metal + Touch Bridge)

@interface DSImGuiMenuView : DSMetalCanvasView
@property (nonatomic, assign) BOOL expanded;
- (void)syncFrameToSuperview;
- (void)renderMenuFrame;
- (void)shutdownImGui;
@end

static bool ds_imgui_toggle_pref(const char *label, BOOL *flag, NSString *key) {
    bool v = (*flag != NO);
    if (ImGui::Checkbox(label, &v)) {
        *flag = v ? YES : NO;
        [NSUserDefaults.standardUserDefaults setBool:*flag forKey:key];
        return true;
    }
    return false;
}

@implementation DSImGuiMenuView {
    DSImGuiMetalState _imgui;
    CGPoint _pillOrigin;
    BOOL _pillOriginSet;
    CGPoint _panelOrigin;
    BOOL _panelOriginSet;
    CGPoint _touchPos;
    CGPoint _touchStartInSuper;
    CGPoint _originAtDragStart;
    BOOL _touchActive;
    BOOL _draggingView;
    BOOL _dragTitleBar;
    BOOL _pendingDown;
    BOOL _pendingUp;
    BOOL _needsRedraw;
    int _idleFramesRemaining;
}

static const CGFloat kDSPillW = 118.0;
static const CGFloat kDSPillH = 36.0;

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:CGRectMake(14.0, 52.0, kDSPillW, kDSPillH)];
    if (self) {
        [self configureMetalLayer];
        self.userInteractionEnabled = YES;
        self.multipleTouchEnabled = NO;
        _pillOrigin = CGPointMake(14.0, 52.0);
        _pillOriginSet = YES;
        _needsRedraw = YES;
        _idleFramesRemaining = 4;
        ds_imgui_load_pubg_defaults_once();
    }
    return self;
}

- (void)syncFrameToSuperview {
    CGRect sb = self.superview ? self.superview.bounds : UIScreen.mainScreen.bounds;
    if (CGRectGetWidth(sb) < 1.0 || CGRectGetHeight(sb) < 1.0) return;

    CGRect target;
    if (_expanded) {
        CGFloat w = MIN(360.0, CGRectGetWidth(sb) - 24.0);
        CGFloat h = MIN(330.0, CGRectGetHeight(sb) - 36.0);
        if (!_panelOriginSet) {
            _panelOrigin = CGPointMake((CGRectGetWidth(sb) - w) * 0.5,
                                       (CGRectGetHeight(sb) - h) * 0.5);
            _panelOriginSet = YES;
        }
        _panelOrigin.x = MAX(8.0, MIN(_panelOrigin.x, CGRectGetWidth(sb) - w - 8.0));
        _panelOrigin.y = MAX(8.0, MIN(_panelOrigin.y, CGRectGetHeight(sb) - h - 8.0));
        target = CGRectMake(round(_panelOrigin.x), round(_panelOrigin.y), round(w), round(h));
    } else {
        if (!_pillOriginSet) {
            _pillOrigin = CGPointMake(14.0, 52.0);
            _pillOriginSet = YES;
        }
        _pillOrigin.x = MAX(6.0, MIN(_pillOrigin.x, CGRectGetWidth(sb) - kDSPillW - 6.0));
        _pillOrigin.y = MAX(6.0, MIN(_pillOrigin.y, CGRectGetHeight(sb) - kDSPillH - 6.0));
        target = CGRectMake(round(_pillOrigin.x), round(_pillOrigin.y), kDSPillW, kDSPillH);
    }

    if (!CGRectEqualToRect(self.frame, target)) {
        self.frame = target;
        _needsRedraw = YES;
        _idleFramesRemaining = 4;
    }
}

- (void)setExpanded:(BOOL)expanded {
    if (_expanded != expanded) {
        _expanded = expanded;
        g_hostedMenuExpanded = expanded;
        [self syncFrameToSuperview];
        _needsRedraw = YES;
        _idleFramesRemaining = 4;
    }
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)event;
    UITouch *t = [touches anyObject];
    if (!t) return;
    _touchPos = [t locationInView:self];
    _touchStartInSuper = self.superview ? [t locationInView:self.superview] : _touchPos;
    _originAtDragStart = _expanded ? _panelOrigin : _pillOrigin;
    _draggingView = NO;
    _dragTitleBar = (_expanded && _touchPos.y <= 30.0 && _touchPos.x < CGRectGetWidth(self.bounds) - 34.0);
    _touchActive = YES;
    _pendingDown = YES;
    _needsRedraw = YES;
    _idleFramesRemaining = 4;
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)event;
    UITouch *t = [touches anyObject];
    if (!t) return;
    CGPoint curSuper = self.superview ? [t locationInView:self.superview] : [t locationInView:self];
    CGFloat dx = curSuper.x - _touchStartInSuper.x;
    CGFloat dy = curSuper.y - _touchStartInSuper.y;

    if (!_expanded || _dragTitleBar) {
        if (!_draggingView && hypot(dx, dy) >= 8.0) {
            _draggingView = YES;
            _pendingDown = NO;
        }
        if (_draggingView) {
            if (_expanded) {
                _panelOrigin = CGPointMake(_originAtDragStart.x + dx, _originAtDragStart.y + dy);
            } else {
                _pillOrigin = CGPointMake(_originAtDragStart.x + dx, _originAtDragStart.y + dy);
            }
            [self syncFrameToSuperview];
            return;
        }
    }

    _touchPos = [t locationInView:self];
    _needsRedraw = YES;
    _idleFramesRemaining = 4;
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)event;
    UITouch *t = [touches anyObject];
    if (t) _touchPos = [t locationInView:self];
    BOOL wasDragging = _draggingView;
    _draggingView = NO;
    _dragTitleBar = NO;
    _touchActive = NO;
    if (!wasDragging) {
        BOOL shouldCollapse = NO;
        if (!_expanded) {
            // Fast, reliable tap on collapsed pill expands the menu immediately.
            self.expanded = YES;
            return;
        }
        _pendingUp = YES;
    } else {
        _pendingDown = NO;
        _pendingUp = NO;
    }
    _needsRedraw = YES;
    _idleFramesRemaining = 4;
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)event;
    _draggingView = NO;
    _dragTitleBar = NO;
    _touchActive = NO;
    _pendingDown = NO;
    _pendingUp = YES;
    _needsRedraw = YES;
    _idleFramesRemaining = 4;
}

- (void)shutdownImGui {
    _imgui.shutdown();
}

- (void)renderMenuFrame {
    if (self.hidden || self.window.hidden) return;
    if (!_expanded && !_touchActive && !_pendingDown && !_pendingUp && !_needsRedraw && _idleFramesRemaining <= 0) {
        return;
    }
    if (_idleFramesRemaining > 0) _idleFramesRemaining--;
    _needsRedraw = NO;

    CGSize bsz = self.bounds.size;
    if (bsz.width < 1.0 || bsz.height < 1.0) return;
    if (!_imgui.ensureInit(14.0f)) return;

    CAMetalLayer *metalLayer = self.metalLayer;
    CGFloat scale = UIScreen.mainScreen.scale;
    if (metalLayer.contentsScale != scale) metalLayer.contentsScale = scale;
    CGSize dsz = CGSizeMake(round(bsz.width * scale), round(bsz.height * scale));
    if (!CGSizeEqualToSize(metalLayer.drawableSize, dsz)) {
        metalLayer.drawableSize = dsz;
    }

    id<MTLCommandQueue> queue = ds_imgui_metal_queue();
    if (!queue) return;

    @autoreleasepool {
        id<CAMetalDrawable> drawable = [metalLayer nextDrawable];
        if (!drawable) return;

        MTLRenderPassDescriptor *rpd = [MTLRenderPassDescriptor renderPassDescriptor];
        rpd.colorAttachments[0].texture = drawable.texture;
        rpd.colorAttachments[0].loadAction = MTLLoadActionClear;
        rpd.colorAttachments[0].clearColor = MTLClearColorMake(0.0, 0.0, 0.0, 0.0);
        rpd.colorAttachments[0].storeAction = MTLStoreActionStore;

        ImGui::SetCurrentContext(_imgui.ctx);
        ImGuiIO &io = ImGui::GetIO();
        double now = CACurrentMediaTime();
        double dt = now - _imgui.lastTime;
        if (dt <= 0.0 || dt > 0.25) dt = 1.0 / 60.0;
        _imgui.lastTime = now;

        io.DisplaySize = ImVec2((float)bsz.width, (float)bsz.height);
        io.DisplayFramebufferScale = ImVec2((float)scale, (float)scale);
        io.DeltaTime = (float)dt;

        // Feed touch state with 1-frame tap guarantee.
        io.AddMouseSourceEvent(ImGuiMouseSource_TouchScreen);
        if (_pendingDown) {
            io.AddMousePosEvent((float)_touchPos.x, (float)_touchPos.y);
            io.AddMouseButtonEvent(0, true);
            _pendingDown = NO;
        } else if (_touchActive) {
            io.AddMousePosEvent((float)_touchPos.x, (float)_touchPos.y);
            io.AddMouseButtonEvent(0, true);
        } else if (_pendingUp) {
            io.AddMousePosEvent((float)_touchPos.x, (float)_touchPos.y);
            io.AddMouseButtonEvent(0, false);
            _pendingUp = NO;
        } else {
            io.AddMousePosEvent(-FLT_MAX, -FLT_MAX);
            io.AddMouseButtonEvent(0, false);
        }

        ImGui_ImplMetal_NewFrame(rpd);
        ImGui::NewFrame();

        BOOL shouldCollapse = NO;
        if (!_expanded) {
            // Compact floating toggle pill filling this small CAMetalLayer.
            ImGui::SetNextWindowPos(ImVec2(0.0f, 0.0f), ImGuiCond_Always);
            ImGui::SetNextWindowSize(ImVec2((float)bsz.width, (float)bsz.height), ImGuiCond_Always);
            ImGui::SetNextWindowBgAlpha(0.90f);
            ImGui::PushStyleVar(ImGuiStyleVar_WindowPadding, ImVec2(4.0f, 4.0f));
            ImGui::PushStyleVar(ImGuiStyleVar_WindowRounding, 12.0f);
            ImGuiWindowFlags pillFlags = ImGuiWindowFlags_NoTitleBar | ImGuiWindowFlags_NoResize |
                                         ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoSavedSettings |
                                         ImGuiWindowFlags_NoScrollbar | ImGuiWindowFlags_NoCollapse;
            if (ImGui::Begin("##DSFloatingPill", nullptr, pillFlags)) {
                ImGui::Button("DARKPUBG [+]", ImVec2((float)bsz.width - 8.0f, (float)bsz.height - 8.0f));
            }
            ImGui::End();
            ImGui::PopStyleVar(2);
        } else {
            // Expanded tabbed ImGui menu filling this bounded CAMetalLayer.
            ImGui::SetNextWindowPos(ImVec2(0.0f, 0.0f), ImGuiCond_Always);
            ImGui::SetNextWindowSize(ImVec2((float)bsz.width, (float)bsz.height), ImGuiCond_Always);

            bool openFlag = true;
            ImGuiWindowFlags menuFlags = ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoResize |
                                         ImGuiWindowFlags_NoCollapse | ImGuiWindowFlags_NoSavedSettings;
            if (ImGui::Begin("DARKPUBG  |  ImGui Metal", &openFlag, menuFlags)) {
                const bool en = (g_pubgLanguage == 1);
                if (ImGui::BeginTabBar("##DSMenuTabs")) {
                    // --- TAB 1: ESP ---
                    if (ImGui::BeginTabItem(en ? "ESP" : "HIEN DICH")) {
                        bool espOn = ds_hosted_esp_enabled();
                        if (ImGui::Checkbox(en ? "Enable ESP" : "Bat ESP", &espOn)) {
                            ds_hosted_esp_set_enabled(espOn);
                        }
                        ImGui::Separator();

                        if (ImGui::BeginTable("##EspGrid", 2, ImGuiTableFlags_SizingStretchSame)) {
                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref(en ? "3D Box" : "Khung 3D", &g_pubgEspBox, @"pubg_box");
                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref(en ? "Draw Line" : "Duong Ke", &g_pubgEspLine, @"pubg_line");

                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref(en ? "Skeleton" : "Khung Xuong", &g_pubgEspSkeleton, @"pubg_skeleton");
                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref(en ? "Health Bar" : "Thanh Mau", &g_pubgEspHealth, @"pubg_health");

                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref(en ? "Player Name" : "Ten Dich", &g_pubgEspName, @"pubg_name");
                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref(en ? "Distance" : "Khoang Cach", &g_pubgEspDist, @"pubg_dist");

                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref(en ? "Enemy Count" : "Dem Dich", &g_pubgEspEnemyNumber, @"pubg_enemy_num");
                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref(en ? "Mini Radar" : "Radar Mini", &g_pubgEspRadar, @"pubg_radar");

                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref(en ? "Back Arrow" : "Mui Ten Sau", &g_pubgEspArrow, @"pubg_arrow");
                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref(en ? "Team ID" : "So Team", &g_pubgEspTeam, @"pubg_team");

                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref(en ? "Country Flag" : "Quoc Gia", &g_pubgEspFlag, @"pubg_flag");
                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref(en ? "Grenade" : "Canh Bao Bom", &g_pubgEspGrenade, @"pubg_grenade");
                            ImGui::EndTable();
                        }

                        ImGui::Spacing();
                        if (ImGui::SliderFloat(en ? "ESP Dist (m)" : "Tam Xa (m)", &g_dspubgMaxDistance, 50.0f, 500.0f, "%.0f m")) {
                            [NSUserDefaults.standardUserDefaults setFloat:g_dspubgMaxDistance forKey:@"pubg_zoom_dist"];
                        }
                        if (ImGui::SliderFloat(en ? "Line Width" : "Do Day Net", &g_pubgEspThickness, 0.8f, 3.5f, "%.1f px")) {
                            [NSUserDefaults.standardUserDefaults setFloat:g_pubgEspThickness forKey:@"pubg_thickness"];
                        }

                        ImGui::Spacing();
                        if (ImGui::Button(en ? "Reset All Defaults" : "Khoi Phuc Mac Dinh", ImVec2(-1.0f, 28.0f))) {
                            ds_imgui_reset_all_pubg_settings();
                        }
                        ImGui::EndTabItem();
                    }

                    // --- TAB 2: ITEMS ---
                    if (ImGui::BeginTabItem(en ? "ITEMS" : "VAT PHAM")) {
                        if (ImGui::BeginTable("##ItemsGrid", 2, ImGuiTableFlags_SizingStretchSame)) {
                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref(en ? "Vehicles" : "Xe Co", &g_pubgEspVehicle, @"pubg_vehicle");
                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref(en ? "Loot Crates" : "Hom Xac / Thinh", &g_pubgEspCrate, @"pubg_crate");

                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref("Flare Gun", &g_pubgEspFlareGun, @"pubg_flaregun");
                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref(en ? "Scopes" : "Ong Ngam", &g_pubgEspScope, @"pubg_scope");

                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref(en ? "Meds / Boost" : "Mau / Nuoc", &g_pubgEspDrug, @"pubg_drug");
                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref("Ammo", &g_pubgEspAmmo, @"pubg_ammo");

                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref("AR Rifles", &g_pubgEspWeaponAR, @"pubg_weapon_ar");
                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref("SMG", &g_pubgEspWeaponSMG, @"pubg_weapon_smg");

                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref("Shotgun", &g_pubgEspWeaponShotgun, @"pubg_weapon_shotgun");
                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref("Sniper / DMR", &g_pubgEspWeaponSniper, @"pubg_weapon_sniper");

                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref("Armor Lv1", &g_pubgEspArmorLv1, @"pubg_armor_lv1");
                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref("Armor Lv2", &g_pubgEspArmorLv2, @"pubg_armor_lv2");

                            ImGui::TableNextColumn();
                            ds_imgui_toggle_pref("Armor Lv3", &g_pubgEspArmorLv3, @"pubg_armor_lv3");
                            ImGui::EndTable();
                        }

                        ImGui::Spacing();
                        if (ImGui::SliderFloat(en ? "Item Dist (m)" : "Tam Do (m)", &g_pubgItemMaxDistance, 30.0f, 300.0f, "%.0f m")) {
                            [NSUserDefaults.standardUserDefaults setFloat:g_pubgItemMaxDistance forKey:@"pubg_item_dist"];
                        }
                        ImGui::EndTabItem();
                    }

                    // --- TAB 3: SETTINGS ---
                    if (ImGui::BeginTabItem(en ? "SETTINGS" : "CAI DAT")) {
                        ImGui::TextUnformatted(en ? "Language / Ngon Ngu:" : "Ngon Ngu / Language:");
                        if (ImGui::RadioButton("Tieng Viet", g_pubgLanguage == 0)) {
                            g_pubgLanguage = 0;
                            [NSUserDefaults.standardUserDefaults setInteger:0 forKey:@"pubg_language"];
                        }
                        ImGui::SameLine();
                        if (ImGui::RadioButton("English", g_pubgLanguage == 1)) {
                            g_pubgLanguage = 1;
                            [NSUserDefaults.standardUserDefaults setInteger:1 forKey:@"pubg_language"];
                        }

                        ImGui::Separator();
                        int te = 0, tb = 0;
                        ds_pubg_get_total_counts(&te, &tb);
                        ImGui::Text("Renderer: Dear ImGui %s (Metal)", IMGUI_VERSION);
                        ImGui::Text("Target: %s  |  Match: %s",
                                    ds_pubg_has_render_source() ? "Attached" : "Waiting",
                                    ds_pubg_has_active_match() ? "Active" : "Lobby/Idle");
                        ImGui::Text("Around: %d Players, %d Bots", te, tb);
                        ImGui::EndTabItem();
                    }
                    ImGui::EndTabBar();
                }
            }
            ImGui::End();
            if (!openFlag) {
                shouldCollapse = YES;
            }
        }

        ImGui::Render();
        id<MTLCommandBuffer> cb = [queue commandBuffer];
        id<MTLRenderCommandEncoder> enc = [cb renderCommandEncoderWithDescriptor:rpd];
        ImGui_ImplMetal_RenderDrawData(ImGui::GetDrawData(), cb, enc);
        [enc endEncoding];
        [cb presentDrawable:drawable];
        [cb commit];
        _imgui.clearedTransparent = false;
        if (shouldCollapse) {
            self.expanded = NO;
        }
    }
}

@end
