// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {AVIPRegistry} from "@diamond/integrations/avalanche/contracts/AVIPRegistry.sol";
import {InclusionAdmissionProbe} from "../src/InclusionAdmissionProbe.sol";

interface Vm {
    function prank(address sender) external;
}

contract InclusionAdmissionTest {
    event log_named_uint(string key, uint256 val);

    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    uint256 internal constant N_TREE = 512;
    uint256 internal constant N_ENTRIES = 500;

    AVIPRegistry internal registry;
    InclusionAdmissionProbe internal probe;
    bytes32 internal root;
    bytes32[] internal proofs0;
    bytes32[] internal proofs1;
    bytes32[] internal proofs499;

    function setUp() public {
        registry = new AVIPRegistry(address(this), address(0), address(0xBEEF), bytes32(uint256(1)), bytes32(uint256(2)));
        probe = new InclusionAdmissionProbe(registry);
        (root, proofs0, proofs1, proofs499) = _buildTree();
        probe.setRoot(0, root);
    }

    function _buildTree()
        internal
        pure
        returns (bytes32 root_, bytes32[] memory p0, bytes32[] memory p1, bytes32[] memory p499)
    {
        bytes32[] memory level = new bytes32[](N_TREE);
        for (uint256 i = 0; i < N_ENTRIES; ++i) {
            address v = address(uint160(0x1000 + i));
            uint256 norm = 6e17;
            if (i == 1) norm = 5e17; // exact Theta_r boundary
            if (i == 499) norm = 4e17; // below threshold, not admissible
            bytes32 leaf = keccak256(abi.encodePacked(v, norm));
            level[i] = keccak256(abi.encodePacked(leaf));
        }
        for (uint256 i = N_ENTRIES; i < N_TREE; ++i) {
            level[i] = keccak256(abi.encodePacked(bytes32(uint256(i))));
        }
        // Save siblings for indices 0, 1, 499 while folding bottom-up.
        bytes32[][] memory ps = new bytes32[][](3);
        ps[0] = new bytes32[](9);
        ps[1] = new bytes32[](9);
        ps[2] = new bytes32[](9);
        uint256[3] memory pos = [uint256(0), 1, 499];
        uint256 len = N_TREE;
        uint256 depth = 0;
        while (len > 1) {
            for (uint256 j = 0; j < 3; ++j) {
                ps[j][depth] = level[pos[j] ^ 1];
                pos[j] >>= 1;
            }
            uint256 nextLen = len / 2;
            for (uint256 i = 0; i < nextLen; ++i) {
                bytes32 a = level[2 * i];
                bytes32 b = level[2 * i + 1];
                level[i] = a < b ? keccak256(abi.encodePacked(a, b)) : keccak256(abi.encodePacked(b, a));
            }
            len = nextLen;
            depth++;
        }
        root_ = level[0];
        p0 = ps[0];
        p1 = ps[1];
        p499 = ps[2];
    }

    function _v(uint256 i) internal pure returns (address) {
        return address(uint160(0x1000 + i));
    }

    function _admitRaw(uint256 epoch, address v, uint256 norm, bytes32[] memory proof, uint256 fs)
        internal
        returns (bool ok)
    {
        vm.prank(v);
        (ok,) = address(probe).call(abi.encodeCall(InclusionAdmissionProbe.admit, (epoch, v, norm, proof, fs)));
    }

    function test_admitsValidInclusion() public {
        address v = _v(0);
        bytes32 leaf = probe.leafFor(v, 6e17);
        require(registry.verifyEntry(root, leaf, proofs0), "registry inclusion");
        assertTrue(_admitRaw(0, v, 6e17, proofs0, 1e18), "admit");
        require(probe.admitted(v), "not admitted");
        require(probe.requiredStakes(v) > 0, "no stake");
    }

    function test_gasMeasurement() public {
        address v = _v(0);
        // Copy root and proof from test storage to memory BEFORE measuring:
        // a state-variable proof would charge 9 cold SLOADs to the harness, not
        // to the inclusion verification.
        bytes32 rootMem = root;
        bytes32[] memory proofMem = proofs0;
        bytes32 leaf = probe.leafFor(v, 6e17);

        uint256 g0 = gasleft();
        bool inc = registry.verifyEntry(rootMem, leaf, proofMem);
        uint256 incGas = g0 - gasleft();
        require(inc, "inclusion");

        vm.prank(v);
        uint256 g1 = gasleft();
        uint256 stake = probe.admit(0, v, 6e17, proofMem, 1e18);
        uint256 admitGas = g1 - gasleft();
        require(stake > 0, "stake");

        emit log_named_uint("verifyEntry depth-9 gas", incGas);
        emit log_named_uint("inclusion admission cold gas", admitGas);
        emit log_named_uint("required stake (wei)", stake);
    }

    function test_boundaryThetaAccepted() public {
        address v = _v(1);
        require(_admitRaw(0, v, 5e17, proofs1, 1e18), "boundary");
        require(probe.admitted(v), "not admitted");
    }

    function test_rejectsBelowThreshold() public {
        require(!_admitRaw(0, _v(499), 4e17, proofs499, 1e18), "below threshold accepted");
    }

    function test_rejectsWadNorm() public {
        require(!_admitRaw(0, _v(0), 1e18, proofs0, 1e18), "WAD norm accepted");
    }

    function test_rejectsTamperedProof() public {
        bytes32[] memory bad = new bytes32[](9);
        for (uint256 i = 0; i < 9; ++i) bad[i] = proofs0[i];
        bad[0] = bad[0] ^ bytes32(uint256(1));
        require(!_admitRaw(0, _v(0), 6e17, bad, 1e18), "tampered proof accepted");
    }

    function test_rejectsUnknownEpoch() public {
        require(!_admitRaw(1, _v(0), 6e17, proofs0, 1e18), "unknown epoch accepted");
    }

    function test_rejectsReplay() public {
        address v = _v(0);
        require(_admitRaw(0, v, 6e17, proofs0, 1e18), "first admit");
        require(!_admitRaw(0, v, 6e17, proofs0, 1e18), "replay accepted");
    }

    function test_rejectsUnderfunded() public {
        require(!_admitRaw(0, _v(0), 6e17, proofs0, 1e17), "underfunded accepted");
    }

    function assertTrue(bool x, string memory why) internal pure {
        require(x, why);
    }
}
