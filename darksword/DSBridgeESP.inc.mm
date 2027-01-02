// DSBridgeESP.inc.mm — shared-page kernel memory reader + AOV hosted overlay.
// Included by DSBridge.mm.
//
// Hạ tầng dùng chung (Fl0rkFF style): vm region cache, shared-page cache qua
// vmmapremotepage, read/write helpers, Mach-O main-image identity. Reader AOV
// nằm ở DSBridgeLienQuan.inc.mm; file này giữ hosted overlay và render loop.

static BOOL ds_debug_user_address(uint64_t address) {
    return address >= 0x100000000ULL && address < 0x300000000000ULL;
}

typedef struct {
    uint64_t start;
    uint64_t end;
    uint64_t entryAddress;
} DSDebugVMRegion;

enum class DSDebugShmemOwner : uint8_t {
    None = 0,
    PUBG = 1,
};

// Mapper ownership is confined to ds_bridge_queue.
static DSDebugShmemOwner g_debugShmemOwner = DSDebugShmemOwner::None;
static pid_t g_debugShmemPid = 0;
static uint64_t g_debugShmemOwnerVmMap = 0;

static bool ds_debug_shmem_target_matches(DSDebugShmemOwner owner, pid_t pid,
                                          uint64_t vmMap) {
    return owner != DSDebugShmemOwner::None &&
           g_debugShmemOwner == owner && g_debugShmemPid == pid && pid > 0 &&
           g_debugShmemOwnerVmMap == vmMap && vmMap != 0;
}

static std::vector<DSDebugVMRegion> g_debugVMRegions;
static uint64_t g_debugVMRegionsMap = 0;
static pid_t g_debugVMRegionsPid = 0;
static CFAbsoluteTime g_debugVMRegionsBuiltAt = 0;
static CFAbsoluteTime g_debugVMRegionsLastForcedAt = 0;
static uint32_t g_debugVMRegionEntryCount = 0;
// The vector above is swapped in from a background rebuild queue; every access
// goes through this lock. Generation rejects rebuild results that were started
// before a flush/reset (their entries belong to a dead topology).
static os_unfair_lock g_debugVMRegionsLock = OS_UNFAIR_LOCK_INIT;
static uint64_t g_debugVMRegionsGeneration = 0;
static BOOL g_debugVMRegionsRebuildQueued = NO;

static void ds_debug_vm_regions_reset(void) {
    os_unfair_lock_lock(&g_debugVMRegionsLock);
    g_debugVMRegions.clear();
    g_debugVMRegionsMap = 0;
    g_debugVMRegionsPid = 0;
    g_debugVMRegionsBuiltAt = 0;
    g_debugVMRegionsLastForcedAt = 0;
    g_debugVMRegionEntryCount = 0;
    g_debugVMRegionsGeneration++;
    os_unfair_lock_unlock(&g_debugVMRegionsLock);
}

// Walk the target vm_map entry list into a fresh vector. Runs WITHOUT the
// regions lock so a background queue can absorb the multi-millisecond
// kernel-read burst while the ESP reader keeps using the last good index.
// ds_kread* is mutex-serialized per primitive call, so the reader only ever
// waits one call, never the whole walk.
static BOOL ds_debug_vm_regions_walk(uint64_t vmMap,
                                     std::vector<DSDebugVMRegion> *out,
                                     uint32_t *outEntryCount) {
    if (!vmMap || !off_vm_map_hdr || !off_vm_map_header_links_next ||
        !off_vm_map_header_nentries || !off_vm_map_entry_links_next) {
        return NO;
    }
    std::vector<DSDebugVMRegion> regions;
    uint32_t nentries = 0;
    @try {
        uint64_t header = vmMap + off_vm_map_hdr;
        nentries = ds_kread32(header + off_vm_map_header_nentries);
        uint64_t entry = ds_kreadptr(header + off_vm_map_header_links_next);
        // Long-running game sessions can exceed 9,000 entries after loading
        // gameplay assets. Keep enough headroom to cover the active heap.
        uint32_t limit = MIN(nentries, (uint32_t)16384);
        regions.reserve(limit);
        for (uint32_t index = 0; ds_isvalid(entry) && index < limit; index++) {
            uint64_t range[2] = {0, 0};
            ds_kreadbuf(entry + 0x10, range, sizeof(range));
            if (range[1] > range[0] && ds_debug_user_address(range[0]) &&
                ds_debug_user_address(range[1] - 1)) {
                regions.push_back({range[0], range[1], entry});
            }
            uint64_t next = ds_kreadptr(entry + off_vm_map_entry_links_next);
            if (!ds_isvalid(next) || next == entry) break;
            entry = next;
        }
    } @catch (__unused NSException *exception) {
        return NO;
    }
    if (regions.empty()) return NO;
    out->swap(regions);
    if (outEntryCount) *outEntryCount = nentries;
    return YES;
}

// Synchronous build — attach path only (once per target lifetime), where a
// one-time stall is acceptable and the reader has nothing to show yet anyway.
static BOOL ds_debug_vm_regions_rebuild(uint64_t vmMap, pid_t pid, BOOL forced) {
    (void)forced;
    std::vector<DSDebugVMRegion> regions;
    uint32_t nentries = 0;
    if (!ds_debug_vm_regions_walk(vmMap, &regions, &nentries)) return NO;
    os_unfair_lock_lock(&g_debugVMRegionsLock);
    g_debugVMRegions.swap(regions);
    g_debugVMRegionsMap = vmMap;
    g_debugVMRegionsPid = pid;
    g_debugVMRegionsBuiltAt = CFAbsoluteTimeGetCurrent();
    g_debugVMRegionEntryCount = nentries;
    g_debugVMRegionsGeneration++;
    os_unfair_lock_unlock(&g_debugVMRegionsLock);
    return YES;
}

static dispatch_queue_t ds_debug_regions_queue(void) {
    static dispatch_queue_t queue = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        queue = dispatch_queue_create("com.darkspeed.aov.vmregions",
                                      DISPATCH_QUEUE_SERIAL);
    });
    return queue;
}

// Hot-path policy: NEVER walk the target vm_map on the reader queue. A large
// map walk can freeze the serial reader for tens-to-hundreds of milliseconds
// when the game maps a fresh region mid-match. A miss fails the current read
// and refreshes the index asynchronously here.
static void ds_debug_vm_regions_request_async(uint64_t vmMap, pid_t pid) {
    if (!vmMap || !pid) return;
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    os_unfair_lock_lock(&g_debugVMRegionsLock);
    if (g_debugVMRegionsRebuildQueued ||
        now - g_debugVMRegionsLastForcedAt < 1.0) {
        os_unfair_lock_unlock(&g_debugVMRegionsLock);
        return;
    }
    g_debugVMRegionsRebuildQueued = YES;
    g_debugVMRegionsLastForcedAt = now;
    uint64_t generation = g_debugVMRegionsGeneration;
    os_unfair_lock_unlock(&g_debugVMRegionsLock);

    dispatch_async(ds_debug_regions_queue(), ^{
        std::vector<DSDebugVMRegion> regions;
        uint32_t nentries = 0;
        BOOL ok = ds_debug_vm_regions_walk(vmMap, &regions, &nentries);
        os_unfair_lock_lock(&g_debugVMRegionsLock);
        g_debugVMRegionsRebuildQueued = NO;
        if (ok && generation == g_debugVMRegionsGeneration) {
            g_debugVMRegions.swap(regions);
            g_debugVMRegionsMap = vmMap;
            g_debugVMRegionsPid = pid;
            g_debugVMRegionsBuiltAt = CFAbsoluteTimeGetCurrent();
            g_debugVMRegionEntryCount = nentries;
            g_debugVMRegionsGeneration++;
        }
        os_unfair_lock_unlock(&g_debugVMRegionsLock);
    });
}

// The vm_map walk preserves address order. Binary search keeps a page miss
// from scanning thousands of regions while holding the shared lock.
static int ds_debug_vm_region_index_locked(uint64_t address, uint64_t endAddress) {
    size_t low = 0;
    size_t high = g_debugVMRegions.size();
    while (low < high) {
        size_t mid = low + (high - low) / 2;
        if (g_debugVMRegions[mid].end <= address) low = mid + 1;
        else high = mid;
    }
    if (low >= g_debugVMRegions.size()) return -1;
    const DSDebugVMRegion &region = g_debugVMRegions[low];
    return address >= region.start && endAddress < region.end ? (int)low : -1;
}

static BOOL ds_debug_vm_regions_contains(uint64_t address, uint64_t endAddress) {
    os_unfair_lock_lock(&g_debugVMRegionsLock);
    BOOL found = ds_debug_vm_region_index_locked(address, endAddress) >= 0;
    os_unfair_lock_unlock(&g_debugVMRegionsLock);
    return found;
}

static uint64_t ds_debug_vm_region_entry(uint64_t address, uint64_t endAddress) {
    os_unfair_lock_lock(&g_debugVMRegionsLock);
    int index = ds_debug_vm_region_index_locked(address, endAddress);
    uint64_t entryAddress = index >= 0 ? g_debugVMRegions[(size_t)index].entryAddress : 0;
    os_unfair_lock_unlock(&g_debugVMRegionsLock);
    return entryAddress;
}

static BOOL ds_debug_address_mapped(uint64_t vmMap, uint64_t address, size_t length) {
    if (!vmMap || length == 0 || !ds_debug_user_address(address)) return NO;
    uint64_t endAddress = address + (uint64_t)length - 1ULL;
    if (endAddress < address || !ds_debug_user_address(endAddress)) return NO;
    if (!off_vm_map_hdr || !off_vm_map_header_links_next ||
        !off_vm_map_header_nentries || !off_vm_map_entry_links_next) {
        return YES;
    }

    // Index lookup only. Any miss (stale target or genuinely new region) defers
    // to a background rebuild and fails this frame — the reader must never eat
    // a vm_map walk mid-match.
    BOOL stale;
    os_unfair_lock_lock(&g_debugVMRegionsLock);
    stale = g_debugVMRegionsMap != vmMap ||
            g_debugVMRegionsPid != g_debugShmemPid;
    os_unfair_lock_unlock(&g_debugVMRegionsLock);
    if (stale) {
        ds_debug_vm_regions_request_async(vmMap, g_debugShmemPid);
        return NO;
    }
    if (ds_debug_vm_regions_contains(address, endAddress)) return YES;
    ds_debug_vm_regions_request_async(vmMap, g_debugShmemPid);
    return NO;
}

static void ds_debug_release_shmem(struct vmshmem shmem) {
    // Intentionally leak everything: deallocating the named entry makes the
    // kernel tear down a vm_map_entry we crafted to point at the target's
    // vm_object. If the target already died, that teardown dereferences a
    // freed object → kernel panic (this was the quit-game panic). The leaked
    // port + pinned object cost a few KB each and vanish on reboot.
    (void)shmem;
}

// Release path for when the target process is VERIFIED alive: the crafted
// vm_map_entry teardown then references a live vm_object, which is exactly
// the normal named-entry teardown path — safe. Use this to keep the pinned
// page/port footprint from growing forever across matches and toggles.
static void ds_debug_release_shmem_live(struct vmshmem shmem) {
    if (shmem.localAddress) {
        mach_vm_deallocate(mach_task_self_, shmem.localAddress, PAGE_SIZE);
    }
    if (shmem.port) {
        mach_port_deallocate(mach_task_self_, (mach_port_t)shmem.port);
    }
}

// Kernel proc address of the cached AOV target, set by the attach path.
// Lets the alive check read one word instead of walking the whole allproc
// list (hundreds of KRW round trips) on every flush.
static uint64_t g_debugShmemProc = 0;

// Userspace liveness probe with NO kernel reads. This gate is mandatory
// before any kread of a cached proc address: a cached proc points into the
// proc_task zone, and after the target exits zalloc GC can return the whole
// page to the VM under memory pressure. Reading it then faults inside the
// ICMPv6 copy path -> kernel data abort (panic log: "Zone: proc_task,
// use-after-free"). kill(pid, 0) never dereferences our cached pointer.
static BOOL ds_pid_alive_userspace(pid_t pid) {
    if (pid <= 0) return NO;
    return (kill(pid, 0) == 0 || errno == EPERM) ? YES : NO;
}

// True only when the cached target still resolves to a live proc. The pid
// must be alive in userspace first; only then is one kread of p_pid at the
// cached proc address allowed. A reused slot yields a mismatched pid. Falls
// back to the full walk only when no proc address is cached.
static BOOL ds_debug_target_alive(void) {
    pid_t pid = g_debugShmemPid;
    if (!pid || !ds_is_ready()) return NO;
    if (!ds_pid_alive_userspace(pid)) return NO;
    @try {
        if (ds_isvalid(g_debugShmemProc) && off_proc_p_pid) {
            return ds_kread32(g_debugShmemProc + off_proc_p_pid) == (uint32_t)pid ? YES : NO;
        }
        uint64_t proc = procbypid(pid);
        return ds_isvalid(proc) ? YES : NO;
    } @catch (__unused NSException *exception) {
        return NO;
    }
}

// Fl0rkFF-style shared-page cache. vmmapremotepage() performs kernel WRITES
// (vm_object refcount++, crafted zone element) on every call; hundreds of
// those per second while the target mutates its vm_map corrupt kernel zone
// memory and panic the device a few minutes later. Map each page at most once
// per target topology generation; per-tick reads then become plain local
// memcpy. Keep enough mappings for a complete match working set so active
// pages do not churn through repeated evict+remap cycles.
#define DS_DEBUG_SHMEM_SLOTS 2048
static struct {
    uint64_t vmMap;
    uint64_t pageAddress;
    struct vmshmem shmem;
    uint64_t tick;
} g_debugShmemCache[DS_DEBUG_SHMEM_SLOTS];
static uint64_t g_debugShmemTick = 0;
static int g_debugShmemCount = 0;
static std::unordered_map<uint64_t, int> g_debugShmemIndex;

static void ds_debug_shmem_flush_ex(BOOL targetAlive) {
    // Clear every published span even when the dead target's mappings must be
    // leaked. A leaked local address is still the wrong process generation.
    for (int index = 0; index < DS_DEBUG_SHMEM_SLOTS; index++) {
        if (g_debugShmemCache[index].shmem.used) {
            if (targetAlive) {
                ds_debug_release_shmem_live(g_debugShmemCache[index].shmem);
            } else {
                ds_debug_release_shmem(g_debugShmemCache[index].shmem);
            }
        }
        g_debugShmemCache[index].vmMap = 0;
        g_debugShmemCache[index].pageAddress = 0;
        g_debugShmemCache[index].shmem = (struct vmshmem){0};
        g_debugShmemCache[index].tick = 0;
    }
    g_debugShmemTick = 0;
    g_debugShmemOwner = DSDebugShmemOwner::None;
    g_debugShmemPid = 0;
    g_debugShmemOwnerVmMap = 0;
    g_debugShmemProc = 0;
    g_debugShmemCount = 0;
    g_debugShmemIndex.clear();
    ds_debug_vm_regions_reset();
}

// Claiming a different backend/process invalidates every mapping and live span
// from the previous owner. Callers rebuild the VM-region index after a claim.
static bool ds_debug_shmem_claim_target(DSDebugShmemOwner owner, pid_t pid,
                                        uint64_t proc, uint64_t vmMap) {
    if (owner == DSDebugShmemOwner::None || pid <= 0 ||
        !ds_isvalid(proc) || !ds_isvalid(vmMap)) {
        return false;
    }
    if (ds_debug_shmem_target_matches(owner, pid, vmMap)) {
        g_debugShmemProc = proc;
        return true;
    }

    BOOL previousTargetAlive = ds_debug_target_alive();
    ds_debug_shmem_flush_ex(previousTargetAlive);
    g_debugShmemOwner = owner;
    g_debugShmemPid = pid;
    g_debugShmemOwnerVmMap = vmMap;
    g_debugShmemProc = proc;
    return true;
}

static uint64_t ds_debug_map_page(uint64_t vmMap, uint64_t pageAddress) {
    if (!ds_isvalid(vmMap) || !ds_debug_user_address(pageAddress)) return 0;
    if (g_debugShmemOwner == DSDebugShmemOwner::None ||
        g_debugShmemOwnerVmMap != vmMap || !g_debugShmemPid) return 0;

    if (g_debugShmemIndex.bucket_count() < DS_DEBUG_SHMEM_SLOTS) {
        g_debugShmemIndex.reserve(DS_DEBUG_SHMEM_SLOTS);
    }
    g_debugShmemTick++;
    auto cached = g_debugShmemIndex.find(pageAddress);
    if (cached != g_debugShmemIndex.end()) {
        int index = cached->second;
        if (index >= 0 && index < g_debugShmemCount &&
            g_debugShmemCache[index].shmem.used &&
            g_debugShmemCache[index].vmMap == vmMap &&
            g_debugShmemCache[index].pageAddress == pageAddress) {
            g_debugShmemCache[index].tick = g_debugShmemTick;
            return g_debugShmemCache[index].shmem.localAddress;
        }
        g_debugShmemIndex.erase(cached);
    }

    // One-time per page: the mapping check plus the vm_object craft. The walk
    // and the kernel writes must not race a dying target — the reader proves
    // the pid at the start of every tick; never map without a live target.
    if (!g_debugShmemPid) return 0;
    if (!ds_debug_address_mapped(vmMap, pageAddress, PAGE_SIZE)) return 0;
    uint64_t entryAddress = ds_debug_vm_region_entry(
        pageAddress, pageAddress + (uint64_t)PAGE_SIZE - 1ULL);
    if (!entryAddress) return 0;

    int slot = -1;
    BOOL appendedSlot = NO;
    if (g_debugShmemCount < DS_DEBUG_SHMEM_SLOTS) {
        slot = g_debugShmemCount++;
        appendedSlot = YES;
    } else {
        uint64_t oldestTick = UINT64_MAX;
        for (int index = 0; index < g_debugShmemCount; index++) {
            if (!g_debugShmemCache[index].shmem.used) {
                slot = index;
                break;
            }
            if (g_debugShmemCache[index].tick <= oldestTick) {
                oldestTick = g_debugShmemCache[index].tick;
                slot = index;
            }
        }
    }
    if (slot < 0) return 0;

    // Use the entry captured by the region-index pass. Calling the legacy
    // vmmapremotepage() here would walk up to 9,000 kernel entries again for
    // every newly observed pawn/mesh/bone page.
    struct vmshmem shmem = {0};
    @try {
        shmem = vmmapremotepagefromentry(entryAddress, pageAddress);
    } @catch (__unused NSException *exception) {
        shmem = (struct vmshmem){0};
    }
    if (!shmem.used || !shmem.localAddress) {
        // The target may have mutated its vm_map after the index was built.
        // Refresh the index in the background rather than re-walking it here
        // on the reader queue; this page maps on a later frame once it lands.
        ds_debug_vm_regions_request_async(vmMap, g_debugShmemPid);
    }
    if (!shmem.used || !shmem.localAddress) {
        if (appendedSlot) g_debugShmemCount--;
        ds_debug_release_shmem(shmem);
        return 0;
    }
    if (g_debugShmemCache[slot].shmem.used) {
        auto indexed = g_debugShmemIndex.find(g_debugShmemCache[slot].pageAddress);
        if (indexed != g_debugShmemIndex.end() && indexed->second == slot) {
            g_debugShmemIndex.erase(indexed);
        }
        // Mid-match churn: the target is alive (attach validated this tick),
        // so actually release the mapping instead of leaking it. Without this,
        // every eviction past 1024 pages pins another vm_object + wired page
        // forever, and the footprint only stops growing at a jetsam/panic.
        ds_debug_release_shmem_live(g_debugShmemCache[slot].shmem);
    }
    g_debugShmemCache[slot].vmMap = vmMap;
    g_debugShmemCache[slot].pageAddress = pageAddress;
    g_debugShmemCache[slot].shmem = shmem;
    g_debugShmemCache[slot].tick = g_debugShmemTick;
    g_debugShmemIndex[pageAddress] = slot;
    return shmem.localAddress;
}

static BOOL ds_debug_read_bytes(uint64_t vmMap, uint64_t address, void *buffer, size_t length) {
    if (!vmMap || !address || !buffer || length == 0) return NO;

    @try {
    uint8_t *dst = (uint8_t *)buffer;
    uint64_t current = address;
    size_t remaining = length;
    const uint64_t pageSize = (uint64_t)PAGE_SIZE;
    const uint64_t pageMask = pageSize - 1ULL;

    while (remaining > 0) {
        if (!ds_debug_user_address(current)) return NO;

        uint64_t pageAddress = current & ~pageMask;
        uint64_t pageOffset = current & pageMask;
        size_t copySize = (size_t)MIN((uint64_t)remaining, pageSize - pageOffset);

        // Cached page mapping: no per-read vm_map walk, no kernel writes.
        uint64_t localPage = ds_debug_map_page(vmMap, pageAddress);
        if (!localPage) return NO;

        memcpy(dst, (const void *)(uintptr_t)(localPage + pageOffset), copySize);

        dst += copySize;
        current += copySize;
        remaining -= copySize;
    }

    return YES;
    } @catch (__unused NSException *exception) {
        return NO;
    }
}


#pragma mark - Floating camera menu (hosted in SpringBoard, DarkSpeed pattern)

static void ds_hosted_pubg_hide_all(void);

static NSString * const kDSHostedEspEnabledKey = @"pubg_esp_enabled";
static const double kDSHostedMenuLevel = 10000020.0;

// ESP defaults to on (the overlay always rendered before the switch existed).
static std::atomic<bool> g_hostedEspEnabled(true);
static dispatch_once_t g_hostedEspDefaultsOnce;

static bool ds_hosted_esp_enabled(void) {
    dispatch_once(&g_hostedEspDefaultsOnce, ^{
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        id stored = [defaults objectForKey:kDSHostedEspEnabledKey];
        if (stored) {
            g_hostedEspEnabled.store([defaults boolForKey:kDSHostedEspEnabledKey],
                                     std::memory_order_release);
        }
    });
    return g_hostedEspEnabled.load(std::memory_order_acquire);
}

static void ds_hosted_esp_set_enabled(bool enabled) {
    (void)ds_hosted_esp_enabled();
    g_hostedEspEnabled.store(enabled, std::memory_order_release);
    [NSUserDefaults.standardUserDefaults setBool:enabled
                                          forKey:kDSHostedEspEnabledKey];
    if (enabled) return;
    void (^hideEsp)(void) = ^{
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        ds_hosted_pubg_hide_all();
        [CATransaction commit];
    };
    if (NSThread.isMainThread) {
        hideEsp();
    } else {
        dispatch_async(dispatch_get_main_queue(), hideEsp);
    }
}

// Interactive sibling of DSESPHostedWindow: touchable, still system/secure so
// SpringBoard can host it above the game.
@interface DSESPMenuWindow : UIWindow
@end

@class DSImGuiMenuView;

@interface DSESPMenuViewController : UIViewController
- (void)dsSetExpanded:(BOOL)expanded;
- (void)dsApplyOrientation;
- (void)dsApplyOrientation:(UIInterfaceOrientation)orientation duration:(NSTimeInterval)duration;
- (DSImGuiMenuView *)imguiMenuView;
- (void)dsRenderImGuiMenuFrame;
- (void)dsShutdownImGui;
- (void)dsUpdatePubgLanguage;
- (void)dsUpdateRadarWithPlayers:(const DSPUBGProjectedPlayer *)players count:(int)count;
@end

static UIWindow *g_hostedMenuWindow = nil;
static DSESPMenuViewController *g_hostedMenuViewController = nil;
static uint64_t g_hostedMenuRemoteController = 0;
static unsigned g_hostedMenuContextId = 0;
static BOOL g_hostedMenuExpanded = NO;
static int g_hostedMenuLastOrientation = 0;
static CFAbsoluteTime g_hostedMenuLastSetupTryAt = 0;
static CFAbsoluteTime g_hostedMenuLastRegisterTryAt = 0;

#include "DSBridgeImGui.inc.mm"

static CGRect ds_hosted_menu_frame(void) {
    // Full screen; hit testing checks live ImGui window rects, everything else
    // falls through to the game.
    return UIScreen.mainScreen.bounds;
}

static void ds_hosted_menu_set_expanded(BOOL expanded);

@implementation DSESPMenuWindow
+ (BOOL)_isSystemWindow { return YES; }
- (BOOL)_isWindowServerHostingManaged { return NO; }
- (BOOL)_ignoresHitTest { return NO; }
- (BOOL)_isSecure { return YES; }
- (BOOL)_shouldCreateContextAsSecure { return YES; }
- (BOOL)keepContextInBackground { return YES; }
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    (void)event;
    if (!g_hostedMenuViewController) return nil;
    DSImGuiMenuView *mv = [g_hostedMenuViewController imguiMenuView];
    if (!mv || mv.hidden) return nil;
    CGPoint ptInMenu = [self convertPoint:point toView:mv];
    if (CGRectContainsPoint(CGRectInset(mv.toggleHitRect, -10.0, -10.0), ptInMenu)) {
        return mv;
    }
    if (g_hostedMenuExpanded && !CGRectIsEmpty(mv.panelHitRect) &&
        CGRectContainsPoint(CGRectInset(mv.panelHitRect, -4.0, -4.0), ptInMenu)) {
        return mv;
    }
    return nil;
}
@end

@implementation DSESPMenuViewController {
    UIView *_contentView;
    DSImGuiMenuView *_menuView;
    int _appliedOrientation;
    BOOL _hasAppliedOrientation;
    CGRect _appliedWindowBounds;
}

- (void)loadView {
    if (@available(iOS 13.0, *)) {
        self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    }
    self.view = [[UIView alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.view.opaque = NO;
    self.view.backgroundColor = UIColor.clearColor;

    _contentView = [[UIView alloc] initWithFrame:self.view.bounds];
    _contentView.opaque = NO;
    _contentView.backgroundColor = UIColor.clearColor;
    [self.view addSubview:_contentView];

    _menuView = [[DSImGuiMenuView alloc] initWithFrame:_contentView.bounds];
    _menuView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [_contentView addSubview:_menuView];

    [self dsApplyOrientation];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self dsApplyOrientation];
}

- (BOOL)prefersStatusBarHidden { return YES; }

- (DSImGuiMenuView *)imguiMenuView {
    return _menuView;
}

- (void)dsSetExpanded:(BOOL)expanded {
    if (_menuView) {
        _menuView.expanded = expanded;
    }
}

- (void)dsRenderImGuiMenuFrame {
    if (_menuView) {
        [_menuView renderMenuFrame];
    }
}

- (void)dsShutdownImGui {
    if (_menuView) {
        [_menuView shutdownImGui];
    }
}

- (void)dsUpdateRadarWithPlayers:(const DSPUBGProjectedPlayer *)players count:(int)count {
    (void)players;
    (void)count;
}

- (void)dsApplyOrientation {
    [self dsApplyOrientation:ds_active_orientation() duration:0.0];
}

- (void)dsApplyOrientation:(UIInterfaceOrientation)targetOrientation duration:(NSTimeInterval)duration {
    if (!_contentView) return;
    CGRect windowBounds = self.view.bounds;
    if (CGRectIsEmpty(windowBounds)) {
        windowBounds = UIScreen.mainScreen.bounds;
    }
    int orientation = (int)targetOrientation;
    if (orientation == (int)UIInterfaceOrientationUnknown) {
        orientation = (int)ds_active_orientation();
    }
    if (_hasAppliedOrientation && _appliedOrientation == orientation &&
        CGRectEqualToRect(_appliedWindowBounds, windowBounds)) return;
    _hasAppliedOrientation = YES;
    _appliedOrientation = orientation;
    _appliedWindowBounds = windowBounds;
    g_hostedMenuLastOrientation = orientation;

    void (^layoutBlock)(void) = ^{
        _contentView.center = CGPointMake(CGRectGetWidth(windowBounds) * 0.5, CGRectGetHeight(windowBounds) * 0.5);
        if (UIInterfaceOrientationIsLandscape((UIInterfaceOrientation)orientation)) {
            _contentView.bounds = CGRectMake(0, 0, CGRectGetHeight(windowBounds), CGRectGetWidth(windowBounds));
            double angle = (orientation == UIInterfaceOrientationLandscapeLeft) ? -M_PI_2 : M_PI_2;
            _contentView.transform = CGAffineTransformMakeRotation(angle);
        } else {
            _contentView.bounds = windowBounds;
            _contentView.transform = CGAffineTransformIdentity;
        }
        if (_menuView) {
            _menuView.frame = _contentView.bounds;
        }
    };

    if (duration > 0.001) {
        [UIView animateWithDuration:duration
                              delay:0.0
                            options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionCurveEaseInOut
                         animations:layoutBlock
                         completion:nil];
    } else {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        layoutBlock();
        [CATransaction commit];
    }
}

- (void)dsUpdatePubgLanguage {
}

@end

static void ds_hosted_menu_set_expanded(BOOL expanded) {
    g_hostedMenuExpanded = expanded;
    if (!g_hostedMenuWindow) return;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    CGRect windowFrame = ds_hosted_menu_frame();
    if (!CGRectEqualToRect(g_hostedMenuWindow.frame, windowFrame))
        g_hostedMenuWindow.frame = windowFrame;
    UIView *rootView = g_hostedMenuWindow.rootViewController.view;
    if (!CGRectEqualToRect(rootView.frame, g_hostedMenuWindow.bounds))
        rootView.frame = g_hostedMenuWindow.bounds;
    [g_hostedMenuViewController dsSetExpanded:expanded];
    [g_hostedMenuViewController dsApplyOrientation];
    [CATransaction commit];
}

static void ds_hosted_menu_register(unsigned contextId) {
    RemoteCall *process = g_springBoard;
    if (!process || !process.trojanMem || !contextId) return;
    if (g_hostedMenuRemoteController) return;
    uint64_t hostClass = ds_remote_class(process, "SBSAccessibilityWindowHostingController");
    if (!hostClass) return;
    uint64_t host = remote_msg(process, hostClass, ds_remote_sel(process, "alloc"), 0, 0, 0, 0);
    if (!host || !ds_remote_invoke_noarg_on_main(process, host, "init")) return;
    uint32_t cid = contextId;
    double level = kDSHostedMenuLevel;
    DSRemoteArgument args[2] = {
        { &cid, sizeof(cid) },
        { &level, sizeof(level) },
    };
    if (ds_remote_invoke_on_main(process, host,
                                 ds_remote_sel(process, "registerWindowWithContextID:atLevel:"),
                                 args, 2)) {
        g_hostedMenuRemoteController = host;
    }
}



// Main thread, all local UIKit. Returns the window's render-server context id.
static unsigned ds_hosted_menu_setup_on_main(void) {
    if (g_hostedMenuWindow) {
        g_hostedMenuWindow.hidden = NO;
        return g_hostedMenuContextId;
    }

    DSESPMenuWindow *window = [[DSESPMenuWindow alloc] initWithFrame:ds_hosted_menu_frame()];
    window.backgroundColor = UIColor.clearColor;
    window.windowLevel = kDSHostedMenuLevel;
    if (@available(iOS 13.0, *)) {
        window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    }
    DSESPMenuViewController *rootVC = [[DSESPMenuViewController alloc] init];
    window.rootViewController = rootVC;
    window.hidden = NO;
    [window makeKeyAndVisible];

    unsigned contextId = ((unsigned (*)(id, SEL))objc_msgSend)(window, NSSelectorFromString(@"_contextId"));
    if (!contextId) {
        window.hidden = YES;
        return 0;
    }

    g_hostedMenuWindow = window;
    g_hostedMenuViewController = rootVC;
    g_hostedMenuContextId = contextId;
    ds_hosted_menu_set_expanded(g_hostedMenuExpanded);



    return contextId;
}

static void ds_hosted_menu_ensure(void) {
    if (g_hostedMenuWindow) {
        if (g_hostedMenuContextId && !g_hostedMenuRemoteController) {
            CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
            if (now - g_hostedMenuLastRegisterTryAt >= 2.0) {
                g_hostedMenuLastRegisterTryAt = now;
                ds_hosted_menu_register(g_hostedMenuContextId);
            }
        }
        return;
    }

    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    if (now - g_hostedMenuLastSetupTryAt < 2.0) return;
    g_hostedMenuLastSetupTryAt = now;
    dispatch_async(dispatch_get_main_queue(), ^{
        unsigned contextId = ds_hosted_menu_setup_on_main();
        if (contextId) {
            dispatch_async(ds_bridge_queue(), ^{
                ds_hosted_menu_register(contextId);
            });
        }
    });
}

#pragma mark - Mach-O main image identity

static BOOL ds_debug_macho_main_identity(uint64_t vmMap, uint64_t base) {
    struct mach_header_64 header = {};
    if (!ds_debug_read_bytes(vmMap, base, &header, sizeof(header)) ||
        header.magic != MH_MAGIC_64 || header.ncmds == 0 ||
        header.ncmds > 1024 || header.sizeofcmds == 0 ||
        header.sizeofcmds > (64U * 1024U)) {
        return NO;
    }

    std::vector<uint8_t> commands(header.sizeofcmds);
    if (!ds_debug_read_bytes(vmMap, base + sizeof(header),
                             commands.data(), commands.size())) {
        return NO;
    }

    size_t cursor = 0;
    for (uint32_t index = 0; index < header.ncmds; index++) {
        if (cursor + sizeof(struct load_command) > commands.size()) return NO;
        const struct load_command *command =
            (const struct load_command *)(commands.data() + cursor);
        if (command->cmdsize < sizeof(struct load_command) ||
            cursor + command->cmdsize > commands.size()) {
            return NO;
        }
        cursor += command->cmdsize;
    }
    return header.filetype == MH_EXECUTE;
}

static uint64_t ds_debug_find_main_image_base(uint64_t vmMap) {
    // Snapshot region starts under the lock; the identity probes below read
    // target memory and would deadlock on the (non-recursive) regions lock.
    std::vector<uint64_t> starts;
    os_unfair_lock_lock(&g_debugVMRegionsLock);
    for (const DSDebugVMRegion &region : g_debugVMRegions) {
        starts.push_back(region.start);
    }
    os_unfair_lock_unlock(&g_debugVMRegionsLock);
    for (uint64_t start : starts) {
        if (ds_debug_macho_main_identity(vmMap, start)) return start;
    }
    return 0;
}

#pragma mark - Hosted overlay window (registration performed inside SpringBoard)

// The window must be a real UIWindow with these overrides
// (sources/HUDMainWindow.mm — TrollSpeed's proven pattern).
@interface DSESPHostedWindow : UIWindow
@end

@implementation DSESPHostedWindow
+ (BOOL)_isSystemWindow { return YES; }
- (BOOL)_isWindowServerHostingManaged { return NO; }
- (BOOL)_ignoresHitTest { return YES; }
- (BOOL)_isSecure { return YES; }
- (BOOL)_shouldCreateContextAsSecure { return YES; }
// Keep the render-server context alive when our app backgrounds.
- (BOOL)keepContextInBackground { return YES; }
@end

@interface DSESPHostedViewController : UIViewController
@end

@implementation DSESPHostedViewController
- (void)loadView {
    self.view = [[UIView alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.view.userInteractionEnabled = NO;
    self.view.opaque = NO;
    self.view.backgroundColor = UIColor.clearColor;
}
- (BOOL)prefersStatusBarHidden { return YES; }
@end

typedef struct {
    uint64_t generation;
    BOOL pubgRenderSourceReady;
} DSHostedRenderSnapshot;

static os_unfair_lock g_hostedSnapshotLock = OS_UNFAIR_LOCK_INIT;
static DSHostedRenderSnapshot g_hostedSnapshots[2] = {};
static int g_hostedPublishedSnapshot = -1;
static uint64_t g_hostedSnapshotGeneration = 0;
static uint64_t g_hostedConsumedGeneration = 0;
static BOOL g_hostedFallbackApplyQueued = NO;
static uint64_t g_hostedFallbackToken = 0;
static std::atomic<double> g_hostedLastDisplayLinkTick(0.0);
static std::atomic<uint32_t> g_hostedMaximumFrameRate(60);
static std::atomic<uint64_t> g_hostedDisplayPulse(0);
// Accessed only by ds_bridge_queue. UINT64_MAX permits the initial setup tick
// before CADisplayLink has delivered its first pulse.
static uint64_t g_hostedConsumedDisplayPulse = UINT64_MAX;
static std::atomic<bool> g_hostedLayerReady(false);
static CADisplayLink *g_hostedDisplayLink = nil;
static CGFloat g_hostedPortraitNotchHeight = 0.0;


static void ds_hosted_consume_render_snapshot(bool fallback,
                                              double timestamp,
                                              double targetTimestamp,
                                              double startedAt);
static void ds_hosted_overlay_frame(void);

static std::atomic<bool> g_hostedPubgFramePending(false);

static void ds_hosted_schedule_frame_tick(void) {
    if (!g_hostedPubgFramePending.exchange(true, std::memory_order_acq_rel)) {
        dispatch_async(ds_bridge_queue(), ^{
            @autoreleasepool {
                ds_hosted_overlay_frame();
            }
            g_hostedPubgFramePending.store(false, std::memory_order_release);
        });
    }
}

static void ds_hosted_configure_display_link(CADisplayLink *displayLink) {
    if (!displayLink) return;
    NSInteger maximum = MAX((NSInteger)UIScreen.mainScreen.maximumFramesPerSecond,
                            (NSInteger)60);
    // Cap ESP compositor updates to 60 Hz so ProMotion devices do not burn
    // double CPU/backboardd bandwidth and get throttled/killed in background.
    NSInteger targetFPS = MIN(maximum, (NSInteger)60);
    g_hostedMaximumFrameRate.store((uint32_t)targetFPS,
                                   std::memory_order_release);
    displayLink.preferredFramesPerSecond = targetFPS;
    if (@available(iOS 15.0, *)) {
        displayLink.preferredFrameRateRange =
            CAFrameRateRangeMake(60.0, (float)targetFPS, (float)targetFPS);
    }
}

@interface DSHostedDisplayLinkDriver : NSObject
- (void)displayLinkDidFire:(CADisplayLink *)displayLink;
@end

@implementation DSHostedDisplayLinkDriver
- (void)displayLinkDidFire:(CADisplayLink *)displayLink {
    double startedAt = CACurrentMediaTime();
    g_hostedDisplayPulse.fetch_add(1, std::memory_order_release);
    g_hostedLastDisplayLinkTick.store(startedAt, std::memory_order_relaxed);
    ds_hosted_consume_render_snapshot(false, displayLink.timestamp,
                                      displayLink.targetTimestamp, startedAt);
    if (g_hostedMenuViewController) {
        [g_hostedMenuViewController dsRenderImGuiMenuFrame];
    }
    g_hostedLastDisplayLinkTick.store(CACurrentMediaTime(),
                                      std::memory_order_relaxed);

    ds_hosted_schedule_frame_tick();
}
@end

static DSHostedDisplayLinkDriver *g_hostedDisplayLinkDriver = nil;

static void ds_hosted_apply_orientation(UIInterfaceOrientation orientation, double duration = 0.0) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{
            ds_hosted_apply_orientation(orientation, duration);
        });
        return;
    }

    // 1. ESP Overlay Layer
    if (g_hostedLayer && (int)orientation != g_hostedLastOrientation) {
        g_hostedLastOrientation = (int)orientation;
        CGRect windowBounds = g_hostedWindow.bounds;
        [CATransaction begin];
        if (duration > 0.001) {
            [CATransaction setAnimationDuration:duration];
        } else {
            [CATransaction setDisableActions:YES];
        }
        if (UIInterfaceOrientationIsLandscape(orientation)) {
            g_hostedLayer.bounds = CGRectMake(0, 0, windowBounds.size.height,
                                              windowBounds.size.width);
            g_hostedLayer.position = CGPointMake(windowBounds.size.width * 0.5,
                                                 windowBounds.size.height * 0.5);
            double angle = orientation == UIInterfaceOrientationLandscapeLeft
                ? -M_PI_2 : M_PI_2;
            g_hostedLayer.affineTransform = CGAffineTransformMakeRotation(angle);
        } else {
            g_hostedLayer.bounds = windowBounds;
            g_hostedLayer.position = CGPointMake(windowBounds.size.width * 0.5,
                                                 windowBounds.size.height * 0.5);
            g_hostedLayer.affineTransform = CGAffineTransformIdentity;
        }
        [CATransaction commit];
    }

    // 2. Floating Menu View Controller
    if (g_hostedMenuViewController) {
        [g_hostedMenuViewController dsApplyOrientation:orientation duration:duration];
    }
}

#pragma mark - PUBG ESP render (Metal + Dear ImGui)

static DSMetalCanvasView *g_hostedESPMetalView = nil;
static DSImGuiMetalState g_hostedESPImGui;

static void ds_hosted_pubg_hide_all(void) {
    if (g_hostedESPMetalView) {
        g_hostedESPImGui.clearTransparent(g_hostedESPMetalView.metalLayer);
    }
}

static void ds_hosted_apply_pubg(void) {
    @try {
        if (!g_hostedLayer || !g_hostedESPMetalView) return;
        if (!ds_hosted_esp_enabled()) {
            ds_hosted_pubg_hide_all();
            return;
        }
        UIInterfaceOrientation orientation = ds_active_orientation();
        if (!UIInterfaceOrientationIsLandscape(orientation)) {
            if (ds_pubg_has_render_source()) {
                orientation = UIInterfaceOrientationLandscapeRight;
            } else {
                ds_hosted_pubg_hide_all();
                return;
            }
        }

        DSPUBGProjectedPlayer players[kDSPUBGMaxPlayers] = {};
        uint64_t epoch = 0;
        int count = ds_pubg_copy_projected_players(players, &epoch);
        if (count < 0) return;
        if (count > kDSPUBGMaxPlayers) count = kDSPUBGMaxPlayers;

        int totalEnemies = 0;
        int totalBots = 0;
        ds_pubg_get_total_counts(&totalEnemies, &totalBots);

        DSPUBGProjectedItem items[kDSPUBGMaxItems];
        uint64_t itemEpoch = 0;
        int itemCount = ds_pubg_copy_projected_items(items, &itemEpoch);
        if (itemCount < 0) itemCount = 0;
        if (itemCount > kDSPUBGMaxItems) itemCount = kDSPUBGMaxItems;

        DSPUBGProjectedGrenade grenades[kDSPUBGMaxGrenades];
        uint64_t grenadeEpoch = 0;
        int grenadeCount = ds_pubg_copy_projected_grenades(grenades, &grenadeEpoch);
        if (grenadeCount < 0) grenadeCount = 0;
        if (grenadeCount > kDSPUBGMaxGrenades) grenadeCount = kDSPUBGMaxGrenades;

        if (count == 0 && itemCount == 0 && grenadeCount == 0 && (totalEnemies + totalBots) <= 0) {
            ds_hosted_pubg_hide_all();
            return;
        }

        const float width = (float)CGRectGetWidth(g_hostedLayer.bounds);
        const float height = (float)CGRectGetHeight(g_hostedLayer.bounds);
        if (width < 1.0f || height < 1.0f) return;

        if (!g_hostedESPImGui.ensureInit(12.0f)) return;
        id<MTLCommandQueue> queue = ds_imgui_metal_queue();
        if (!queue) return;

        CAMetalLayer *metalLayer = g_hostedESPMetalView.metalLayer;
        CGFloat scale = UIScreen.mainScreen.scale;
        if (metalLayer.contentsScale != scale) metalLayer.contentsScale = scale;
        CGSize dsz = CGSizeMake(round(width * scale), round(height * scale));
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

            ImGui::SetCurrentContext(g_hostedESPImGui.ctx);
            ImGuiIO &io = ImGui::GetIO();
            double now = CACurrentMediaTime();
            double dt = now - g_hostedESPImGui.lastTime;
            if (dt <= 0.0 || dt > 0.25) dt = 1.0 / 60.0;
            g_hostedESPImGui.lastTime = now;

            io.DisplaySize = ImVec2(width, height);
            io.DisplayFramebufferScale = ImVec2((float)scale, (float)scale);
            io.DeltaTime = (float)dt;

            ImGui_ImplMetal_NewFrame(rpd);
            ImGui::NewFrame();

            ImDrawList *dl = ImGui::GetBackgroundDrawList();
            ds_imgui_draw_pubg_esp(dl, width, height,
                                   players, count, totalEnemies, totalBots,
                                   items, itemCount, grenades, grenadeCount);

            ImGui::Render();
            id<MTLCommandBuffer> cb = [queue commandBuffer];
            id<MTLRenderCommandEncoder> enc = [cb renderCommandEncoderWithDescriptor:rpd];
            ImGui_ImplMetal_RenderDrawData(ImGui::GetDrawData(), cb, enc);
            [enc endEncoding];
            [cb presentDrawable:drawable];
            [cb commit];
            g_hostedESPImGui.clearedTransparent = false;
        }
    } @catch (NSException *ex) {
        (void)ex;
    }
}

static void ds_hosted_consume_render_snapshot(bool fallback,
                                              double timestamp,
                                              double targetTimestamp,
                                              double startedAt) {
    (void)fallback;
    (void)timestamp;
    (void)targetTimestamp;
    (void)startedAt;
    if (!NSThread.isMainThread || !g_hostedLayer) return;
    DSHostedRenderSnapshot snapshot = {};
    BOOL shouldRender = NO;
    os_unfair_lock_lock(&g_hostedSnapshotLock);
    if (g_hostedPublishedSnapshot >= 0) {
        snapshot = g_hostedSnapshots[g_hostedPublishedSnapshot];
    }
    if (snapshot.generation &&
        snapshot.generation != g_hostedConsumedGeneration) {
        g_hostedConsumedGeneration = snapshot.generation;
        shouldRender = YES;
    }
    os_unfair_lock_unlock(&g_hostedSnapshotLock);
    if (!shouldRender) return;

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    UIInterfaceOrientation renderOri = ds_active_orientation();
    if (!UIInterfaceOrientationIsLandscape(renderOri)) {
        if (ds_pubg_has_render_source()) {
            renderOri = UIInterfaceOrientationLandscapeRight;
        }
    }
    ds_hosted_apply_orientation(renderOri);
    ds_hosted_apply_pubg();
    [CATransaction commit];
}

static void ds_hosted_publish_render_snapshot(const DSHostedRenderSnapshot &next) {
    BOOL queueFallback = NO;
    uint64_t fallbackToken = 0;
    double now = CACurrentMediaTime();
    os_unfair_lock_lock(&g_hostedSnapshotLock);
    int writeIndex = g_hostedPublishedSnapshot == 0 ? 1 : 0;
    g_hostedSnapshots[writeIndex] = next;
    g_hostedSnapshots[writeIndex].generation = ++g_hostedSnapshotGeneration;
    g_hostedPublishedSnapshot = writeIndex;
    if (now - g_hostedLastDisplayLinkTick.load(std::memory_order_relaxed) > 0.025 &&
        !g_hostedFallbackApplyQueued) {
        g_hostedFallbackApplyQueued = YES;
        fallbackToken = ++g_hostedFallbackToken;
        queueFallback = YES;
    }
    os_unfair_lock_unlock(&g_hostedSnapshotLock);
    if (queueFallback) {
        dispatch_async(dispatch_get_main_queue(), ^{
            double startedAt = CACurrentMediaTime();
            os_unfair_lock_lock(&g_hostedSnapshotLock);
            BOOL validToken = g_hostedFallbackApplyQueued &&
                              fallbackToken == g_hostedFallbackToken;
            BOOL displayLinkResumed =
                g_hostedLastDisplayLinkTick.load(std::memory_order_relaxed) > now;
            os_unfair_lock_unlock(&g_hostedSnapshotLock);
            if (validToken && !displayLinkResumed) {
                ds_hosted_consume_render_snapshot(true, 0.0, 0.0, startedAt);
            }
            os_unfair_lock_lock(&g_hostedSnapshotLock);
            if (fallbackToken == g_hostedFallbackToken) {
                g_hostedFallbackApplyQueued = NO;
            }
            os_unfair_lock_unlock(&g_hostedSnapshotLock);
        });
    }
}

// Registration executed INSIDE SpringBoard via the existing RemoteCall — the
// caller's audit token is then SpringBoard's own, so the accessibility-window
// entitlement check passes without any entitlement patching. One-time setup.
static void ds_hosted_overlay_register(unsigned contextId) {
    RemoteCall *process = g_springBoard;
    if (!process || !process.trojanMem || !contextId) return;
    if (g_hostedRemoteController) return;
    uint64_t hostClass = ds_remote_class(process, "SBSAccessibilityWindowHostingController");
    if (!hostClass) return;
    uint64_t host = remote_msg(process, hostClass, ds_remote_sel(process, "alloc"), 0, 0, 0, 0);
    if (!host || !ds_remote_invoke_noarg_on_main(process, host, "init")) return;
    uint32_t cid = contextId;  // signature "v@:Id": unsigned int + double
    double level = 10000010.0;
    DSRemoteArgument args[2] = {
        { &cid, sizeof(cid) },
        { &level, sizeof(level) },
    };
    if (ds_remote_invoke_on_main(process, host,
                                 ds_remote_sel(process, "registerWindowWithContextID:atLevel:"),
                                 args, 2)) {
        g_hostedRemoteController = host;  // keep the controller alive in SpringBoard
        g_hostedSBPid = (pid_t)process.pid;
    }
}

// Main thread, all local UIKit. Returns the window's render-server context id.
static void ds_hosted_overlay_start_display_link(void) {
    if (g_hostedDisplayLink) return;
    g_hostedDisplayLinkDriver = [[DSHostedDisplayLinkDriver alloc] init];
    g_hostedDisplayLink = [CADisplayLink displayLinkWithTarget:g_hostedDisplayLinkDriver
                                                      selector:@selector(displayLinkDidFire:)];
    ds_hosted_configure_display_link(g_hostedDisplayLink);
    [g_hostedDisplayLink addToRunLoop:NSRunLoop.mainRunLoop
                              forMode:NSRunLoopCommonModes];
}

static unsigned ds_hosted_overlay_setup_on_main(void) {
    if (g_hostedLayer) {
        // Paused earlier: window/context/layers survived — just relink frames.
        g_hostedWindow.hidden = NO;
        g_hostedLayerReady.store(true, std::memory_order_release);
        ds_hosted_overlay_start_display_link();
        return g_hostedContextId;
    }
    g_hostedSetupAttempts++;

    // Read the device cutout from the normal app scene before the secure,
    // status-bar-less hosted window becomes key. Keep this value immutable
    // for the lifetime of the overlay; minimap rendering only consumes it.
    g_hostedPortraitNotchHeight = 0.0;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        UIWindowScene *windowScene = (UIWindowScene *)scene;
        if (windowScene.activationState == UISceneActivationStateUnattached)
            continue;
        for (UIWindow *candidate in windowScene.windows) {
            // In landscape the device cutout is reported on left/right,
            // not top. Keep the largest safe-area edge as the portrait
            // notch-equivalent used by the manually rotated overlay.
            UIEdgeInsets insets = candidate.safeAreaInsets;
            CGFloat cutout = MAX(MAX(insets.top, insets.bottom),
                                 MAX(insets.left, insets.right));
            g_hostedPortraitNotchHeight = MAX(
                g_hostedPortraitNotchHeight, cutout);
        }
    }

    // Scene-less window (TrollSpeed pattern): this app has no scene manifest,
    // so the window is not tied to any scene's lifecycle.
    CGRect sceneBounds = UIScreen.mainScreen.bounds;
    CGRect content = sceneBounds;
    if (CGRectGetWidth(content) < CGRectGetHeight(content)) {
        content = CGRectMake(0, 0, CGRectGetHeight(content), CGRectGetWidth(content));
    }
    g_hostedContentBounds = content;

    DSESPHostedWindow *window = [[DSESPHostedWindow alloc] initWithFrame:sceneBounds];
    window.backgroundColor = UIColor.clearColor;
    window.windowLevel = 10000010.0;
    DSESPHostedViewController *rootVC = [[DSESPHostedViewController alloc] init];
    window.rootViewController = rootVC;
    DSMetalCanvasView *espView = [[DSMetalCanvasView alloc] initWithFrame:content];
    [espView configureMetalLayer];
    espView.userInteractionEnabled = NO;
    espView.clipsToBounds = YES;
    [rootVC.view addSubview:espView];
    window.hidden = NO;
    [window makeKeyAndVisible];  // forces the render-server context to exist

    unsigned contextId = ((unsigned (*)(id, SEL))objc_msgSend)(window, NSSelectorFromString(@"_contextId"));
    if (!contextId) {
        window.hidden = YES;
        return 0;
    }

    g_hostedWindow = window;
    g_hostedESPView = espView;
    g_hostedESPMetalView = espView;
    g_hostedLayer = espView.layer;
    g_hostedESPImGui.ensureInit(12.0f);
    ds_imgui_load_pubg_defaults_once();

    g_hostedLayerReady.store(true, std::memory_order_release);
    ds_hosted_overlay_start_display_link();
    g_hostedContextId = contextId;
    g_hostedLastOrientation = 0;  // force the first transform update
    return contextId;
}

static void ds_hosted_overlay_frame(void) {
    static CFAbsoluteTime s_lastMenuEnsureAt = 0;
    static CFAbsoluteTime s_lastIdleTickAt = 0;
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    if (now - s_lastMenuEnsureAt >= 1.0) {
        s_lastMenuEnsureAt = now;
        ds_hosted_menu_ensure();
        if (g_hostedLayerReady.load(std::memory_order_acquire) &&
            g_hostedContextId && !g_hostedRemoteController) {
            ds_hosted_overlay_register(g_hostedContextId);
        }
    }
    if (!g_hostedLayerReady.load(std::memory_order_acquire)) {
        if (now - g_hostedLastSetupTryAt >= 2.0) {
            g_hostedLastSetupTryAt = now;
            dispatch_async(dispatch_get_main_queue(), ^{
                unsigned contextId = ds_hosted_overlay_setup_on_main();
                if (contextId) {
                    dispatch_async(ds_bridge_queue(), ^{
                        ds_hosted_overlay_register(contextId);
                    });
                }
            });
        }
        return;
    }

    // While waiting for PUBG to launch or sitting outside an active match
    // (splash/lobby), poll at ~5 Hz instead of spinning 60 Hz in background.
    if (!ds_pubg_has_active_match() && (now - s_lastIdleTickAt < 0.18)) {
        return;
    }
    s_lastIdleTickAt = now;

    DSHostedRenderSnapshot snapshot = {};
    ds_pubg_tick();
    snapshot.pubgRenderSourceReady = ds_pubg_has_render_source();
    g_hostedPushedFrames++;
    ds_hosted_publish_render_snapshot(snapshot);
}

static void ds_hosted_overlay_start(void) {
    if (g_hostedTimer) return;
    g_hostedLastSetupTryAt = 0;
    os_unfair_lock_lock(&g_hostedSnapshotLock);
    g_hostedSnapshots[0] = {};
    g_hostedSnapshots[1] = {};
    g_hostedPublishedSnapshot = -1;
    g_hostedSnapshotGeneration = 0;
    g_hostedConsumedGeneration = 0;
    g_hostedFallbackApplyQueued = NO;
    ++g_hostedFallbackToken;
    os_unfair_lock_unlock(&g_hostedSnapshotLock);
    g_hostedLastDisplayLinkTick.store(0.0, std::memory_order_relaxed);
    g_hostedDisplayPulse.store(0, std::memory_order_release);
    g_hostedConsumedDisplayPulse = UINT64_MAX;
    [NSUserDefaults.standardUserDefaults setInteger:1 forKey:@"active_game"];
    [NSUserDefaults.standardUserDefaults synchronize];
    ds_pubg_overlay_reset();
    dispatch_async(dispatch_get_main_queue(), ^{
        unsigned contextId = ds_hosted_overlay_setup_on_main();
        unsigned menuContextId = ds_hosted_menu_setup_on_main();
        if (g_hostedMenuWindow) {
            g_hostedMenuWindow.hidden = NO;
        }
        if (g_hostedMenuViewController) {
            [g_hostedMenuViewController dsApplyOrientation];
        }
        if (contextId || menuContextId) {
            dispatch_async(ds_bridge_queue(), ^{
                if (contextId) ds_hosted_overlay_register(contextId);
                if (menuContextId) ds_hosted_menu_register(menuContextId);
                if (g_hostedTimer) {
                    uint32_t targetFPS = MIN(MAX(
                        g_hostedMaximumFrameRate.load(std::memory_order_acquire),
                        30u), 60u);
                    dispatch_source_set_timer(
                        g_hostedTimer, DISPATCH_TIME_NOW,
                        (uint64_t)(NSEC_PER_SEC / targetFPS),
                        1 * NSEC_PER_MSEC);
                }
            });
        }
    });
    g_hostedTimer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0,
                                           ds_bridge_queue());
    uint32_t targetFPS = MIN(MAX(
        g_hostedMaximumFrameRate.load(std::memory_order_acquire), 30u), 60u);
    dispatch_source_set_timer(g_hostedTimer, DISPATCH_TIME_NOW,
                              (uint64_t)(NSEC_PER_SEC / targetFPS),
                              1 * NSEC_PER_MSEC);
    dispatch_source_set_event_handler(g_hostedTimer, ^{
        @autoreleasepool {
            if (g_hostedLayerReady.load(std::memory_order_acquire)) {
                uint64_t pulse = g_hostedDisplayPulse.load(std::memory_order_acquire);
                if (pulse == g_hostedConsumedDisplayPulse) {
                    double lastTick = g_hostedLastDisplayLinkTick.load(
                        std::memory_order_relaxed);
                    if (lastTick > 0.0 &&
                        CACurrentMediaTime() - lastTick <= 0.025) {
                        return;
                    }
                } else {
                    g_hostedConsumedDisplayPulse = pulse;
                }
            }
            if (!g_hostedPubgFramePending.exchange(true, std::memory_order_acq_rel)) {
                ds_hosted_overlay_frame();
                g_hostedPubgFramePending.store(false, std::memory_order_release);
            }
        }
    });
    dispatch_resume(g_hostedTimer);
}

// Pause rendering without dropping the local window/CAContext or the
// SpringBoard-side registration: the next enable is then fully local
// (one-shot channel design). Every ESP layer is hidden so the hosted window
// commits one transparent frame before the display link stops.
static void ds_hosted_overlay_pause(void) {
    if (g_hostedTimer) {
        dispatch_source_cancel(g_hostedTimer);
        g_hostedTimer = nil;
    }
    os_unfair_lock_lock(&g_hostedSnapshotLock);
    g_hostedSnapshots[0] = {};
    g_hostedSnapshots[1] = {};
    g_hostedPublishedSnapshot = -1;
    g_hostedSnapshotGeneration = 0;
    g_hostedConsumedGeneration = 0;
    g_hostedFallbackApplyQueued = NO;
    ++g_hostedFallbackToken;
    os_unfair_lock_unlock(&g_hostedSnapshotLock);
    g_hostedLastDisplayLinkTick.store(0.0, std::memory_order_relaxed);
    g_hostedDisplayPulse.store(0, std::memory_order_release);
    g_hostedConsumedDisplayPulse = UINT64_MAX;
    g_hostedLastOrientation = 0;
    g_hostedMenuLastOrientation = 0;
    ds_pubg_overlay_reset();
    dispatch_async(dispatch_get_main_queue(), ^{
        [g_hostedDisplayLink invalidate];
        g_hostedDisplayLink = nil;
        g_hostedDisplayLinkDriver = nil;
        ds_hosted_menu_set_expanded(NO);
        g_hostedMenuWindow.hidden = YES;
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        ds_hosted_pubg_hide_all();
        [CATransaction commit];
    });
}

static void ds_hosted_overlay_stop(void) {
    if (g_hostedTimer) {
        dispatch_source_cancel(g_hostedTimer);
        g_hostedTimer = nil;
    }
    g_hostedRemoteController = 0;
    g_hostedMenuRemoteController = 0;
    g_hostedMenuLastSetupTryAt = 0;
    g_hostedMenuLastRegisterTryAt = 0;
    g_hostedMenuLastOrientation = 0;
    g_hostedSBPid = 0;
    g_hostedLayerReady.store(false, std::memory_order_release);
    os_unfair_lock_lock(&g_hostedSnapshotLock);
    g_hostedSnapshots[0] = {};
    g_hostedSnapshots[1] = {};
    g_hostedPublishedSnapshot = -1;
    g_hostedSnapshotGeneration = 0;
    g_hostedConsumedGeneration = 0;
    g_hostedFallbackApplyQueued = NO;
    ++g_hostedFallbackToken;
    os_unfair_lock_unlock(&g_hostedSnapshotLock);
    g_hostedLastDisplayLinkTick.store(0.0, std::memory_order_relaxed);
    g_hostedDisplayPulse.store(0, std::memory_order_release);
    g_hostedConsumedDisplayPulse = UINT64_MAX;
    g_hostedLastOrientation = 0;
    g_hostedMenuLastOrientation = 0;
    ds_pubg_overlay_reset();
    dispatch_async(dispatch_get_main_queue(), ^{
        [g_hostedDisplayLink invalidate];
        g_hostedDisplayLink = nil;
        g_hostedDisplayLinkDriver = nil;
        g_hostedESPImGui.shutdown();
        g_hostedESPMetalView = nil;
        g_hostedWindow.hidden = YES;
        g_hostedWindow = nil;   // drops the window + its hosted context
        g_hostedESPView = nil;
        g_hostedLayer = nil;
        if (g_hostedMenuViewController) {
            [g_hostedMenuViewController dsShutdownImGui];
        }
        g_hostedMenuWindow.hidden = YES;
        g_hostedMenuWindow = nil;
        g_hostedMenuViewController = nil;
        g_hostedMenuContextId = 0;
        g_hostedMenuExpanded = NO;
        g_hostedPortraitNotchHeight = 0.0;
        g_hostedContentBounds = CGRectNull;
    });
}
