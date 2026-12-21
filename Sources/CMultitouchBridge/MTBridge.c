#include "MTBridge.h"

#include <CoreFoundation/CoreFoundation.h>
#include <dlfcn.h>
#include <os/lock.h>
#include <stdio.h>
#include <stdlib.h>

#define MT_BRIDGE_MAX_TOUCHES 16
#define MT_BRIDGE_MAX_DEVICES 16

/* Exact binary ABI matching macOS MultitouchSupport.framework contact records. */
typedef struct {
    int32_t frame;
    double timestamp;
    int32_t identifier;
    int32_t state;
    int32_t unknown1;
    int32_t unknown2;
    float normX;
    float normY;
    float normVelX;
    float normVelY;
    float size;
    int32_t zero1;
    float angle;
    float majorAxis;
    float minorAxis;
    float mmX;
    float mmY;
    float mmVelX;
    float mmVelY;
    int32_t zero2[2];
    float unknown3;
} MTFrameContact;

typedef void *MTDeviceHandle;
typedef int32_t (*MTNativeCallback)(MTDeviceHandle, MTFrameContact *, int32_t, double, int32_t);

typedef CFArrayRef (*FnCreateList)(void);
typedef void (*FnRegisterCB)(MTDeviceHandle, MTNativeCallback);
typedef void (*FnUnregisterCB)(MTDeviceHandle, MTNativeCallback);
typedef void (*FnStart)(MTDeviceHandle, int32_t);
typedef void (*FnStop)(MTDeviceHandle);
typedef bool (*FnIsRunning)(MTDeviceHandle);
typedef bool (*FnIsBuiltIn)(MTDeviceHandle);
typedef int32_t (*FnGetDeviceID)(MTDeviceHandle, uint64_t *);
typedef int32_t (*FnGetFamilyID)(MTDeviceHandle, int32_t *);

static struct {
    bool loaded;
    FnCreateList createList;
    FnRegisterCB registerCB;
    FnUnregisterCB unregisterCB;
    FnStart start;
    FnStop stop;
    FnIsRunning isRunning;
    FnIsBuiltIn isBuiltIn;
    FnGetDeviceID getDeviceID;
    FnGetFamilyID getFamilyID;
} gMT = {0};

static os_unfair_lock gBridgeLock = OS_UNFAIR_LOCK_INIT;
static MTBridgeFrameCallback gUserCallback = NULL;
static void *gUserContext = NULL;
static MTDeviceHandle gAttachedHandles[MT_BRIDGE_MAX_DEVICES];
static uint64_t gAttachedIDs[MT_BRIDGE_MAX_DEVICES];
static int32_t gAttachedCount = 0;

static uint64_t resolveDeviceID(MTDeviceHandle device) {
    uint64_t devID = 0;
    if (gMT.getDeviceID && gMT.getDeviceID(device, &devID) == 0 && devID != 0) {
        return devID;
    }
    return (uint64_t)(uintptr_t)device;
}

static bool isExternalMagicMouse(MTDeviceHandle device, int32_t *outFamily) {
    if (gMT.isBuiltIn && gMT.isBuiltIn(device)) {
        return false;
    }
    int32_t familyID = 0;
    if (gMT.getFamilyID) {
        gMT.getFamilyID(device, &familyID);
    }
    if (outFamily) *outFamily = familyID;
    /* External Magic Trackpads report family IDs in 128..135; skip them so native trackpad tap stays untouched. */
    return !(familyID >= 128 && familyID <= 135);
}

static int32_t nativeFrameHandler(MTDeviceHandle device,
                                  MTFrameContact *contacts,
                                  int32_t count,
                                  double deviceTimestamp,
                                  int32_t frameNumber) {
    (void)deviceTimestamp;
    (void)frameNumber;

    MTBridgeTouch buffer[MT_BRIDGE_MAX_TOUCHES];
    int32_t clamped = (count < 0) ? 0 : (count > MT_BRIDGE_MAX_TOUCHES ? MT_BRIDGE_MAX_TOUCHES : count);
    for (int32_t i = 0; i < clamped; i++) {
        buffer[i].identifier = contacts[i].identifier;
        buffer[i].state = contacts[i].state;
        buffer[i].x = contacts[i].normX;
        buffer[i].y = contacts[i].normY;
        buffer[i].size = contacts[i].size;
        buffer[i].majorAxis = contacts[i].majorAxis;
        buffer[i].minorAxis = contacts[i].minorAxis;
        buffer[i].angle = contacts[i].angle;
    }

    os_unfair_lock_lock(&gBridgeLock);
    MTBridgeFrameCallback cb = gUserCallback;
    void *ctx = gUserContext;
    uint64_t devID = resolveDeviceID(device);
    os_unfair_lock_unlock(&gBridgeLock);

    if (cb) {
        cb(devID, buffer, clamped, ctx);
    }
    return 0;
}

bool MTBridgeInit(void) {
    os_unfair_lock_lock(&gBridgeLock);
    if (gMT.loaded) {
        os_unfair_lock_unlock(&gBridgeLock);
        return true;
    }

    void *handle = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_NOW);
    if (!handle) {
        os_unfair_lock_unlock(&gBridgeLock);
        return false;
    }

    gMT.createList = (FnCreateList)dlsym(handle, "MTDeviceCreateList");
    gMT.registerCB = (FnRegisterCB)dlsym(handle, "MTRegisterContactFrameCallback");
    gMT.unregisterCB = (FnUnregisterCB)dlsym(handle, "MTUnregisterContactFrameCallback");
    gMT.start = (FnStart)dlsym(handle, "MTDeviceStart");
    gMT.stop = (FnStop)dlsym(handle, "MTDeviceStop");
    gMT.isRunning = (FnIsRunning)dlsym(handle, "MTDeviceIsRunning");
    gMT.isBuiltIn = (FnIsBuiltIn)dlsym(handle, "MTDeviceIsBuiltIn");
    gMT.getDeviceID = (FnGetDeviceID)dlsym(handle, "MTDeviceGetDeviceID");
    gMT.getFamilyID = (FnGetFamilyID)dlsym(handle, "MTDeviceGetFamilyID");

    bool ok = gMT.createList && gMT.registerCB && gMT.start;
    gMT.loaded = ok;
    os_unfair_lock_unlock(&gBridgeLock);
    return ok;
}

static bool isAlreadyAttachedLocked(uint64_t devID) {
    for (int32_t i = 0; i < gAttachedCount; i++) {
        if (gAttachedIDs[i] == devID) return true;
    }
    return false;
}

int32_t MTBridgeAttachExternalMice(MTBridgeFrameCallback callback, void *context) {
    if (!MTBridgeInit()) return 0;

    CFArrayRef list = gMT.createList();
    if (!list) return 0;

    MTDeviceHandle toStart[MT_BRIDGE_MAX_DEVICES];
    uint64_t toStartIDs[MT_BRIDGE_MAX_DEVICES];
    int32_t toStartFamilies[MT_BRIDGE_MAX_DEVICES];
    int32_t startCount = 0;
    CFIndex total = CFArrayGetCount(list);

    os_unfair_lock_lock(&gBridgeLock);
    gUserCallback = callback;
    gUserContext = context;

    for (CFIndex i = 0; i < total; i++) {
        if (gAttachedCount >= MT_BRIDGE_MAX_DEVICES) break;
        MTDeviceHandle dev = (MTDeviceHandle)CFArrayGetValueAtIndex(list, i);
        int32_t familyID = 0;
        if (!isExternalMagicMouse(dev, &familyID)) continue;
        uint64_t devID = resolveDeviceID(dev);
        if (isAlreadyAttachedLocked(devID)) continue;

        CFRetain(dev);
        gAttachedHandles[gAttachedCount] = dev;
        gAttachedIDs[gAttachedCount] = devID;
        gAttachedCount++;

        toStart[startCount] = dev;
        toStartIDs[startCount] = devID;
        toStartFamilies[startCount] = familyID;
        startCount++;
    }
    os_unfair_lock_unlock(&gBridgeLock);

    CFRelease(list);

    /* Register and start strictly outside gBridgeLock to avoid AB-BA deadlocks with driver callbacks. */
    for (int32_t i = 0; i < startCount; i++) {
        gMT.registerCB(toStart[i], nativeFrameHandler);
        gMT.start(toStart[i], 0);
        fprintf(stderr, "magictap: attached device id=%llu familyID=%d\n",
                (unsigned long long)toStartIDs[i], toStartFamilies[i]);
        fflush(stderr);
    }
    return startCount;
}

void MTBridgeDetachAll(void) {
    MTDeviceHandle toDetach[MT_BRIDGE_MAX_DEVICES];
    int32_t detachCount = 0;

    os_unfair_lock_lock(&gBridgeLock);
    detachCount = gAttachedCount;
    for (int32_t i = 0; i < detachCount; i++) {
        toDetach[i] = gAttachedHandles[i];
    }
    gAttachedCount = 0;
    os_unfair_lock_unlock(&gBridgeLock);

    /* Stop and release strictly outside gBridgeLock so in-flight native callbacks never deadlock. */
    for (int32_t i = 0; i < detachCount; i++) {
        if (gMT.unregisterCB) gMT.unregisterCB(toDetach[i], nativeFrameHandler);
        if (gMT.stop) gMT.stop(toDetach[i]);
        CFRelease(toDetach[i]);
    }
}

bool MTBridgeAreAttachedDevicesStale(void) {
    if (!gMT.loaded || !gMT.createList) return false;

    CFArrayRef list = gMT.createList();
    CFIndex total = list ? CFArrayGetCount(list) : 0;

    uint64_t presentIDs[MT_BRIDGE_MAX_DEVICES * 2];
    int32_t presentCount = 0;
    for (CFIndex i = 0; i < total && presentCount < (MT_BRIDGE_MAX_DEVICES * 2); i++) {
        MTDeviceHandle dev = (MTDeviceHandle)CFArrayGetValueAtIndex(list, i);
        presentIDs[presentCount++] = resolveDeviceID(dev);
    }
    if (list) CFRelease(list);

    bool stale = false;
    os_unfair_lock_lock(&gBridgeLock);
    for (int32_t i = 0; i < gAttachedCount; i++) {
        bool found = false;
        for (int32_t j = 0; j < presentCount; j++) {
            if (presentIDs[j] == gAttachedIDs[i]) {
                found = true;
                break;
            }
        }
        if (!found) {
            stale = true;
            break;
        }
        if (gMT.isRunning && !gMT.isRunning(gAttachedHandles[i])) {
            stale = true;
            break;
        }
    }
    os_unfair_lock_unlock(&gBridgeLock);
    return stale;
}

int32_t MTBridgeExternalMouseCount(void) {
    if (!MTBridgeInit()) return 0;
    CFArrayRef list = gMT.createList();
    if (!list) return 0;

    int32_t count = 0;
    CFIndex total = CFArrayGetCount(list);
    for (CFIndex i = 0; i < total; i++) {
        MTDeviceHandle dev = (MTDeviceHandle)CFArrayGetValueAtIndex(list, i);
        if (isExternalMagicMouse(dev, NULL)) count++;
    }
    CFRelease(list);
    return count;
}
