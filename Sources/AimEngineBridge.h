#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

NS_ASSUME_NONNULL_BEGIN

@interface AimEngineBridge : NSObject

- (void)updateFlagsAimlock:(BOOL)aimlock
                    nheTam:(BOOL)nheTam
                  tangNhay:(BOOL)tangNhay
                  giamRung:(BOOL)giamRung
                    giamLo:(BOOL)giamLo
                    bamDau:(BOOL)bamDau
    NS_SWIFT_NAME(updateFlags(aimlock:nheTam:tangNhay:giamRung:giamLo:bamDau:));

- (CGPoint)processMoveFrom:(CGPoint)current
                     delta:(CGPoint)delta
                targetBody:(CGPoint)targetBody
                targetHead:(CGPoint)targetHead
    NS_SWIFT_NAME(processMove(from:delta:targetBody:targetHead:));

- (CGPoint)processRecoilFrom:(CGPoint)current
                     jitterX:(double)jitterX
                     jitterY:(double)jitterY
    NS_SWIFT_NAME(processRecoil(from:jitterX:jitterY:));

- (double)sensitivityMultiplier;
- (NSInteger)stabilityScore;
- (NSInteger)precisionScore;

@end

NS_ASSUME_NONNULL_END
