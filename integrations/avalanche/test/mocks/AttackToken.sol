// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20Minimal} from "../../contracts/interfaces/IERC20Minimal.sol";

/// @title AttackToken
/// @notice The adversary of `test/SlitherTriage.t.sol`: a token that calls *back*
///         into the contracts that are handling it, with calldata it chooses, at
///         the exact moment the balances have already moved — the ERC-777-like
///         hook position Slither's `reentrancy-balance` detector is about.
///
/// @dev Milestone M8's triage of `R6-37` (§2.2 of
///      `docs/audit/static-analysis-findings.md`). `MockERC20` already has a
///      `reentryTarget`/`reentryData` pair, but it only fires *after* the token
///      has returned from `_move` and it cannot change a balance once it is
///      inside the hook. This contract is a different, narrower instrument:
///
///        - the hook fires **inside** `transfer`/`transferFrom`, between the
///          balance write and the return, which is the worst position for the
///          caller: the vault's `before` snapshot is already stale;
///        - the hook can be a *sequence* — an arbitrary call (`hookTarget`,
///          `hookData`) followed by a burn (`hookBurnAmount` out of
///          `hookBurnFrom`), which is what a hostile token needs to make the
///          vault's measured delta exact again while a nested call has already
///          been credited;
///        - it records the outcome of the hook (`lastHookOk`, `lastHookReturn`)
///          so a test asserts on the attempt instead of on a comment.
///
///      It also refuses to lie about what it is: `mint` is unrestricted, there
///      is no owner and no pause, so whoever deploys it can conjure supply. A
///      token like this is a *deployment* choice — `AVIPStakeVault` takes its
///      token in the constructor and never changes it — which is exactly the
///      residual assumption the triage has to state.
contract AttackToken is IERC20Minimal {
    /// @notice Token name, kept for readability of traces.
    string public name;
    /// @notice Base units per whole token.
    // forge-lint: disable-next-line(screaming-snake-case-immutable)
    uint8 public immutable decimals;
    uint256 public totalSupply;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    /// @dev Address called with `hookData` during a movement, if not zero.
    address public hookTarget;
    /// @dev Calldata of that call.
    bytes public hookData;
    /// @dev Fire the hook inside `transferFrom`.
    bool public hookOnTransferFrom;
    /// @dev Fire the hook inside `transfer`.
    bool public hookOnTransfer;
    /// @dev Address burned *after* the hook call returns, if `hookBurnAmount` > 0.
    address public hookBurnFrom;
    /// @dev Base units burned from `hookBurnFrom` after the hook call.
    uint256 public hookBurnAmount;

    /// @dev How many times the hook fired (a re-entry inside the hook does not
    ///      fire it again: the token is single-shot while it is inside itself).
    uint256 public hookCalls;
    /// @dev Whether the last hook call returned successfully.
    bool public lastHookOk;
    /// @dev Raw return data of the last hook call, so a test can assert on a
    ///      revert reason without decoding it through `expectRevert`.
    bytes public lastHookReturn;

    bool private _inHook;

    /// @dev Base units destroyed by the burn step.
    uint256 public totalBurned;

    constructor(string memory name_, uint8 decimals_) {
        name = name_;
        decimals = decimals_;
    }

    // -------------------------------------------------------------- the arming

    /// @notice Arms the hook: `target` is called with `data` during
    ///         `transferFrom` and/or `transfer`.
    function arm(
        bool onTransferFrom,
        bool onTransfer,
        address target,
        bytes calldata data,
        address burnFrom,
        uint256 burnAmount
    ) external {
        hookOnTransferFrom = onTransferFrom;
        hookOnTransfer = onTransfer;
        hookTarget = target;
        hookData = data;
        hookBurnFrom = burnFrom;
        hookBurnAmount = burnAmount;
        hookCalls = 0;
        lastHookOk = false;
        lastHookReturn = "";
    }

    /// @notice Disarms the hook and clears what it recorded.
    function disarm() external {
        hookOnTransferFrom = false;
        hookOnTransfer = false;
        hookTarget = address(0);
        hookData = "";
        hookBurnFrom = address(0);
        hookBurnAmount = 0;
        hookCalls = 0;
        lastHookOk = false;
        lastHookReturn = "";
    }

    // -------------------------------------------------------------- the token

    /// @notice Conjures `amount` base units for `to`. Unrestricted on purpose:
    ///         this is a test double, and a hostile issuer is the threat model.
    function mint(address to, uint256 amount) external {
        balanceOf[to] += amount;
        totalSupply += amount;
    }

    /// @notice Plain ERC-20 approval, with no hook: a token that cannot be
    ///         approved would never reach the interesting path.
    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        return true;
    }

    /// @inheritdoc IERC20Minimal
    function transfer(address to, uint256 amount) external returns (bool) {
        _move(msg.sender, to, amount);
        if (hookOnTransfer) _hook();
        return true;
    }

    /// @inheritdoc IERC20Minimal
    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        // The token itself moves its own funds without an allowance: that is how
        // the nested `deposit` of the triage reaches the vault.
        if (msg.sender != from) {
            uint256 allowed = allowance[from][msg.sender];
            if (allowed != type(uint256).max) allowance[from][msg.sender] = allowed - amount;
        }

        _move(from, to, amount);
        if (hookOnTransferFrom) _hook();
        return true;
    }

    /// @dev The movement, exactly ERC-20's: an underflow reverts with the
    ///      compiler's own panic, which is what a real token does and what the
    ///      vault's `_call` bubbles up.
    function _move(address from, address to, uint256 amount) internal {
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
    }

    /// @dev The adversarial step: an arbitrary call, then an optional burn. The
    ///      burn exists to make the vault's measured delta look exact after a
    ///      nested call has already been credited — the strongest attempt this
    ///      contract can make, and the one recorded in the triage as the residual
    ///      assumption (a hostile token can break conservation; it cannot reach
    ///      anybody else's escrow).
    function _hook() internal {
        if (_inHook) return;
        _inHook = true;
        hookCalls += 1;

        address target = hookTarget;
        if (target != address(0)) {
            (bool ok, bytes memory ret) = target.call(hookData);
            lastHookOk = ok;
            lastHookReturn = ret;
        }

        uint256 burnAmount = hookBurnAmount;
        if (burnAmount != 0) {
            address from = hookBurnFrom;
            balanceOf[from] -= burnAmount;
            totalSupply -= burnAmount;
            totalBurned += burnAmount;
        }

        _inHook = false;
    }
}

