#pragma once

struct SimVec2 {
    double x;
    double y;
};

class AimEngine {
public:
    AimEngine();

    void setFlags(bool aimlock, bool nheTam, bool tangNhay, bool giamRung, bool giamLo, bool bamDau);

    SimVec2 processMove(SimVec2 current, SimVec2 delta, SimVec2 targetBody, SimVec2 targetHead) const;
    SimVec2 processRecoil(SimVec2 current, double rawJitterX, double rawJitterY) const;

    double sensitivityMultiplier() const;
    int stabilityScore() const;
    int precisionScore() const;

private:
    bool aimlock_ = false;
    bool nheTam_ = false;
    bool tangNhay_ = false;
    bool giamRung_ = false;
    bool giamLo_ = false;
    bool bamDau_ = false;
};
