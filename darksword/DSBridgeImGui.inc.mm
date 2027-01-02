// DSBridgeImGui.inc.mm — Background-safe Dear ImGui Software Renderer (CoreGraphics -> CALayer)
// for PUBG ESP overlay and interactive Menu (DarkFF proven pattern).
// Included by DSBridgeESP.inc.mm.

#include <unistd.h>
#include <math.h>
#include <stdio.h>
#include <string.h>
#include <float.h>
#include <algorithm>
#include "imgui.h"

#pragma mark - Persistent PUBG Defaults Loader

static int g_pubgEspHealthStyle = 0;    // 0 = Vertical bar (left of enemy), 1 = Text ("HP: 100" below name)
static int g_pubgEspSkelColorMode = 1;  // 0 = By team color, 1 = Solid white (default)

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
        if ([defaults objectForKey:@"pubg_health_style"] != nil) g_pubgEspHealthStyle = (int)[defaults integerForKey:@"pubg_health_style"];
        if ([defaults objectForKey:@"pubg_skel_color_mode"] != nil) g_pubgEspSkelColorMode = (int)[defaults integerForKey:@"pubg_skel_color_mode"];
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
    g_pubgEspHealthStyle = 0;
    g_pubgEspSkelColorMode = 1;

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

#pragma mark - Background-Safe Software Rasterizer (DSImGuiSoftCanvas)

static void ds_imgui_apply_dark_style(ImGuiStyle &s) {
    ImGui::StyleColorsDark(&s);
    s.WindowRounding = 5.0f;
    s.ChildRounding = 3.0f;
    s.FrameRounding = 0.0f;
    s.GrabRounding = 0.0f;
    s.PopupRounding = 3.0f;
    s.ScrollbarRounding = 3.0f;
    s.TabRounding = 2.0f;
    s.WindowBorderSize = 1.0f;
    s.ChildBorderSize = 1.0f;
    s.FrameBorderSize = 0.0f;
    s.WindowTitleAlign = ImVec2(0.5f, 0.5f);
    s.WindowPadding = ImVec2(7.0f, 6.0f);
    s.FramePadding = ImVec2(6.0f, 4.0f);
    s.ItemSpacing = ImVec2(6.0f, 5.0f);
    s.TouchExtraPadding = ImVec2(2.0f, 2.0f);
    s.ScrollbarSize = 8.0f;
    s.GrabMinSize = 8.0f;

    ImVec4 *c = s.Colors;
    c[ImGuiCol_WindowBg]         = ImVec4(0.08f, 0.08f, 0.08f, 0.88f);
    c[ImGuiCol_ChildBg]          = ImVec4(0.05f, 0.05f, 0.05f, 0.50f);
    c[ImGuiCol_PopupBg]          = ImVec4(0.11f, 0.11f, 0.11f, 0.95f);
    c[ImGuiCol_Border]           = ImVec4(0.32f, 0.32f, 0.32f, 0.85f);
    c[ImGuiCol_BorderShadow]     = ImVec4(0.00f, 0.00f, 0.00f, 0.00f);
    c[ImGuiCol_TitleBg]          = ImVec4(0.19f, 0.19f, 0.19f, 0.96f);
    c[ImGuiCol_TitleBgActive]    = ImVec4(0.19f, 0.19f, 0.19f, 0.98f);
    c[ImGuiCol_TitleBgCollapsed] = ImVec4(0.15f, 0.15f, 0.15f, 0.90f);
    c[ImGuiCol_FrameBg]          = ImVec4(0.25f, 0.25f, 0.25f, 0.95f);
    c[ImGuiCol_FrameBgHovered]   = ImVec4(0.31f, 0.31f, 0.31f, 0.98f);
    c[ImGuiCol_FrameBgActive]    = ImVec4(0.36f, 0.36f, 0.36f, 1.00f);
    c[ImGuiCol_CheckMark]        = ImVec4(1.00f, 1.00f, 1.00f, 1.00f);
    c[ImGuiCol_SliderGrab]       = ImVec4(0.22f, 0.50f, 0.95f, 1.00f);
    c[ImGuiCol_SliderGrabActive] = ImVec4(0.30f, 0.58f, 1.00f, 1.00f);
    c[ImGuiCol_Button]           = ImVec4(0.25f, 0.25f, 0.25f, 0.96f);
    c[ImGuiCol_ButtonHovered]    = ImVec4(0.33f, 0.33f, 0.33f, 0.98f);
    c[ImGuiCol_ButtonActive]     = ImVec4(0.42f, 0.42f, 0.42f, 1.00f);
    c[ImGuiCol_Tab]              = ImVec4(0.17f, 0.17f, 0.17f, 0.95f);
    c[ImGuiCol_TabHovered]       = ImVec4(0.35f, 0.35f, 0.35f, 0.98f);
    c[ImGuiCol_TabSelected]      = ImVec4(0.47f, 0.47f, 0.47f, 0.98f);
    c[ImGuiCol_Header]           = ImVec4(0.28f, 0.28f, 0.28f, 0.92f);
    c[ImGuiCol_HeaderHovered]    = ImVec4(0.36f, 0.36f, 0.36f, 0.96f);
    c[ImGuiCol_HeaderActive]     = ImVec4(0.44f, 0.44f, 0.44f, 1.00f);
    c[ImGuiCol_Separator]        = ImVec4(0.32f, 0.32f, 0.32f, 0.80f);
    c[ImGuiCol_ScrollbarBg]      = ImVec4(0.08f, 0.08f, 0.08f, 0.55f);
    c[ImGuiCol_ScrollbarGrab]    = ImVec4(0.35f, 0.35f, 0.35f, 0.92f);
    c[ImGuiCol_Text]             = ImVec4(0.95f, 0.95f, 0.95f, 1.00f);
    c[ImGuiCol_TextDisabled]     = ImVec4(0.55f, 0.55f, 0.55f, 1.00f);
}

struct DSImGuiSoftCanvas {
    ImGuiContext *ctx = nullptr;
    unsigned char *atlasAlpha = nullptr;
    int atlasW = 0;
    int atlasH = 0;
    CGColorSpaceRef colorSpace = nullptr;
    CGContextRef bitmapCtx = nullptr;
    uint32_t *pixels = nullptr;
    int bufW = 0;
    int bufH = 0;
    int prevDirtyMinY = 0;
    int prevDirtyMaxY = -1;
    int curDirtyMinY = 0x7FFFFFFF;
    int curDirtyMaxY = -1;
    float scale = 1.25f;
    float widthPt = 0.0f;
    float heightPt = 0.0f;
    double lastFrameTime = 0.0;

    bool init(float renderScale, float fontSizePx) {
        if (ctx) return true;
        scale = renderScale;
        ctx = ImGui::CreateContext();
        if (!ctx) return false;
        ImGui::SetCurrentContext(ctx);
        ImGuiIO &io = ImGui::GetIO();
        io.IniFilename = nullptr;
        io.LogFilename = nullptr;
        io.BackendPlatformName = "DarkPubg-iOS";
        io.BackendRendererName = "DarkPubg-SoftCG";
        io.ConfigFlags |= ImGuiConfigFlags_IsTouchScreen;
        io.ConfigInputTrickleEventQueue = false;

        ds_imgui_apply_dark_style(ImGui::GetStyle());

        ImFontConfig cfg;
        cfg.OversampleH = 2;
        cfg.OversampleV = 2;
        cfg.PixelSnapH = true;
        cfg.RasterizerMultiply = 1.15f;

        float nativePx = fontSizePx * scale;
        static const char *const kSystemFonts[] = {
            "/System/Library/Fonts/CoreUI/SFUI.ttf",
            "/System/Library/Fonts/Core/SFUI.ttf",
            "/System/Library/Fonts/Core/HelveticaNeue.ttc",
            "/System/Library/Fonts/Core/Arial.ttf",
            "/System/Library/Fonts/Core/PingFang.ttc",
        };
        ImFont *loadedFont = nullptr;
        for (size_t i = 0; i < sizeof(kSystemFonts) / sizeof(kSystemFonts[0]); i++) {
            if (access(kSystemFonts[i], R_OK) == 0) {
                loadedFont = io.Fonts->AddFontFromFileTTF(
                    kSystemFonts[i], nativePx, &cfg, io.Fonts->GetGlyphRangesVietnamese());
                if (loadedFont) break;
            }
        }
        if (!loadedFont) {
            cfg.SizePixels = nativePx;
            io.Fonts->AddFontDefault(&cfg);
        }
        io.FontGlobalScale = 1.0f / scale;
        io.Fonts->GetTexDataAsAlpha8(&atlasAlpha, &atlasW, &atlasH);
        io.Fonts->SetTexID((ImTextureID)(uintptr_t)1);

        colorSpace = CGColorSpaceCreateDeviceRGB();
        lastFrameTime = CACurrentMediaTime();
        return (atlasAlpha != nullptr && atlasW > 0 && atlasH > 0 && colorSpace != nullptr);
    }

    void releaseBuffer() {
        if (bitmapCtx) {
            CGContextRelease(bitmapCtx);
            bitmapCtx = nullptr;
        }
        if (pixels) {
            free(pixels);
            pixels = nullptr;
        }
        bufW = 0;
        bufH = 0;
    }

    void destroy() {
        releaseBuffer();
        if (colorSpace) {
            CGColorSpaceRelease(colorSpace);
            colorSpace = nullptr;
        }
        if (ctx) {
            ImGui::DestroyContext(ctx);
            ctx = nullptr;
        }
        atlasAlpha = nullptr;
        atlasW = 0;
        atlasH = 0;
    }

    bool ensureSize(float wPt, float hPt) {
        if (!isfinite(wPt) || !isfinite(hPt) || wPt < 4.0f || hPt < 4.0f) return false;
        widthPt = wPt;
        heightPt = hPt;
        int targetW = (int)ceilf(wPt * scale);
        int targetH = (int)ceilf(hPt * scale);
        if (targetW < 4) targetW = 4;
        if (targetH < 4) targetH = 4;
        if (targetW == bufW && targetH == bufH && bitmapCtx && pixels) {
            return true;
        }
        releaseBuffer();
        size_t bytes = (size_t)targetW * (size_t)targetH * sizeof(uint32_t);
        pixels = (uint32_t *)calloc(1, bytes);
        if (!pixels) return false;
        CGBitmapInfo info = kCGBitmapByteOrder32Little | kCGImageAlphaPremultipliedFirst;
        bitmapCtx = CGBitmapContextCreate(
            pixels, (size_t)targetW, (size_t)targetH, 8,
            (size_t)targetW * sizeof(uint32_t), colorSpace, info);
        if (!bitmapCtx) {
            free(pixels);
            pixels = nullptr;
            return false;
        }
        bufW = targetW;
        bufH = targetH;
        prevDirtyMinY = 0;
        prevDirtyMaxY = -1;
        curDirtyMinY = 0x7FFFFFFF;
        curDirtyMaxY = -1;
        return true;
    }

    void beginFrame(float wPt, float hPt) {
        if (!ctx || !ensureSize(wPt, hPt)) return;
        ImGui::SetCurrentContext(ctx);
        ImGuiIO &io = ImGui::GetIO();
        io.DisplaySize = ImVec2(widthPt, heightPt);
        io.DisplayFramebufferScale = ImVec2(scale, scale);
        double now = CACurrentMediaTime();
        double dt = now - lastFrameTime;
        lastFrameTime = now;
        if (!isfinite(dt) || dt <= 0.0 || dt > 0.25) dt = 1.0 / 60.0;
        io.DeltaTime = (float)dt;
        ImGui::NewFrame();
    }

    static inline void blendPixel(uint32_t *dstPtr, uint32_t r, uint32_t g, uint32_t b, uint32_t a) {
        if (a == 0u) return;
        if (a == 255u) {
            *dstPtr = (255u << 24) | (r << 16) | (g << 8) | b;
            return;
        }
        uint32_t invA = 255u - a;
        uint32_t pr = (r * a + 127u) / 255u;
        uint32_t pg = (g * a + 127u) / 255u;
        uint32_t pb = (b * a + 127u) / 255u;
        uint32_t d = *dstPtr;
        uint32_t db = d & 0xFFu;
        uint32_t dg = (d >> 8) & 0xFFu;
        uint32_t dr = (d >> 16) & 0xFFu;
        uint32_t da = (d >> 24) & 0xFFu;
        uint32_t outB = pb + ((db * invA + 127u) / 255u);
        uint32_t outG = pg + ((dg * invA + 127u) / 255u);
        uint32_t outR = pr + ((dr * invA + 127u) / 255u);
        uint32_t outA = a  + ((da * invA + 127u) / 255u);
        if (outB > 255u) outB = 255u;
        if (outG > 255u) outG = 255u;
        if (outR > 255u) outR = 255u;
        if (outA > 255u) outA = 255u;
        *dstPtr = (outA << 24) | (outR << 16) | (outG << 8) | outB;
    }

    inline uint32_t sampleAtlas(float u, float v) const {
        if (!atlasAlpha || atlasW <= 0 || atlasH <= 0) return 255u;
        int tx = (int)(u * (float)atlasW);
        int ty = (int)(v * (float)atlasH);
        if (tx < 0) tx = 0; else if (tx >= atlasW) tx = atlasW - 1;
        if (ty < 0) ty = 0; else if (ty >= atlasH) ty = atlasH - 1;
        return (uint32_t)atlasAlpha[ty * atlasW + tx];
    }

    void rasterizeTriangle(const ImDrawVert &v0, const ImDrawVert &v1, const ImDrawVert &v2,
                           int clipMinX, int clipMinY, int clipMaxX, int clipMaxY,
                           bool hasTex) {
        float x0 = v0.pos.x * scale, y0 = v0.pos.y * scale;
        float x1 = v1.pos.x * scale, y1 = v1.pos.y * scale;
        float x2 = v2.pos.x * scale, y2 = v2.pos.y * scale;

        float area = (x1 - x0) * (y2 - y0) - (y1 - y0) * (x2 - x0);
        if (fabsf(area) < 1e-4f) return;

        const ImDrawVert *a = &v0, *b = &v1, *c = &v2;
        if (area < 0.0f) {
            std::swap(x1, x2);
            std::swap(y1, y2);
            std::swap(b, c);
            area = -area;
        }
        float invArea = 1.0f / area;

        int minX = (int)floorf(fminf(x0, fminf(x1, x2)));
        int minY = (int)floorf(fminf(y0, fminf(y1, y2)));
        int maxX = (int)ceilf(fmaxf(x0, fmaxf(x1, x2))) - 1;
        int maxY = (int)ceilf(fmaxf(y0, fmaxf(y1, y2))) - 1;
        if (minX < clipMinX) minX = clipMinX;
        if (minY < clipMinY) minY = clipMinY;
        if (maxX > clipMaxX) maxX = clipMaxX;
        if (maxY > clipMaxY) maxY = clipMaxY;
        if (minX > maxX || minY > maxY) return;

        if (minY < curDirtyMinY) curDirtyMinY = minY;
        if (maxY > curDirtyMaxY) curDirtyMaxY = maxY;

        bool flatColor = (a->col == b->col && a->col == c->col);
        bool flatUV = (!hasTex) ||
            (fabsf(a->uv.x - b->uv.x) < 1e-5f && fabsf(a->uv.x - c->uv.x) < 1e-5f &&
             fabsf(a->uv.y - b->uv.y) < 1e-5f && fabsf(a->uv.y - c->uv.y) < 1e-5f);

        float dx01 = x1 - x0, dy01 = y1 - y0;
        float dx12 = x2 - x1, dy12 = y2 - y1;
        float dx20 = x0 - x2, dy20 = y0 - y2;

        if (flatColor && flatUV) {
            uint32_t col = a->col;
            uint32_t r = col & 0xFFu;
            uint32_t g = (col >> 8) & 0xFFu;
            uint32_t bl = (col >> 16) & 0xFFu;
            uint32_t al = (col >> 24) & 0xFFu;
            if (hasTex) {
                uint32_t ta = sampleAtlas(a->uv.x, a->uv.y);
                al = (al * ta + 127u) / 255u;
            }
            if (al == 0u) return;

            if (al >= 248u) {
                const uint32_t packed = (255u << 24) | (r << 16) | (g << 8) | bl;
                for (int py = minY; py <= maxY; py++) {
                    float fy = (float)py + 0.5f;
                    float fx = (float)minX + 0.5f;
                    float e0 = dx12 * (fy - y1) - dy12 * (fx - x1);
                    float e1 = dx20 * (fy - y2) - dy20 * (fx - x2);
                    float e2 = dx01 * (fy - y0) - dy01 * (fx - x0);
                    uint32_t *row = pixels + (size_t)py * (size_t)bufW;
                    for (int px = minX; px <= maxX; px++) {
                        if (e0 >= 0.0f && e1 >= 0.0f && e2 >= 0.0f) {
                            row[px] = packed;
                        }
                        e0 -= dy12;
                        e1 -= dy20;
                        e2 -= dy01;
                    }
                }
            } else {
                const uint32_t invA = 255u - al;
                const uint32_t pr = (r * al + 127u) / 255u;
                const uint32_t pg = (g * al + 127u) / 255u;
                const uint32_t pb = (bl * al + 127u) / 255u;
                for (int py = minY; py <= maxY; py++) {
                    float fy = (float)py + 0.5f;
                    float fx = (float)minX + 0.5f;
                    float e0 = dx12 * (fy - y1) - dy12 * (fx - x1);
                    float e1 = dx20 * (fy - y2) - dy20 * (fx - x2);
                    float e2 = dx01 * (fy - y0) - dy01 * (fx - x0);
                    uint32_t *row = pixels + (size_t)py * (size_t)bufW;
                    for (int px = minX; px <= maxX; px++) {
                        if (e0 >= 0.0f && e1 >= 0.0f && e2 >= 0.0f) {
                            uint32_t d = row[px];
                            if (d == 0u) {
                                row[px] = (al << 24) | (pr << 16) | (pg << 8) | pb;
                            } else {
                                uint32_t outB = pb + (((d & 0xFFu) * invA + 127u) / 255u);
                                uint32_t outG = pg + ((((d >> 8) & 0xFFu) * invA + 127u) / 255u);
                                uint32_t outR = pr + ((((d >> 16) & 0xFFu) * invA + 127u) / 255u);
                                uint32_t outA = al + ((((d >> 24) & 0xFFu) * invA + 127u) / 255u);
                                row[px] = ((outA > 255u ? 255u : outA) << 24) |
                                          ((outR > 255u ? 255u : outR) << 16) |
                                          ((outG > 255u ? 255u : outG) << 8) |
                                          (outB > 255u ? 255u : outB);
                            }
                        }
                        e0 -= dy12;
                        e1 -= dy20;
                        e2 -= dy01;
                    }
                }
            }
            return;
        }

        if (flatColor && hasTex) {
            const uint32_t col = a->col;
            const uint32_t rr = col & 0xFFu;
            const uint32_t gg = (col >> 8) & 0xFFu;
            const uint32_t bb = (col >> 16) & 0xFFu;
            const uint32_t baseA = (col >> 24) & 0xFFu;
            if (baseA == 0u) return;
            for (int py = minY; py <= maxY; py++) {
                float fy = (float)py + 0.5f;
                float fx = (float)minX + 0.5f;
                float e0 = dx12 * (fy - y1) - dy12 * (fx - x1);
                float e1 = dx20 * (fy - y2) - dy20 * (fx - x2);
                float e2 = dx01 * (fy - y0) - dy01 * (fx - x0);
                uint32_t *row = pixels + (size_t)py * (size_t)bufW;
                for (int px = minX; px <= maxX; px++) {
                    if (e0 >= 0.0f && e1 >= 0.0f && e2 >= 0.0f) {
                        float w0 = e0 * invArea;
                        float w1 = e1 * invArea;
                        float w2 = 1.0f - w0 - w1;
                        uint32_t ta = sampleAtlas(w0 * a->uv.x + w1 * b->uv.x + w2 * c->uv.x,
                                                  w0 * a->uv.y + w1 * b->uv.y + w2 * c->uv.y);
                        if (ta > 0u) {
                            uint32_t aa = (baseA == 255u) ? ta : ((baseA * ta + 127u) / 255u);
                            if (aa > 0u) blendPixel(row + px, rr, gg, bb, aa);
                        }
                    }
                    e0 -= dy12;
                    e1 -= dy20;
                    e2 -= dy01;
                }
            }
            return;
        }

        float r0 = (float)(a->col & 0xFFu), g0 = (float)((a->col >> 8) & 0xFFu),
              b0 = (float)((a->col >> 16) & 0xFFu), a0 = (float)((a->col >> 24) & 0xFFu);
        float r1 = (float)(b->col & 0xFFu), g1 = (float)((b->col >> 8) & 0xFFu),
              b1 = (float)((b->col >> 16) & 0xFFu), a1 = (float)((b->col >> 24) & 0xFFu);
        float r2 = (float)(c->col & 0xFFu), g2 = (float)((c->col >> 8) & 0xFFu),
              b2 = (float)((c->col >> 16) & 0xFFu), a2 = (float)((c->col >> 24) & 0xFFu);

        for (int py = minY; py <= maxY; py++) {
            float fy = (float)py + 0.5f;
            float fx = (float)minX + 0.5f;
            float e0 = dx12 * (fy - y1) - dy12 * (fx - x1);
            float e1 = dx20 * (fy - y2) - dy20 * (fx - x2);
            float e2 = dx01 * (fy - y0) - dy01 * (fx - x0);
            uint32_t *row = pixels + (size_t)py * (size_t)bufW;
            for (int px = minX; px <= maxX; px++) {
                if (e0 >= 0.0f && e1 >= 0.0f && e2 >= 0.0f) {
                    float w0 = e0 * invArea;
                    float w1 = e1 * invArea;
                    float w2 = 1.0f - w0 - w1;
                    uint32_t rr, gg, bb, aa;
                    if (flatColor) {
                        rr = a->col & 0xFFu;
                        gg = (a->col >> 8) & 0xFFu;
                        bb = (a->col >> 16) & 0xFFu;
                        aa = (a->col >> 24) & 0xFFu;
                    } else {
                        rr = (uint32_t)fminf(fmaxf(w0 * r0 + w1 * r1 + w2 * r2, 0.0f), 255.0f);
                        gg = (uint32_t)fminf(fmaxf(w0 * g0 + w1 * g1 + w2 * g2, 0.0f), 255.0f);
                        bb = (uint32_t)fminf(fmaxf(w0 * b0 + w1 * b1 + w2 * b2, 0.0f), 255.0f);
                        aa = (uint32_t)fminf(fmaxf(w0 * a0 + w1 * a1 + w2 * a2, 0.0f), 255.0f);
                    }
                    if (hasTex && aa > 0u) {
                        float u = w0 * a->uv.x + w1 * b->uv.x + w2 * c->uv.x;
                        float v = w0 * a->uv.y + w1 * b->uv.y + w2 * c->uv.y;
                        uint32_t ta = sampleAtlas(u, v);
                        aa = (aa * ta + 127u) / 255u;
                    }
                    blendPixel(row + px, rr, gg, bb, aa);
                }
                e0 -= dy12;
                e1 -= dy20;
                e2 -= dy01;
            }
        }
    }

    void endFrameToLayer(CALayer *targetLayer) {
        if (!ctx || !bitmapCtx || !pixels || !targetLayer) return;
        ImGui::SetCurrentContext(ctx);
        ImGui::Render();
        ImDrawData *drawData = ImGui::GetDrawData();
        if (!drawData || drawData->TotalVtxCount == 0) {
            targetLayer.contents = nil;
            return;
        }

        ImFontAtlas *fonts = ImGui::GetIO().Fonts;
        if (fonts && fonts->TexData && fonts->TexData->Pixels) {
            atlasAlpha = (unsigned char *)fonts->TexData->Pixels;
            atlasW = fonts->TexData->Width;
            atlasH = fonts->TexData->Height;
        }

        if (prevDirtyMaxY >= prevDirtyMinY) {
            int y0 = prevDirtyMinY < 0 ? 0 : prevDirtyMinY;
            int y1 = prevDirtyMaxY >= bufH ? (bufH - 1) : prevDirtyMaxY;
            if (y1 >= y0) {
                memset(pixels + (size_t)y0 * (size_t)bufW, 0,
                       (size_t)(y1 - y0 + 1) * (size_t)bufW * sizeof(uint32_t));
            }
        }
        curDirtyMinY = 0x7FFFFFFF;
        curDirtyMaxY = -1;
        ImVec2 clipOff = drawData->DisplayPos;

        for (int n = 0; n < drawData->CmdListsCount; n++) {
            const ImDrawList *cmdList = drawData->CmdLists[n];
            const ImDrawVert *vtxBuf = cmdList->VtxBuffer.Data;
            const ImDrawIdx *idxBuf = cmdList->IdxBuffer.Data;

            for (int cmdIdx = 0; cmdIdx < cmdList->CmdBuffer.Size; cmdIdx++) {
                const ImDrawCmd &pcmd = cmdList->CmdBuffer[cmdIdx];
                if (pcmd.UserCallback) {
                    pcmd.UserCallback(cmdList, &pcmd);
                    continue;
                }
                int clipMinX = (int)floorf((pcmd.ClipRect.x - clipOff.x) * scale);
                int clipMinY = (int)floorf((pcmd.ClipRect.y - clipOff.y) * scale);
                int clipMaxX = (int)ceilf((pcmd.ClipRect.z - clipOff.x) * scale) - 1;
                int clipMaxY = (int)ceilf((pcmd.ClipRect.w - clipOff.y) * scale) - 1;
                if (clipMinX < 0) clipMinX = 0;
                if (clipMinY < 0) clipMinY = 0;
                if (clipMaxX >= bufW) clipMaxX = bufW - 1;
                if (clipMaxY >= bufH) clipMaxY = bufH - 1;
                if (clipMinX > clipMaxX || clipMinY > clipMaxY) continue;

                bool hasTex = (pcmd.GetTexID() != (ImTextureID)0);
                unsigned int elemCount = pcmd.ElemCount;
                unsigned int idxOff = pcmd.IdxOffset;
                unsigned int vtxOff = pcmd.VtxOffset;
                for (unsigned int i = 0; i + 2 < elemCount; i += 3) {
                    const ImDrawVert &v0 = vtxBuf[vtxOff + idxBuf[idxOff + i]];
                    const ImDrawVert &v1 = vtxBuf[vtxOff + idxBuf[idxOff + i + 1]];
                    const ImDrawVert &v2 = vtxBuf[vtxOff + idxBuf[idxOff + i + 2]];
                    rasterizeTriangle(v0, v1, v2, clipMinX, clipMinY, clipMaxX, clipMaxY, hasTex);
                }
            }
        }

        prevDirtyMinY = curDirtyMinY;
        prevDirtyMaxY = curDirtyMaxY;

        CGImageRef img = CGBitmapContextCreateImage(bitmapCtx);
        if (img) {
            targetLayer.contentsScale = scale;
            targetLayer.contents = (__bridge id)img;
            CGImageRelease(img);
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
    (void)width;
    (void)height;
    const float radius = 58.0f;
    const float cx = 18.0f + radius;
    const float cy = 48.0f + radius;

    dl->AddCircleFilled(ImVec2(cx, cy), radius, IM_COL32(10, 14, 22, 165), 32);
    dl->AddCircle(ImVec2(cx, cy), radius, IM_COL32(70, 170, 255, 190), 32, 1.4f);
    dl->AddCircle(ImVec2(cx, cy), radius * 0.5f, IM_COL32(255, 255, 255, 45), 24, 1.0f);
    dl->AddLine(ImVec2(cx - radius, cy), ImVec2(cx + radius, cy), IM_COL32(255, 255, 255, 40), 1.0f);
    dl->AddLine(ImVec2(cx, cy - radius), ImVec2(cx, cy + radius), IM_COL32(255, 255, 255, 40), 1.0f);
    dl->AddCircleFilled(ImVec2(cx, cy), 3.0f, IM_COL32(80, 220, 255, 255), 10);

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
        dl->AddCircleFilled(ImVec2(cx + rx, cy + ry), 3.0f, dotCol, 8);
    }
}

static inline ImU32 ds_imgui_team_color(int teamId, bool isAI, bool isKnocked) {
    if (isKnocked) return IM_COL32(255, 55, 55, 245);
    if (isAI) return IM_COL32(255, 235, 60, 245);
    static const ImU32 kPalette[] = {
        IM_COL32(255, 230, 50, 245),   // Yellow
        IM_COL32(60, 220, 255, 245),   // Cyan
        IM_COL32(70, 255, 110, 245),   // Green
        IM_COL32(255, 145, 50, 245),   // Orange
        IM_COL32(255, 95, 210, 245),   // Magenta
        IM_COL32(165, 130, 255, 245),  // Violet
        IM_COL32(255, 255, 255, 245),  // White
    };
    int idx = (teamId > 0 ? teamId : 0) % (int)(sizeof(kPalette) / sizeof(kPalette[0]));
    return kPalette[idx];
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
    const float snapOriginY = 0.0f;
    const float thick = g_pubgEspThickness;

    const ImU32 colAlive    = IM_COL32(0, 255, 90, 245);
    const ImU32 colKnocked  = IM_COL32(255, 50, 50, 245);
    const ImU32 colSnap     = IM_COL32(255, 255, 255, 210);
    const ImU32 colName     = IM_COL32(50, 195, 255, 255);
    const ImU32 colHpGreen  = IM_COL32(0, 255, 70, 255);
    const ImU32 colHpYellow = IM_COL32(255, 215, 40, 255);
    const ImU32 colHpRed    = IM_COL32(255, 55, 55, 255);
    const ImU32 colHpBg     = IM_COL32(15, 15, 15, 200);
    const ImU32 colWhite    = IM_COL32(255, 255, 255, 255);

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
        const float bottomY = p.screenY + p.boxHeight;
        const ImU32 boxCol = p.isKnocked ? colKnocked : colAlive;

        // 1. Snapline (VN Prime style: crisp white from top-center to head)
        if (g_pubgEspLine) {
            float headTargetX = (p.hasSkeleton && p.skeleton[0].valid) ? p.skeleton[0].x : centerX;
            float headTargetY = (p.hasSkeleton && p.skeleton[0].valid) ? p.skeleton[0].y : topY;
            dl->AddLine(ImVec2(snapOriginX, snapOriginY), ImVec2(headTargetX, headTargetY),
                        p.isKnocked ? colKnocked : colSnap, fminf(thick, 1.3f));
        }

        // 2. 3D or 2D Box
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

        // 3. Skeleton + Head Ring (color mode: By Team vs Solid White)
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
            const ImU32 sCol = (g_pubgEspSkelColorMode == 0)
                ? ds_imgui_team_color(p.teamId, p.isAI, p.isKnocked)
                : (p.isKnocked ? colKnocked : colWhite);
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
                dl->AddCircle(ImVec2(hcx, hcy), r, sCol, 14, thick);
            }
        }

        // 4. Health Style 0: Vertical Bar on Left Side of Enemy (VN Prime Screenshot 2)
        bool showHp = (g_pubgEspHealth && p.healthMax > 0.0f && p.health >= 0.0f);
        float hpRatio = showHp ? (p.health / fmaxf(p.healthMax, 1.0f)) : 1.0f;
        if (hpRatio < 0.0f) hpRatio = 0.0f;
        if (hpRatio > 1.0f) hpRatio = 1.0f;
        ImU32 hpCol = p.isKnocked ? colHpRed : (hpRatio > 0.6f ? colHpGreen : (hpRatio > 0.3f ? colHpYellow : colHpRed));

        if (showHp && g_pubgEspHealthStyle == 0) {
            const float barW = 3.0f;
            const float barX = p.screenX - 6.0f;
            const float barTop = topY;
            const float barBot = bottomY;
            const float barH = fmaxf(barBot - barTop, 8.0f);
            dl->AddRectFilled(ImVec2(barX - 1.0f, barTop - 1.0f),
                              ImVec2(barX + barW + 1.0f, barTop + barH + 1.0f), colHpBg, 0.0f);
            float fillH = barH * hpRatio;
            if (fillH > 0.5f) {
                dl->AddRectFilled(ImVec2(barX, barTop + (barH - fillH)),
                                  ImVec2(barX + barW, barTop + barH), hpCol, 0.0f);
            }
        }

        // 5. Below-Feet Info Stack (VN Prime style: Cyan Name -> Green "HP: xxx" -> White "12m")
        float infoY = bottomY + 3.0f;
        bool haveNick = (p.name[0] != '\0' && strncmp(p.name, "Unknown", 7) != 0);
        bool isBot = p.isAI || (haveNick && (strstr(p.name, "ModelTarget") != nullptr ||
                                             strstr(p.name, "Target") != nullptr ||
                                             strstr(p.name, "AI") != nullptr ||
                                             strstr(p.name, "Bot") != nullptr ||
                                             strstr(p.name, "bot") != nullptr));
        if (g_pubgEspName) {
            char nameBuf[96] = {0};
            const char *baseName = isBot ? "Bot" : (haveNick ? p.name : (g_pubgLanguage == 1 ? "Enemy" : "Dich"));
            int tId = (p.teamId > 0 && p.teamId <= 99) ? p.teamId : (int)(p.playerKey % 89 + 10);
            if (!isBot && g_pubgEspFlag && p.nation[0] != '\0' && g_pubgEspTeam) {
                snprintf(nameBuf, sizeof(nameBuf), "[%d] [%s] %s", tId, p.nation, baseName);
            } else if (!isBot && g_pubgEspFlag && p.nation[0] != '\0') {
                snprintf(nameBuf, sizeof(nameBuf), "[%s] %s", p.nation, baseName);
            } else if (!isBot && g_pubgEspTeam) {
                snprintf(nameBuf, sizeof(nameBuf), "[%d] %s", tId, baseName);
            } else {
                snprintf(nameBuf, sizeof(nameBuf), "%s", baseName);
            }
            ds_imgui_text_centered(dl, font, 11.5f, centerX, infoY, p.isKnocked ? colKnocked : colName, nameBuf);
            infoY += 12.5f;
        }

        // Health Style 1: Text ("HP: 100") below Name (VN Prime Screenshot 1)
        if (showHp && g_pubgEspHealthStyle == 1) {
            char hpBuf[32];
            snprintf(hpBuf, sizeof(hpBuf), "HP: %.0f", p.health);
            ds_imgui_text_centered(dl, font, 11.0f, centerX, infoY, hpCol, hpBuf);
            infoY += 12.0f;
        }

        if (g_pubgEspDist) {
            char distBuf[24];
            snprintf(distBuf, sizeof(distBuf), "%.0fm", p.distanceMeters);
            ds_imgui_text_centered(dl, font, 11.0f, centerX, infoY, colWhite, distBuf);
        }
    }

    if (g_pubgEspRadar && count > 0) {
        ds_imgui_draw_minimap_radar(dl, width, height, players, count);
    }

    // Top-Center Enemy Counter (VN Prime style: sleek dark pill with crisp white text)
    if (g_pubgEspEnemyNumber && ds_pubg_has_render_source() && (totalEnemies + totalBots > 0)) {
        char topBuf[64];
        int totalAround = totalEnemies + totalBots;
        if (g_pubgLanguage == 1) {
            snprintf(topBuf, sizeof(topBuf), "Total enemies around: %d", totalAround);
        } else {
            snprintf(topBuf, sizeof(topBuf), "Tong so dich xung quanh: %d", totalAround);
        }
        ImVec2 tsz = font->CalcTextSizeA(12.5f, FLT_MAX, 0.0f, topBuf);
        float px = cx - tsz.x * 0.5f - 12.0f;
        float py = 18.0f;
        dl->AddRectFilled(ImVec2(px, py), ImVec2(px + tsz.x + 24.0f, py + tsz.y + 8.0f),
                          IM_COL32(16, 16, 16, 205), 5.0f);
        dl->AddRect(ImVec2(px, py), ImVec2(px + tsz.x + 24.0f, py + tsz.y + 8.0f),
                    IM_COL32(95, 95, 95, 160), 5.0f, 0, 1.0f);
        ds_imgui_text_centered(dl, font, 12.5f, cx, py + 4.0f, colWhite, topBuf);
    }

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

                dl->AddCircleFilled(ImVec2(g.screenX, g.screenY), 7.0f, gCol, 14);
                dl->AddCircle(ImVec2(g.screenX, g.screenY), 7.0f, IM_COL32(255, 255, 255, 230), 14, 1.2f);
                char gBuf[40];
                snprintf(gBuf, sizeof(gBuf), "%s %.0fM", tag, g.distanceMeters);
                ds_imgui_text_centered(dl, font, 10.0f, g.screenX, g.screenY - 20.0f, gCol, gBuf);
            }
        }
    }
}

#pragma mark - Background-Safe Dear ImGui Menu View (On-Demand Soft Renderer)

static bool ds_imgui_toggle_pref(const char *label, BOOL *flag, NSString *key) {
    bool v = (*flag != NO);
    if (ImGui::Checkbox(label, &v)) {
        *flag = v ? YES : NO;
        [NSUserDefaults.standardUserDefaults setBool:*flag forKey:key];
        return true;
    }
    return false;
}

@interface DSImGuiMenuView : UIView
@property (nonatomic, assign) BOOL expanded;
- (void)syncFrameToSuperview;
- (void)renderMenuNow;
- (void)refreshStatusIfExpanded;
- (void)shutdownImGui;
@end

static void ds_imgui_color_preview_row(const char *label, float labelW, int r, int g, int b, int a) {
    ImGui::AlignTextToFramePadding();
    ImGui::TextUnformatted(label);
    ImGui::SameLine(labelW);
    float avail = ImGui::GetContentRegionAvail().x;
    float swatchW = 20.0f;
    float gap = 4.0f;
    float boxW = fmaxf((avail - swatchW - gap * 4.0f) * 0.25f, 36.0f);
    char buf[16];
    ImGui::PushStyleColor(ImGuiCol_Button, ImVec4(0.25f, 0.25f, 0.25f, 0.96f));
    ImGui::PushStyleColor(ImGuiCol_ButtonHovered, ImVec4(0.25f, 0.25f, 0.25f, 0.96f));
    ImGui::PushStyleColor(ImGuiCol_ButtonActive, ImVec4(0.25f, 0.25f, 0.25f, 0.96f));
    snprintf(buf, sizeof(buf), "R:%d", r); ImGui::Button(buf, ImVec2(boxW, 20.0f)); ImGui::SameLine(0.0f, gap);
    snprintf(buf, sizeof(buf), "G:%d", g); ImGui::Button(buf, ImVec2(boxW, 20.0f)); ImGui::SameLine(0.0f, gap);
    snprintf(buf, sizeof(buf), "B:%d", b); ImGui::Button(buf, ImVec2(boxW, 20.0f)); ImGui::SameLine(0.0f, gap);
    snprintf(buf, sizeof(buf), "A:%d", a); ImGui::Button(buf, ImVec2(boxW, 20.0f)); ImGui::SameLine(0.0f, gap);
    ImGui::PopStyleColor(3);
    ImVec4 sw((float)r / 255.0f, (float)g / 255.0f, (float)b / 255.0f, (float)a / 255.0f);
    ImGui::ColorButton("##Swatch", sw, ImGuiColorEditFlags_NoTooltip | ImGuiColorEditFlags_NoDragDrop, ImVec2(swatchW, 20.0f));
}

@implementation DSImGuiMenuView {
    DSImGuiSoftCanvas _imgui;
    int _activeTab;
    int _espSubTab;
    int _espVisualSubTab;
    CGPoint _pillOrigin;
    BOOL _pillOriginSet;
    CGPoint _panelOrigin;
    BOOL _panelOriginSet;
    CGPoint _touchStartInSuper;
    CGPoint _originAtDragStart;
    BOOL _draggingView;
    BOOL _dragTitleBar;
    double _lastStatusRenderAt;
}

static const CGFloat kDSPillW = 118.0;
static const CGFloat kDSPillH = 36.0;

- (instancetype)initWithFrame:(CGRect)frame {
    (void)frame;
    self = [super initWithFrame:CGRectMake(14.0, 52.0, kDSPillW, kDSPillH)];
    if (self) {
        self.opaque = NO;
        self.backgroundColor = UIColor.clearColor;
        self.userInteractionEnabled = YES;
        self.multipleTouchEnabled = NO;
        _pillOrigin = CGPointMake(14.0, 52.0);
        _pillOriginSet = YES;
        _activeTab = 1; // Default to ESP tab
        _espSubTab = 0;
        _espVisualSubTab = 0;
        ds_imgui_load_pubg_defaults_once();
        _imgui.init(2.0f, 12.0f);
        [self renderMenuNow];
    }
    return self;
}

- (void)syncFrameToSuperview {
    CGRect sb = self.superview ? self.superview.bounds : UIScreen.mainScreen.bounds;
    if (CGRectGetWidth(sb) < 1.0 || CGRectGetHeight(sb) < 1.0) return;

    CGRect target;
    if (_expanded) {
        CGFloat w = MIN(620.0, CGRectGetWidth(sb) - 32.0);
        CGFloat h = MIN(350.0, CGRectGetHeight(sb) - 26.0);
        if (!_panelOriginSet) {
            _panelOrigin = CGPointMake((CGRectGetWidth(sb) - w) * 0.5,
                                       (CGRectGetHeight(sb) - h) * 0.5);
            _panelOriginSet = YES;
        }
        _panelOrigin.x = MAX(8.0, MIN(_panelOrigin.x, CGRectGetWidth(sb) - w - 8.0));
        _panelOrigin.y = MAX(6.0, MIN(_panelOrigin.y, CGRectGetHeight(sb) - h - 6.0));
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
    }
    [self renderMenuNow];
}

- (void)setExpanded:(BOOL)expanded {
    if (_expanded != expanded) {
        _expanded = expanded;
        g_hostedMenuExpanded = expanded;
        [self syncFrameToSuperview];
    }
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)event;
    UITouch *t = [touches anyObject];
    if (!t) return;
    CGPoint pt = [t locationInView:self];
    _touchStartInSuper = self.superview ? [t locationInView:self.superview] : pt;
    _originAtDragStart = _expanded ? _panelOrigin : _pillOrigin;
    _draggingView = NO;
    _dragTitleBar = (_expanded && pt.y <= 24.0 && pt.x < CGRectGetWidth(self.bounds) - 34.0);

    if (!_expanded || _dragTitleBar) {
        return;
    }
    if (!_imgui.ctx) return;
    ImGui::SetCurrentContext(_imgui.ctx);
    ImGuiIO &io = ImGui::GetIO();
    io.AddMouseSourceEvent(ImGuiMouseSource_TouchScreen);
    io.AddMousePosEvent((float)pt.x, (float)pt.y);
    [self renderMenuNow]; // Hover pre-frame so ImGui v1.93 registers press on first tap
    io.AddMouseButtonEvent(0, true);
    [self renderMenuNow];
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
        }
        if (_draggingView) {
            if (_expanded) {
                _panelOrigin = CGPointMake(_originAtDragStart.x + dx, _originAtDragStart.y + dy);
            } else {
                _pillOrigin = CGPointMake(_originAtDragStart.x + dx, _originAtDragStart.y + dy);
            }
            [self syncFrameToSuperview];
        }
        return;
    }

    if (!_imgui.ctx) return;
    CGPoint pt = [t locationInView:self];
    ImGui::SetCurrentContext(_imgui.ctx);
    ImGuiIO &io = ImGui::GetIO();
    io.AddMousePosEvent((float)pt.x, (float)pt.y);
    [self renderMenuNow];
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)event;
    UITouch *t = [touches anyObject];
    CGPoint pt = t ? [t locationInView:self] : CGPointMake(-100.0, -100.0);
    BOOL wasDragging = _draggingView;
    BOOL wasTitleBar = _dragTitleBar;
    _draggingView = NO;
    _dragTitleBar = NO;

    if (!_expanded) {
        if (!wasDragging) {
            self.expanded = YES;
        }
        return;
    }
    if (wasDragging || wasTitleBar) {
        return;
    }
    if (!_imgui.ctx) return;
    ImGui::SetCurrentContext(_imgui.ctx);
    ImGuiIO &io = ImGui::GetIO();
    io.AddMousePosEvent((float)pt.x, (float)pt.y);
    io.AddMouseButtonEvent(0, false);
    [self renderMenuNow];
    io.AddMousePosEvent(-FLT_MAX, -FLT_MAX);
    [self renderMenuNow];
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self touchesEnded:touches withEvent:event];
}

- (void)refreshStatusIfExpanded {
    if (!_expanded || self.hidden || self.window.hidden) return;
    double now = CACurrentMediaTime();
    if (now - _lastStatusRenderAt < 0.35) return;
    _lastStatusRenderAt = now;
    [self renderMenuNow];
}

- (void)shutdownImGui {
    _imgui.destroy();
    self.layer.contents = nil;
}

- (void)renderMenuNow {
    if (self.hidden) return;
    CGSize bsz = self.bounds.size;
    if (bsz.width < 4.0 || bsz.height < 4.0) return;
    if (!_imgui.ctx && !_imgui.init(2.0f, 12.0f)) return;

    _imgui.beginFrame((float)bsz.width, (float)bsz.height);

    BOOL shouldCollapse = NO;
    if (!_expanded) {
        ImGui::SetNextWindowPos(ImVec2(0.0f, 0.0f), ImGuiCond_Always);
        ImGui::SetNextWindowSize(ImVec2((float)bsz.width, (float)bsz.height), ImGuiCond_Always);
        ImGui::SetNextWindowBgAlpha(0.88f);
        ImGui::PushStyleVar(ImGuiStyleVar_WindowPadding, ImVec2(4.0f, 4.0f));
        ImGui::PushStyleVar(ImGuiStyleVar_WindowRounding, 6.0f);
        ImGuiWindowFlags pillFlags = ImGuiWindowFlags_NoTitleBar | ImGuiWindowFlags_NoResize |
                                     ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoSavedSettings |
                                     ImGuiWindowFlags_NoScrollbar | ImGuiWindowFlags_NoCollapse;
        if (ImGui::Begin("##DSFloatingPill", nullptr, pillFlags)) {
            ImGui::Button("DarkPubg", ImVec2((float)bsz.width - 8.0f, (float)bsz.height - 8.0f));
        }
        ImGui::End();
        ImGui::PopStyleVar(2);
    } else {
        ImGui::SetNextWindowPos(ImVec2(0.0f, 0.0f), ImGuiCond_Always);
        ImGui::SetNextWindowSize(ImVec2((float)bsz.width, (float)bsz.height), ImGuiCond_Always);

        bool openFlag = true;
        ImGuiWindowFlags menuFlags = ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoResize |
                                     ImGuiWindowFlags_NoCollapse | ImGuiWindowFlags_NoSavedSettings |
                                     ImGuiWindowFlags_NoScrollbar;
        if (ImGui::Begin("VN Prime 4.2.0 - DarkPubg iOS", &openFlag, menuFlags)) {
            const bool en = (g_pubgLanguage == 1);

            // Top 5-tab navigation bar (VN Prime style)
            const float availW = ImGui::GetContentRegionAvail().x;
            const float tabGap = 5.0f;
            const float tabW = (availW - tabGap * 4.0f) / 5.0f;
            const char *tabLabels[5] = {
                "Mainpage",
                "ESP",
                "Aimbot",
                "Memory",
                "Settings"
            };
            ImGui::PushStyleVar(ImGuiStyleVar_FrameRounding, 3.0f);
            for (int ti = 0; ti < 5; ti++) {
                if (ti > 0) ImGui::SameLine(0.0f, tabGap);
                bool active = (_activeTab == ti);
                ImGui::PushStyleColor(ImGuiCol_Button,
                                      active ? ImVec4(0.46f, 0.46f, 0.46f, 0.98f)
                                             : ImVec4(0.18f, 0.18f, 0.18f, 0.95f));
                ImGui::PushStyleColor(ImGuiCol_ButtonHovered,
                                      active ? ImVec4(0.52f, 0.52f, 0.52f, 1.00f)
                                             : ImVec4(0.28f, 0.28f, 0.28f, 0.98f));
                if (ImGui::Button(tabLabels[ti], ImVec2(tabW, 22.0f))) {
                    _activeTab = ti;
                }
                ImGui::PopStyleColor(2);
            }
            ImGui::PopStyleVar();

            if (ImGui::BeginChild("##DSPrimeBody", ImVec2(0.0f, 0.0f), true)) {
                char dbgBuf[128] = {};
                ds_pubg_copy_debug_status(dbgBuf, sizeof(dbgBuf));

                if (_activeTab == 0) {
                    int te = 0, tb = 0;
                    ds_pubg_get_total_counts(&te, &tb);
                    ImGui::Text("Target: %s   |   Match: %s   |   Around: %dP / %dB",
                                ds_pubg_has_render_source() ? "Attached" : "Waiting",
                                ds_pubg_has_active_match() ? "In Match" : "Not in match",
                                te, tb);
                    ImGui::Separator();
                    if (ImGui::BeginChild("##DSMainLog", ImVec2(0.0f, -24.0f), true)) {
                        ImGui::TextColored(ImVec4(1.00f, 0.92f, 0.25f, 1.00f), "System");
                        ImGui::TextWrapped("Welcome to DarkPubg iOS (Dear ImGui %s SoftCG).", IMGUI_VERSION);
                        ImGui::TextColored(ImVec4(0.65f, 0.65f, 0.65f, 1.00f), "%s", dbgBuf);
                    }
                    ImGui::EndChild();
                    ImGui::TextColored(ImVec4(0.60f, 0.60f, 0.60f, 1.00f), "%s", dbgBuf);
                } else if (_activeTab == 1) {
                    const float bodyW = ImGui::GetContentRegionAvail().x;
                    const float leftW = floorf(bodyW * 0.36f);

                    // Left Column: VN Prime Vietnamese/English Checklist
                    if (ImGui::BeginChild("##DSEspLeft", ImVec2(leftW, 0.0f), true)) {
                        bool espOn = ds_hosted_esp_enabled();
                        if (ImGui::Checkbox(en ? "Enable ESP" : "Bật ESP", &espOn)) {
                            ds_hosted_esp_set_enabled(espOn);
                        }
                        ds_imgui_toggle_pref(en ? "Show name enemy" : "Hiện tên địch", &g_pubgEspName, @"pubg_name");
                        ds_imgui_toggle_pref(en ? "Show skeleton enemy" : "Vẽ xương địch", &g_pubgEspSkeleton, @"pubg_skeleton");
                        ds_imgui_toggle_pref(en ? "Show line" : "Vẽ đường thẳng", &g_pubgEspLine, @"pubg_line");
                        ds_imgui_toggle_pref(en ? "Show distance enemy" : "Hiện khoảng cách địch", &g_pubgEspDist, @"pubg_dist");
                        ds_imgui_toggle_pref(en ? "Show health" : "Hiện máu địch", &g_pubgEspHealth, @"pubg_health");
                        ds_imgui_toggle_pref(en ? "Show box" : "Vẽ hộp", &g_pubgEspBox, @"pubg_box");
                        ds_imgui_toggle_pref(en ? "Show item in box" : "Hiện item trong hòm", &g_pubgEspCrate, @"pubg_crate");
                        ds_imgui_toggle_pref(en ? "Show vehicles" : "Hiện phương tiện", &g_pubgEspVehicle, @"pubg_vehicle");
                        ds_imgui_toggle_pref(en ? "Show total enemy" : "Hiện số địch xung quanh", &g_pubgEspEnemyNumber, @"pubg_enemy_num");
                        ds_imgui_toggle_pref(en ? "Show bomb alerts" : "Hiện bom và redzone", &g_pubgEspGrenade, @"pubg_grenade");
                        ds_imgui_toggle_pref(en ? "Show radar" : "Hiện radar", &g_pubgEspRadar, @"pubg_radar");
                        ds_imgui_toggle_pref(en ? "Show back arrow" : "Mũi tên sau lưng", &g_pubgEspArrow, @"pubg_arrow");
                    }
                    ImGui::EndChild();

                    ImGui::SameLine(0.0f, 6.0f);

                    // Right Column: Seamless flat sub-tabs + Dropdown combos matching VN Prime 1:1
                    if (ImGui::BeginChild("##DSEspRight", ImVec2(0.0f, 0.0f), true)) {
                        const char *subTabs[4] = {
                            en ? "Visual ESP" : "Cấu hình chung",
                            en ? "Grenade" : "Bom nổ",
                            en ? "Vehicles" : "Phương tiện",
                            en ? "Items" : "Vật phẩm"
                        };
                        ImGui::PushStyleVar(ImGuiStyleVar_FrameRounding, 2.0f);
                        for (int si = 0; si < 4; si++) {
                            if (si > 0) ImGui::SameLine(0.0f, 3.0f);
                            bool sAct = (_espSubTab == si);
                            ImGui::PushStyleColor(ImGuiCol_Button,
                                                  sAct ? ImVec4(0.28f, 0.28f, 0.28f, 1.00f)
                                                       : ImVec4(0.11f, 0.11f, 0.11f, 0.90f));
                            if (ImGui::Button(subTabs[si], ImVec2(0.0f, 20.0f))) {
                                _espSubTab = si;
                            }
                            ImGui::PopStyleColor();
                        }
                        ImGui::Separator();

                        if (_espSubTab == 0) {
                            const char *visTabs[5] = {
                                en ? "Name" : "Tên",
                                en ? "Skeleton" : "Xương",
                                en ? "Distance" : "Khoảng cách",
                                en ? "Health" : "Máu",
                                en ? "Radar" : "Radar"
                            };
                            for (int vi = 0; vi < 5; vi++) {
                                if (vi > 0) ImGui::SameLine(0.0f, 3.0f);
                                bool vAct = (_espVisualSubTab == vi);
                                ImGui::PushStyleColor(ImGuiCol_Button,
                                                      vAct ? ImVec4(0.28f, 0.28f, 0.28f, 1.00f)
                                                           : ImVec4(0.10f, 0.10f, 0.10f, 0.85f));
                                if (ImGui::Button(visTabs[vi], ImVec2(0.0f, 19.0f))) {
                                    _espVisualSubTab = vi;
                                }
                                ImGui::PopStyleColor();
                            }
                            ImGui::Separator();

                            const float labelW = 92.0f;
                            const float ctrlW = fmaxf(ImGui::GetContentRegionAvail().x - labelW - 6.0f, 80.0f);

                            if (_espVisualSubTab == 0) {
                                ds_imgui_toggle_pref(en ? "Show nation enemy" : "Hiện quốc gia địch", &g_pubgEspFlag, @"pubg_flag");
                                ds_imgui_toggle_pref(en ? "Show ID enemy" : "Hiện số team địch", &g_pubgEspTeam, @"pubg_team");
                                ds_imgui_color_preview_row(en ? "Text color" : "Màu sắc chữ", labelW, 50, 195, 255, 255);
                                ds_imgui_color_preview_row(en ? "Border color" : "Màu viền", labelW, 0, 0, 0, 255);
                                ImGui::AlignTextToFramePadding();
                                ImGui::TextUnformatted(en ? "Max dist" : "Khoảng cách");
                                ImGui::SameLine(labelW);
                                ImGui::SetNextItemWidth(ctrlW);
                                if (ImGui::SliderFloat("##MaxDist", &g_dspubgMaxDistance, 50.0f, 500.0f, "%.0fm")) {
                                    [NSUserDefaults.standardUserDefaults setFloat:g_dspubgMaxDistance forKey:@"pubg_zoom_dist"];
                                }
                            } else if (_espVisualSubTab == 1) {
                                // VN Prime Skeleton sub-tab: Dropdown "Chế độ màu" + Slider "Độ dày"
                                const char *skelModes[2] = {
                                    en ? "By team" : "Theo team",
                                    en ? "Solid white" : "Màu trắng"
                                };
                                ImGui::AlignTextToFramePadding();
                                ImGui::TextUnformatted(en ? "Color mode" : "Chế độ màu");
                                ImGui::SameLine(labelW);
                                ImGui::SetNextItemWidth(ctrlW);
                                if (ImGui::BeginCombo("##SkelColorMode", skelModes[g_pubgEspSkelColorMode == 1 ? 1 : 0])) {
                                    for (int m = 0; m < 2; m++) {
                                        bool sel = (g_pubgEspSkelColorMode == m);
                                        if (ImGui::Selectable(skelModes[m], sel)) {
                                            g_pubgEspSkelColorMode = m;
                                            [NSUserDefaults.standardUserDefaults setInteger:m forKey:@"pubg_skel_color_mode"];
                                        }
                                        if (sel) ImGui::SetItemDefaultFocus();
                                    }
                                    ImGui::EndCombo();
                                }
                                ImGui::AlignTextToFramePadding();
                                ImGui::TextUnformatted(en ? "Thickness" : "Độ dày");
                                ImGui::SameLine(labelW);
                                ImGui::SetNextItemWidth(ctrlW);
                                if (ImGui::SliderFloat("##SkelThick", &g_pubgEspThickness, 0.8f, 3.5f, "%.3f")) {
                                    [NSUserDefaults.standardUserDefaults setFloat:g_pubgEspThickness forKey:@"pubg_thickness"];
                                }
                            } else if (_espVisualSubTab == 2) {
                                ds_imgui_toggle_pref(en ? "Show distance enemy" : "Hiện khoảng cách địch", &g_pubgEspDist, @"pubg_dist");
                                ImGui::AlignTextToFramePadding();
                                ImGui::TextUnformatted(en ? "ESP dist" : "Tầm xa");
                                ImGui::SameLine(labelW);
                                ImGui::SetNextItemWidth(ctrlW);
                                if (ImGui::SliderFloat("##DistMax", &g_dspubgMaxDistance, 50.0f, 500.0f, "%.0fm")) {
                                    [NSUserDefaults.standardUserDefaults setFloat:g_dspubgMaxDistance forKey:@"pubg_zoom_dist"];
                                }
                            } else if (_espVisualSubTab == 3) {
                                // VN Prime Health sub-tab: Dropdown "Loại hiển thị" (Thanh dọc / Dạng chữ)
                                const char *hpModes[2] = {
                                    en ? "Vertical bar" : "Thanh dọc",
                                    en ? "Text (HP: 100)" : "Dạng chữ"
                                };
                                ImGui::AlignTextToFramePadding();
                                ImGui::TextUnformatted(en ? "Display type" : "Loại hiển thị");
                                ImGui::SameLine(labelW);
                                ImGui::SetNextItemWidth(ctrlW);
                                if (ImGui::BeginCombo("##HpStyleCombo", hpModes[g_pubgEspHealthStyle == 1 ? 1 : 0])) {
                                    for (int m = 0; m < 2; m++) {
                                        bool sel = (g_pubgEspHealthStyle == m);
                                        if (ImGui::Selectable(hpModes[m], sel)) {
                                            g_pubgEspHealthStyle = m;
                                            [NSUserDefaults.standardUserDefaults setInteger:m forKey:@"pubg_health_style"];
                                        }
                                        if (sel) ImGui::SetItemDefaultFocus();
                                    }
                                    ImGui::EndCombo();
                                }
                                ds_imgui_color_preview_row(en ? "Text color" : "Màu sắc chữ", labelW, 0, 255, 70, 255);
                                ds_imgui_toggle_pref(en ? "Show health" : "Hiện máu địch", &g_pubgEspHealth, @"pubg_health");
                            } else {
                                ds_imgui_toggle_pref(en ? "Show mini radar" : "Hiện radar", &g_pubgEspRadar, @"pubg_radar");
                                ds_imgui_toggle_pref(en ? "Show back arrow" : "Mũi tên sau lưng", &g_pubgEspArrow, @"pubg_arrow");
                                ds_imgui_toggle_pref(en ? "Show total enemy" : "Hiện số địch xung quanh", &g_pubgEspEnemyNumber, @"pubg_enemy_num");
                            }

                            ImGui::Spacing();
                            ImGui::Separator();
                            ImGui::TextColored(ImVec4(0.60f, 0.78f, 0.96f, 1.00f), "%s", dbgBuf);
                        } else if (_espSubTab == 1) {
                            ds_imgui_toggle_pref(en ? "Show bomb alerts" : "Hiện bom và vùng nổ", &g_pubgEspGrenade, @"pubg_grenade");
                        } else if (_espSubTab == 2) {
                            ds_imgui_toggle_pref(en ? "Show vehicles" : "Hiện phương tiện", &g_pubgEspVehicle, @"pubg_vehicle");
                            ds_imgui_toggle_pref(en ? "Vehicle HP" : "Máu xe", &g_pubgEspVehicleHp, @"pubg_vehicle_hp");
                            ds_imgui_toggle_pref(en ? "Vehicle fuel" : "Xăng xe", &g_pubgEspVehicleFuel, @"pubg_vehicle_fuel");
                        } else {
                            if (ImGui::BeginTable("##DSItemsGrid", 2, ImGuiTableFlags_SizingStretchSame)) {
                                ImGui::TableNextColumn();
                                ds_imgui_toggle_pref(en ? "Loot Crates" : "Hòm xác / Thính", &g_pubgEspCrate, @"pubg_crate");
                                ImGui::TableNextColumn();
                                ds_imgui_toggle_pref("Flare Gun", &g_pubgEspFlareGun, @"pubg_flaregun");

                                ImGui::TableNextColumn();
                                ds_imgui_toggle_pref(en ? "Scopes" : "Ống ngắm", &g_pubgEspScope, @"pubg_scope");
                                ImGui::TableNextColumn();
                                ds_imgui_toggle_pref(en ? "Meds / Boost" : "Máu / Nước", &g_pubgEspDrug, @"pubg_drug");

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
                                ImGui::TableNextColumn();
                                ds_imgui_toggle_pref(en ? "Ammo" : "Đạn", &g_pubgEspAmmo, @"pubg_ammo");
                                ImGui::EndTable();
                            }
                            ImGui::Spacing();
                            if (ImGui::SliderFloat(en ? "Item dist" : "Tầm vật phẩm", &g_pubgItemMaxDistance, 30.0f, 300.0f, "%.0fm")) {
                                [NSUserDefaults.standardUserDefaults setFloat:g_pubgItemMaxDistance forKey:@"pubg_item_dist"];
                            }
                        }
                        ImGui::PopStyleVar();
                    }
                    ImGui::EndChild();
                } else if (_activeTab == 2) {
                    const float bodyW = ImGui::GetContentRegionAvail().x;
                    if (ImGui::BeginChild("##DSAimLeft", ImVec2(floorf(bodyW * 0.34f), 0.0f), true)) {
                        ImGui::TextColored(ImVec4(1.00f, 0.92f, 0.25f, 1.00f), "Read-Only External HUD");
                        ImGui::TextWrapped("Aimbot is disabled in external read-only mode.");
                    }
                    ImGui::EndChild();
                    ImGui::SameLine(0.0f, 6.0f);
                    if (ImGui::BeginChild("##DSAimRight", ImVec2(0.0f, 0.0f), true)) {
                        ImGui::TextUnformatted("Aimbot");
                        ImGui::Separator();
                        ImGui::TextColored(ImVec4(0.65f, 0.65f, 0.65f, 1.00f),
                                           "Only ESP / Visual features are active.");
                    }
                    ImGui::EndChild();
                } else if (_activeTab == 3) {
                    const float bodyW = ImGui::GetContentRegionAvail().x;
                    if (ImGui::BeginChild("##DSMemLeft", ImVec2(floorf(bodyW * 0.36f), 0.0f), true)) {
                        ImGui::TextColored(ImVec4(1.00f, 0.92f, 0.25f, 1.00f), "** External Read-Only **");
                    }
                    ImGui::EndChild();
                    ImGui::SameLine(0.0f, 6.0f);
                    if (ImGui::BeginChild("##DSMemRight", ImVec2(0.0f, 0.0f), true)) {
                        ImGui::TextColored(ImVec4(0.75f, 0.75f, 0.75f, 1.00f), "Live Reader State:");
                        ImGui::TextWrapped("%s", dbgBuf);
                    }
                    ImGui::EndChild();
                } else {
                    const float bodyW = ImGui::GetContentRegionAvail().x;
                    const float halfW = floorf((bodyW - 6.0f) * 0.54f);

                    if (ImGui::BeginChild("##DSSetLeft", ImVec2(halfW, 128.0f), true)) {
                        bool espOn = ds_hosted_esp_enabled();
                        if (ImGui::Checkbox(en ? "Enable ESP overlay" : "Bật lớp phủ ESP", &espOn)) {
                            ds_hosted_esp_set_enabled(espOn);
                        }
                        if (ImGui::SliderFloat(en ? "ESP Dist" : "Tầm ESP", &g_dspubgMaxDistance, 50.0f, 500.0f, "%.0fm")) {
                            [NSUserDefaults.standardUserDefaults setFloat:g_dspubgMaxDistance forKey:@"pubg_zoom_dist"];
                        }
                        const float btnW = (ImGui::GetContentRegionAvail().x - 6.0f) * 0.5f;
                        if (ImGui::Button(en ? "Save menu" : "Lưu menu", ImVec2(btnW, 22.0f))) {
                            [NSUserDefaults.standardUserDefaults synchronize];
                        }
                        ImGui::SameLine(0.0f, 6.0f);
                        if (ImGui::Button(en ? "Reset menu" : "Mặc định", ImVec2(btnW, 22.0f))) {
                            ds_imgui_reset_all_pubg_settings();
                        }
                        ImGui::TextColored(ImVec4(0.75f, 0.75f, 0.75f, 1.00f), "DarkPubg iOS SoftCG ImGui");
                    }
                    ImGui::EndChild();

                    ImGui::SameLine(0.0f, 6.0f);

                    if (ImGui::BeginChild("##DSSetRight", ImVec2(0.0f, 128.0f), true)) {
                        ImVec2 av = ImGui::GetContentRegionAvail();
                        if (ImGui::Button(en ? "Hide menu" : "Ẩn menu", ImVec2(av.x, av.y))) {
                            shouldCollapse = YES;
                        }
                    }
                    ImGui::EndChild();

                    ImGui::Spacing();
                    const char *langs[2] = { "Tiếng Việt", "English" };
                    ImGui::SetNextItemWidth(ImGui::GetContentRegionAvail().x);
                    if (ImGui::BeginCombo("##LangCombo", langs[g_pubgLanguage == 1 ? 1 : 0])) {
                        for (int li = 0; li < 2; li++) {
                            bool sel = (g_pubgLanguage == li);
                            if (ImGui::Selectable(langs[li], sel)) {
                                g_pubgLanguage = li;
                                [NSUserDefaults.standardUserDefaults setInteger:li forKey:@"pubg_language"];
                            }
                            if (sel) ImGui::SetItemDefaultFocus();
                        }
                        ImGui::EndCombo();
                    }
                    ImGui::Spacing();
                    ImGui::TextColored(ImVec4(0.60f, 0.78f, 0.96f, 1.00f), "%s", dbgBuf);
                }
            }
            ImGui::EndChild();
        }
        ImGui::End();
        if (!openFlag) {
            shouldCollapse = YES;
        }
    }

    _imgui.endFrameToLayer(self.layer);
    if (shouldCollapse) {
        self.expanded = NO;
    }
}

@end
