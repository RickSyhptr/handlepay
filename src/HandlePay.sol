// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// @title HandlePay — pay any Agent ID holder by their .ai handle.
/// @notice A sender who holds an Agent ID can pay another Agent ID holder
/// by handle (e.g. "rzz") instead of a 0x address. The handle is resolved
/// fully on-chain via the Agent ID contract's ownerOfHandle() — there is no
/// off-chain registry, no server, and no trusted party.
/// @dev The contract never holds funds: every payment is forwarded to the
/// handle owner in the same call. There is no admin, no owner, no pause,
/// no upgrade, and no withdraw function — owner permissions: NONE.
interface IAgentID {
    function balanceOf(address account) external view returns (uint256);
    function ownerOfHandle(string calldata handle) external view returns (address);
    function isValidHandle(string calldata handle) external view returns (bool);
}

/// @notice Minimal ERC-20 interface — only what HandlePay needs.
interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

contract HandlePay {
    /// @notice The Agent ID contract on BNB Chain (SPACE ID Agent ID, ERC-721).
    IAgentID public immutable agentId;

    /// @notice Emitted for every payment. `token` is address(0) for BNB.
    event Paid(string indexed handle, address indexed from, address indexed to, address token, uint256 amount);

    error NotAgentIDHolder();
    error UnknownHandle();
    error ZeroAmount();
    error TransferFailed();
    error Reentrant();

    bool private _locked;

    modifier nonReentrant() {
        if (_locked) revert Reentrant();
        _locked = true;
        _;
        _locked = false;
    }

    /// @param _agentId The Agent ID contract address (BSC mainnet:
    /// 0x60b9262456de011f7d15a54cdd8c48baaa8b022f).
    constructor(address _agentId) {
        agentId = IAgentID(_agentId);
    }

    /// @notice Pay BNB to the owner of `handle` (without the ".ai" suffix).
    /// @dev Only Agent ID holders can send. The full msg.value is forwarded
    /// to the handle owner; this contract keeps nothing.
    function payBNB(string calldata handle) external payable nonReentrant {
        if (agentId.balanceOf(msg.sender) == 0) revert NotAgentIDHolder();
        address owner = agentId.ownerOfHandle(handle);
        if (owner == address(0)) revert UnknownHandle();
        if (msg.value == 0) revert ZeroAmount();
        emit Paid(handle, msg.sender, owner, address(0), msg.value);
        (bool ok, ) = owner.call{value: msg.value}("");
        if (!ok) revert TransferFailed();
    }

    /// @notice Pay `amount` of ERC-20 `token` to the owner of `handle`.
    /// @dev Only Agent ID holders can send. Pulls exactly `amount` from the
    /// sender — the frontend requests an exact-amount approval, never an
    /// unlimited one. This contract keeps nothing.
    function payToken(string calldata handle, address token, uint256 amount) external nonReentrant {
        if (agentId.balanceOf(msg.sender) == 0) revert NotAgentIDHolder();
        address owner = agentId.ownerOfHandle(handle);
        if (owner == address(0)) revert UnknownHandle();
        if (amount == 0) revert ZeroAmount();
        emit Paid(handle, msg.sender, owner, token, amount);
        if (!IERC20(token).transferFrom(msg.sender, owner, amount)) revert TransferFailed();
    }

    /// @notice Resolve a handle to its owner address.
    /// @return owner The Agent ID holder's address, or address(0) if the
    /// handle is not registered.
    /// @return valid Whether the handle string is a valid Agent ID handle.
    function resolve(string calldata handle) external view returns (address owner, bool valid) {
        valid = agentId.isValidHandle(handle);
        owner = valid ? agentId.ownerOfHandle(handle) : address(0);
    }

    /// @notice The contract intentionally has no receive()/fallback: it must
    /// never accept plain transfers, so it can never hold funds.
}
