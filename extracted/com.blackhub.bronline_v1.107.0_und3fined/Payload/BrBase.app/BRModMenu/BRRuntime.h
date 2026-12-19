#pragma once

#include <CoreGraphics/CoreGraphics.h>
#include <stdbool.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef enum {
    BR_ENTITY_PLAYER = 1,
    BR_ENTITY_VEHICLE = 2,
    BR_ENTITY_ITEM = 3
} BREntityKind;

typedef struct {
    BREntityKind kind;
    CGPoint screenPosition;
    float distanceMeters;
    float health01;
    bool valid;
    const char *name;
    CGPoint skeletonPoints[12];
    bool skeletonValid;
} BREntitySnapshot;

typedef struct {
    const BREntitySnapshot *entities;
    unsigned int entityCount;
    double pingMilliseconds;
    bool pingValid;
} BRGameSnapshot;

typedef BRGameSnapshot (*BRGameSnapshotProvider)(void);

BRGameSnapshot BRGetGameSnapshot(void);
void BRSetGameSnapshotProvider(BRGameSnapshotProvider provider);
bool BRHasGameSnapshotProvider(void);

void BRModMenuInstall(void);
void BRVisualHUDInstall(void);

#ifdef __cplusplus
}
#endif
