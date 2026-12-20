// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, console2} from "forge-std/Test.sol";
import "../src/GasBenchmarks.sol";

/// Measures benchPoseidon2WithSeed for seeds 1..100, in seed order. The
/// round constants are deterministic keccak-derived field elements; the
/// point is to expose the small gas dependence of the Solidity conditional
/// reductions, not to claim a formal distribution.
contract PoseidonConstantSweepTest is Test {
    GasBenchmarks bench;

    function setUp() public {
        bench = new GasBenchmarks();
    }

    function test_poseidon2_constant_sweep() public {
        uint256 n = 100;
        uint256[] memory gas = new uint256[](n);
        for (uint256 seed = 1; seed <= n; seed++) {
            gas[seed - 1] = bench.benchPoseidon2WithSeed(seed);
        }

        // Insertion sort; n = 100 is small and this runs after measurement.
        for (uint256 i = 1; i < n; i++) {
            uint256 key = gas[i];
            uint256 j = i;
            while (j > 0 && gas[j - 1] > key) {
                gas[j] = gas[j - 1];
                j--;
            }
            gas[j] = key;
        }

        console2.log("Poseidon t=2 gas sweep: n=100 seeds=1..100");
        for (uint256 i = 0; i < n; i++) {
            console2.log("sorted gas", gas[i]);
        }
        console2.log("min", gas[0]);
        console2.log("median_low", gas[49]);
        console2.log("median_high", gas[50]);
        console2.log("median_avg", (gas[49] + gas[50]) / 2);
        console2.log("max", gas[99]);
    }
}
