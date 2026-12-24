#import "AimEngineBridge.h"
#include "AimEngine.hpp"

@implementation AimEngineBridge {
    AimEngine *_engine;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _engine = new AimEngine();
    }
    return self;
}

- (void)dealloc {
    delete _engine;
    _engine = nullptr;
}

- (void)updateFlagsAimlock:(BOOL)aimlock
                    nheTam:(BOOL)nheTam
                  tangNhay:(BOOL)tangNhay
                  giamRung:(BOOL)giamRung
                    giamLo:(BOOL)giamLo
                    bamDau:(BOOL)bamDau {
    _engine->setFlags(aimlock, nheTam, tangNhay, giamRung, giamLo, bamDau);
}

- (CGPoint)processMoveFrom:(CGPoint)current
                     delta:(CGPoint)delta
                targetBody:(CGPoint)targetBody
                targetHead:(CGPoint)targetHead {
    SimVec2 res = _engine->processMove(
        SimVec2{ current.x, current.y },
        SimVec2{ delta.x, delta.y },
        SimVec2{ targetBody.x, targetBody.y },
        SimVec2{ targetHead.x, targetHead.y }
    );
    return CGPointMake(res.x, res.y);
}

- (CGPoint)processRecoilFrom:(CGPoint)current
                     jitterX:(double)jitterX
                     jitterY:(double)jitterY {
    SimVec2 res = _engine->processRecoil(SimVec2{ current.x, current.y }, jitterX, jitterY);
    return CGPointMake(res.x, res.y);
}

- (double)sensitivityMultiplier {
    return _engine->sensitivityMultiplier();
}

- (NSInteger)stabilityScore {
    return _engine->stabilityScore();
}

- (NSInteger)precisionScore {
    return _engine->precisionScore();
}

@end
