// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

// RESEARCH PROTOTYPE — not part of the delivered admission path.
// Batch verification of K M4d Groth16 proofs in one pairing call.
// See docs/research/batch-verification.md for scope and security notes.

import {Groth16Verifier} from "@diamond/integrations/avalanche/contracts/verifiers/Groth16Verifier.sol";
import {Bn254} from "@diamond/integrations/avalanche/contracts/verifiers/Bn254.sol";

/// @notice Batch verifier for K Groth16 proofs under one installed key.
/// @dev It reuses the key exposed by `Groth16Verifier` (getters), so the gas
///      includes the key getter calls. A production version would inline the
///      key to remove them. The challenge is Fiat-Shamir over all proofs,
///      inputs, chain id and verifier address; it is a prototype, not a
///      production random beacon.
contract BatchGroth16Verifier {
    Groth16Verifier public immutable verifier;
    uint256 public immutable numInputs;
    uint256 public immutable icLen;

    error LengthMismatch();
    error InputLengthMismatch(uint256 index, uint256 expected, uint256 got);
    error EmptyBatch();
    error PairingFailed();

    constructor(Groth16Verifier verifier_) {
        verifier = verifier_;
        numInputs = verifier_.numPublicInputs();
        icLen = verifier_.icLength();
    }

    /// @notice Returns true iff all K proofs verify under the installed key.
    function batchVerify(
        uint256[2][] calldata a,
        uint256[2][2][] calldata b,
        uint256[2][] calldata c,
        uint256[][] calldata inputs
    ) external view returns (bool) {
        uint256 k = a.length;
        if (k == 0) revert EmptyBatch();
        if (k != b.length || k != c.length || k != inputs.length) revert LengthMismatch();

        uint256[2][] memory ic = new uint256[2][](icLen);
        for (uint256 i = 0; i < icLen; ++i) ic[i] = verifier.icAt(i);
        uint256[2] memory alpha = verifier.alpha1();
        uint256[2][2] memory beta = verifier.beta2();
        uint256[2][2] memory gamma = verifier.gamma2();
        uint256[2][2] memory delta = verifier.delta2();

        bytes32 challenge = keccak256(abi.encode(a, b, c, inputs, block.chainid, address(this)));
        uint256[] memory pairs = new uint256[]((k + 3) * 6);
        uint256 n;
        uint256 sumR;
        uint256[2] memory sumVkx;
        uint256[2] memory sumC;

        for (uint256 i = 0; i < k; ++i) {
            if (inputs[i].length != numInputs) revert InputLengthMismatch(i, numInputs, inputs[i].length);
            uint256 ri = (uint256(keccak256(abi.encode(challenge, i))) % (Bn254.GROUP_ORDER - 1)) + 1;
            sumR = (sumR + ri) % Bn254.GROUP_ORDER;

            uint256[2] memory vkx = ic[0];
            for (uint256 j = 0; j < numInputs; ++j) {
                if (inputs[i][j] != 0) {
                    vkx = Bn254.ecAdd(vkx, Bn254.ecMul(ic[j + 1], inputs[i][j]));
                }
            }

            // e(-r_i A_i, B_i)
            n = _pushPair(pairs, n, Bn254.negate(Bn254.ecMul(a[i], ri)), b[i]);
            sumVkx = Bn254.ecAdd(sumVkx, Bn254.ecMul(vkx, ri));
            sumC = Bn254.ecAdd(sumC, Bn254.ecMul(c[i], ri));
        }

        // e(sum r_i * alpha, beta) * e(sum r_i * vkx_i, gamma) * e(sum r_i * C_i, delta)
        n = _pushPair(pairs, n, Bn254.ecMul(alpha, sumR), beta);
        n = _pushPair(pairs, n, sumVkx, gamma);
        n = _pushPair(pairs, n, sumC, delta);

        (bool ok, bool value) = _pairingCheck(pairs, n);
        if (!ok) revert PairingFailed();
        return value;
    }

    function _pushPair(
        uint256[] memory pairs,
        uint256 n,
        uint256[2] memory g1,
        uint256[2][2] memory g2
    ) private pure returns (uint256) {
        if (Bn254.isInfinity(g1)) return n;
        if (Bn254.isInfinity(g2[0]) || Bn254.isInfinity(g2[1])) return n;
        uint256 base = n * 6;
        pairs[base] = g1[0];
        pairs[base + 1] = g1[1];
        pairs[base + 2] = g2[0][1];
        pairs[base + 3] = g2[0][0];
        pairs[base + 4] = g2[1][1];
        pairs[base + 5] = g2[1][0];
        return n + 1;
    }

    function _pairingCheck(uint256[] memory pairs, uint256 n)
        private
        view
        returns (bool ok, bool value)
    {
        uint256[1] memory out;
        assembly ("memory-safe") {
            ok := staticcall(gas(), 0x08, add(pairs, 0x20), mul(n, 0xC0), out, 0x20)
        }
        value = out[0] == 1;
    }
}
