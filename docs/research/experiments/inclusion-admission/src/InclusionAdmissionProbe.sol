// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

// RESEARCH PROTOTYPE — Option A (keccak-inclusion admission). Not production.
import {AVIPRegistry} from "@diamond/integrations/avalanche/contracts/AVIPRegistry.sol";

/// @notice Minimal admission probe: epoch root read from storage, inclusion via
///         the real `AVIPRegistry.verifyEntry`, domain/threshold checks and the
///         manager's stake math. It does not move funds, slash or write the
///         production manager's state.
contract InclusionAdmissionProbe {
    AVIPRegistry public immutable registry;

    mapping(uint256 => bytes32) public rootOf;
    mapping(address => bool) public admitted;
    mapping(address => uint256) public stakes;
    mapping(address => uint256) public requiredStakes;

    uint256 public constant THETA = 1e18;
    uint256 public constant CR_INF = 8e17;
    uint256 public constant S_MIN = 2e17;
    uint256 public constant THETA_R = 5e17;
    uint256 public constant ONE = 1e18;

    event Admission(address indexed validator, uint256 certifiedNorm, uint256 collateral, uint256 requiredStake);
    error NotValidator();
    error AlreadyAdmitted();
    error NormOutOfDomain(uint256 norm);
    error UnknownEpoch(uint256 epoch);
    error InclusionFailed();
    error InsufficientStake(uint256 got, uint256 required);

    constructor(AVIPRegistry registry_) {
        registry = registry_;
    }

    function setRoot(uint256 epoch, bytes32 root) external {
        rootOf[epoch] = root;
    }

    function leafFor(address validator, uint256 certifiedNorm) public pure returns (bytes32) {
        return keccak256(abi.encodePacked(validator, certifiedNorm));
    }

    function admit(
        uint256 epoch,
        address validator,
        uint256 certifiedNorm,
        bytes32[] calldata proof,
        uint256 financialStake
    ) external returns (uint256 stake) {
        if (msg.sender != validator) revert NotValidator();
        if (admitted[validator]) revert AlreadyAdmitted();
        if (certifiedNorm < THETA_R || certifiedNorm >= THETA) revert NormOutOfDomain(certifiedNorm);

        bytes32 root = rootOf[epoch];
        if (root == bytes32(0)) revert UnknownEpoch(epoch);

        // Same payload/leaf as the data layer: keccak256(abi.encodePacked(address, uint256)).
        bytes32 leaf = keccak256(abi.encodePacked(validator, certifiedNorm));
        // The real registry verifier hashes `leaf` at the bottom and folds the
        // ordered sibling path; depth 9 for the 500-entry / 512-padded tree.
        if (!registry.verifyEntry(root, leaf, proof)) revert InclusionFailed();

        uint256 collateral = (CR_INF * certifiedNorm) / (ONE + certifiedNorm);
        uint256 base = THETA - collateral;
        stake = base > S_MIN ? base : S_MIN;
        if (financialStake < stake) revert InsufficientStake(financialStake, stake);

        admitted[validator] = true;
        stakes[validator] = financialStake;
        requiredStakes[validator] = stake;
        emit Admission(validator, certifiedNorm, collateral, stake);
    }
}
