// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Groth16Verifier} from "@diamond/integrations/avalanche/contracts/verifiers/Groth16Verifier.sol";
import {M4dGroth16Fixtures as F} from "@diamond/integrations/avalanche/test/fixtures/M4dGroth16Fixtures.sol";
import {BatchGroth16Verifier} from "../src/BatchGroth16Verifier.sol";

contract BatchVerifyTest {
    event log_named_uint(string key, uint256 val);

    Groth16Verifier internal verifier;
    BatchGroth16Verifier internal batch;

    function setUp() public {
        verifier = new Groth16Verifier(F.verifyingKey());
        batch = new BatchGroth16Verifier(verifier);
    }

    function _proofs(uint256 k)
        internal
        pure
        returns (uint256[2][] memory a, uint256[2][2][] memory b, uint256[2][] memory c, uint256[][] memory inputs)
    {
        a = new uint256[2][](k);
        b = new uint256[2][2][](k);
        c = new uint256[2][](k);
        inputs = new uint256[][](k);
        for (uint256 i = 0; i < k; ++i) {
            a[i] = F.proofA();
            b[i] = F.proofB();
            c[i] = F.proofC();
            inputs[i] = F.statement();
        }
    }

    function test_batchAcceptsKProofs() public {
        for (uint256 k = 1; k <= 8; k++) {
            (uint256[2][] memory a, uint256[2][2][] memory b, uint256[2][] memory c, uint256[][] memory inputs) = _proofs(k);
            require(batch.batchVerify(a, b, c, inputs), "batch failed");
        }
    }

    function test_batchRejectsOneInvalidProof() public {
        (uint256[2][] memory a, uint256[2][2][] memory b, uint256[2][] memory c, uint256[][] memory inputs) = _proofs(2);
        // valid proof for the other validator, wrong statement -> valid curve points, invalid relation
        a[1] = F.proofOtherA();
        b[1] = F.proofOtherB();
        c[1] = F.proofOtherC();
        require(!batch.batchVerify(a, b, c, inputs), "invalid proof accepted");
    }

    function test_gasScaling() public {
        uint256 singleBefore = gasleft();
        bool singleOk = verifier.verify(F.proofA(), F.proofB(), F.proofC(), F.statement());
        uint256 singleGas = singleBefore - gasleft();
        require(singleOk, "single verify failed");
        emit log_named_uint("single verify gas", singleGas);

        uint256[8] memory ks = [uint256(1), 2, 4, 8, 16, 17, 32, 64];
        for (uint256 idx = 0; idx < ks.length; ++idx) {
            uint256 k = ks[idx];
            (uint256[2][] memory a, uint256[2][2][] memory b, uint256[2][] memory c, uint256[][] memory inputs) = _proofs(k);
            uint256 before = gasleft();
            bool ok = batch.batchVerify(a, b, c, inputs);
            uint256 gas = before - gasleft();
            require(ok, "batch failed");
            emit log_named_uint("batch k", k);
            emit log_named_uint("batch gas", gas);
        }
    }
}
