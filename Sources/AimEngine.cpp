#include "AimEngine.hpp"
#include <algorithm>
#include <cmath>

AimEngine::AimEngine() = default;

void AimEngine::setFlags(bool aimlock, bool nheTam, bool tangNhay, bool giamRung, bool giamLo, bool bamDau) {
    aimlock_ = aimlock;
    nheTam_ = nheTam;
    tangNhay_ = tangNhay;
    giamRung_ = giamRung;
    giamLo_ = giamLo;
    bamDau_ = bamDau;
}

double AimEngine::sensitivityMultiplier() const {
    double sens = 1.0;
    if (tangNhay_) sens += 0.65;
    if (nheTam_) sens += 0.25;
    return sens;
}

int AimEngine::stabilityScore() const {
    int stab = 50;
    if (giamRung_) stab += 30;
    if (giamLo_) stab += 20;
    return std::min(stab, 100);
}

int AimEngine::precisionScore() const {
    int prec = 50;
    if (aimlock_) prec += 25;
    if (bamDau_) prec += 25;
    return std::min(prec, 100);
}

SimVec2 AimEngine::processMove(SimVec2 current, SimVec2 delta, SimVec2 targetBody, SimVec2 targetHead) const {
    double sens = sensitivityMultiplier();
    double dx = delta.x * sens;
    double dy = delta.y * sens;

    // 2. Nhẹ tâm: giảm lực cản kéo tâm mượt hơn
    if (nheTam_) {
        dx *= 1.12;
        dy *= 1.12;
    }

    SimVec2 next{ current.x + dx, current.y + dy };

    // Chọn điểm hút mô phỏng (vùng đầu nếu bật Bám đầu, ngược lại vùng thân)
    SimVec2 focusPoint = bamDau_ ? targetHead : targetBody;
    double toTargetX = focusPoint.x - next.x;
    double toTargetY = focusPoint.y - next.y;
    double dist = std::hypot(toTargetX, toTargetY);

    // 5. Giảm lố: hãm tốc độ khi tâm gần mục tiêu để không kéo vọt qua
    if (giamLo_ && dist < 55.0) {
        double maxStep = 6.0;
        double stepLen = std::hypot(dx, dy);
        if (stepLen > maxStep && stepLen > 0.001) {
            double scale = maxStep / stepLen;
            next.x = current.x + dx * scale;
            next.y = current.y + dy * scale;
        }
    }

    // 1. Aimlock & 6. Bám đầu: kéo nhẹ tâm mô phỏng về phía mục tiêu trong sân tập
    if ((aimlock_ || bamDau_) && dist < 95.0) {
        double pullStrength = (aimlock_ && bamDau_) ? 0.38 : 0.24;
        next.x += (focusPoint.x - next.x) * pullStrength;
        next.y += (focusPoint.y - next.y) * pullStrength;
    }

    return next;
}

SimVec2 AimEngine::processRecoil(SimVec2 current, double rawJitterX, double rawJitterY) const {
    // 4. Giảm rung: triệt tiêu 80% độ giật mô phỏng khi bấm bắn thử
    double damping = giamRung_ ? 0.20 : 1.0;
    if (giamLo_) {
        damping *= 0.75;
    }
    return SimVec2{
        current.x + rawJitterX * damping,
        current.y + rawJitterY * damping
    };
}
