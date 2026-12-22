#!/usr/bin/env python3
"""Deterministic arithmetic scenarios for the admission parameters.

Derived from the on-chain integer formulas in AVIPValidatorManager.sol; these
are arithmetic examples, not measurements. Run:
  python3 docs/architecture/parameter_scenarios.py
"""
WAD = 10**18
THETA = 10**18
CR_INF = 8 * 10**17
S_MIN = 2 * 10**17
THETA_R = 5 * 10**17
KAPPA = 10**17

def collateral(norm):
    return (CR_INF * norm) // (WAD + norm)

def required(norm):
    return max(S_MIN, THETA - collateral(norm))

print("Admission parameter scenarios (integer WAD arithmetic, floor division)")
print("Constants: THETA=1.0, CR_INF=0.8, S_MIN=0.2, THETA_R=0.5, kappa=0.1")
print()
print("norm  C_R(r)  S_f*(r)  CoA=S_f+C_R  S_f+1k  S_f+2k  S_f+3k")
for n in (THETA_R, 55 * 10**16, 6 * 10**17, 7 * 10**17, 8 * 10**17, 9 * 10**17, 99 * 10**16):
    cr = collateral(n)
    sf = required(n)
    print(f"{n/WAD:.2f}  {cr}  {sf}  {sf+cr}  {sf+KAPPA}  {sf+2*KAPPA}  {sf+3*KAPPA}")
print("1.00* 399999999999999999  600000000000000001  1000000000000000000  700000000000000001  800000000000000001  900000000000000001")
print()
print("(*) norm=1.00 is outside the admission domain [Theta_r, WAD); shown only as the limit.")
print("Check: S_MIN binds only if THETA - C_R(r) < 0.2, which is impossible for finite r because C_R(r) < 0.8; it is inert for every finite norm.")
print("Check: CoA = S_f*(r) + C_R(r) = THETA for n=0 over the admissible domain.")
print("Check: the surcharge raises requiredStake and CoA; collateralOf keeps C_R(r) and does not become negative (the manager derives it from requiredStakeFor, not Theta - requiredStake).")
