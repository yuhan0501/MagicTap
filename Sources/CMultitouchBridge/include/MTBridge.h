#ifndef MT_BRIDGE_H
#define MT_BRIDGE_H

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct {
    int32_t identifier;
    int32_t state;
    float x;
    float y;
    float size;
    float majorAxis;
    float minorAxis;
    float angle;
} MTBridgeTouch;

typedef void (*MTBridgeFrameCallback)(uint64_t deviceID,
                                      const MTBridgeTouch *touches,
                                      int32_t count,
                                      void *context);

bool MTBridgeInit(void);
int32_t MTBridgeAttachExternalMice(MTBridgeFrameCallback callback, void *context);
void MTBridgeDetachAll(void);
bool MTBridgeAreAttachedDevicesStale(void);
int32_t MTBridgeExternalMouseCount(void);

#ifdef __cplusplus
}
#endif

#endif /* MT_BRIDGE_H */
