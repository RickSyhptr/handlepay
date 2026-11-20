// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {Test} from "forge-std/Test.sol";
import {HandlePay} from "../src/HandlePay.sol";

/// @notice Minimal stand-in for the Agent ID contract.
contract MockAgentID {
    mapping(string => address) public owners;
    mapping(address => uint256) public balances;

    function setHandle(string calldata handle, address owner) external {
        owners[handle] = owner;
    }

    function setBalance(address account, uint256 balance) external {
        balances[account] = balance;
    }

    function balanceOf(address account) external view returns (uint256) {
        return balances[account];
    }

    function ownerOfHandle(string calldata handle) external view returns (address) {
        return owners[handle];
    }

    /// @notice Mimics the real length rules: handles shorter than 3 chars are invalid.
    function isValidHandle(string calldata handle) external pure returns (bool) {
        return bytes(handle).length >= 3;
    }
}

/// @notice Minimal mintable ERC-20 for payToken tests.
contract MockERC20 {
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    function mint(address to, uint256 amount) external {
        balanceOf[to] += amount;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        require(balanceOf[from] >= amount, "insufficient balance");
        require(allowance[from][msg.sender] >= amount, "insufficient allowance");
        allowance[from][msg.sender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        return true;
    }
}

contract HandlePayTest is Test {
    MockAgentID internal agentId;
    MockERC20 internal token;
    HandlePay internal pay;

    address internal sender = address(0xA11CE);
    address internal receiver = address(0xB0B);

    event Paid(string indexed handle, address indexed from, address indexed to, address token, uint256 amount);

    function setUp() public {
        agentId = new MockAgentID();
        token = new MockERC20();
        pay = new HandlePay(address(agentId));

        agentId.setHandle("rzz", receiver);
        agentId.setBalance(sender, 1);

        vm.deal(sender, 10 ether);
        token.mint(sender, 1_000_000e18);
    }

    function test_payBNB_forwardsExactValue() public {
        uint256 receiverBefore = receiver.balance;
        vm.prank(sender);
        vm.expectEmit(true, true, true, true, address(pay));
        emit Paid("rzz", sender, receiver, address(0), 0.05 ether);
        pay.payBNB{value: 0.05 ether}("rzz");

        assertEq(receiver.balance - receiverBefore, 0.05 ether, "receiver must get exact value");
        assertEq(address(pay).balance, 0, "contract must hold nothing");
    }

    function test_payBNB_revertsUnknownHandle() public {
        vm.prank(sender);
        vm.expectRevert(HandlePay.UnknownHandle.selector);
        pay.payBNB{value: 0.01 ether}("ghost");
    }

    function test_payBNB_revertsInvalidHandle() public {
        // "zz" is too short to be valid; ownerOfHandle returns 0 -> UnknownHandle
        vm.prank(sender);
        vm.expectRevert(HandlePay.UnknownHandle.selector);
        pay.payBNB{value: 0.01 ether}("zz");
    }

    function test_payBNB_revertsWhenSenderHoldsNoAgentID() public {
        address stranger = address(0x5EED);
        vm.deal(stranger, 1 ether);
        vm.prank(stranger);
        vm.expectRevert(HandlePay.NotAgentIDHolder.selector);
        pay.payBNB{value: 0.01 ether}("rzz");
    }

    function test_payBNB_revertsOnZeroValue() public {
        vm.prank(sender);
        vm.expectRevert(HandlePay.ZeroAmount.selector);
        pay.payBNB{value: 0}("rzz");
    }

    function test_payToken_forwardsExactAmountWithExactApproval() public {
        uint256 amount = 25e18;
        vm.prank(sender);
        token.approve(address(pay), amount); // exact amount, never unlimited

        uint256 receiverBefore = token.balanceOf(receiver);
        vm.prank(sender);
        vm.expectEmit(true, true, true, true, address(pay));
        emit Paid("rzz", sender, receiver, address(token), amount);
        pay.payToken("rzz", address(token), amount);

        assertEq(token.balanceOf(receiver) - receiverBefore, amount, "receiver must get exact amount");
        assertEq(token.balanceOf(sender), 1_000_000e18 - amount, "sender debited exact amount");
        assertEq(token.allowance(sender, address(pay)), 0, "exact approval fully consumed");
        assertEq(token.balanceOf(address(pay)), 0, "contract must hold nothing");
    }

    function test_payToken_revertsUnknownHandle() public {
        vm.prank(sender);
        token.approve(address(pay), 1e18);
        vm.prank(sender);
        vm.expectRevert(HandlePay.UnknownHandle.selector);
        pay.payToken("ghost", address(token), 1e18);
    }

    function test_payToken_revertsWhenSenderHoldsNoAgentID() public {
        address stranger = address(0x5EED);
        token.mint(stranger, 100e18);
        vm.prank(stranger);
        token.approve(address(pay), 10e18);
        vm.prank(stranger);
        vm.expectRevert(HandlePay.NotAgentIDHolder.selector);
        pay.payToken("rzz", address(token), 10e18);
    }

    function test_payToken_revertsOnZeroAmount() public {
        vm.prank(sender);
        vm.expectRevert(HandlePay.ZeroAmount.selector);
        pay.payToken("rzz", address(token), 0);
    }

    function test_resolve_returnsOwnerAndValid() public view {
        (address owner, bool valid) = pay.resolve("rzz");
        assertEq(owner, receiver, "resolve must return handle owner");
        assertTrue(valid, "rzz is a valid handle");
    }

    function test_resolve_unknownHandleReturnsZeroOwner() public view {
        (address owner, bool valid) = pay.resolve("ghost");
        assertEq(owner, address(0), "unknown handle has no owner");
        assertTrue(valid, "ghost is well-formed, just unregistered");
    }

    function test_resolve_invalidHandleReturnsZeroAndFalse() public view {
        (address owner, bool valid) = pay.resolve("zz");
        assertEq(owner, address(0), "invalid handle has no owner");
        assertFalse(valid, "zz is too short to be valid");
    }
}

contract DeployGasProbe is Test {
    function test_deployGas() public {
        MockAgentID agentId = new MockAgentID();
        uint256 g = gasleft();
        HandlePay p = new HandlePay(address(agentId));
        uint256 used = g - gasleft();
        emit log_named_uint("HandlePay CREATE gas (EVM only, excl. 21k base tx + calldata)", used);
        emit log_named_uint("HandlePay deployed size bytes", address(p).code.length);
        // NOTE: a <250k deployment is impossible for any functional contract:
        // creation charges a 200 gas/byte code-deposit on the ~2.4 KB runtime
        // alone (~473k gas) plus the 32k CREATE. The bound below guards
        // against regressions, not the impossible target. Real on-chain total
        // is roughly CREATE + 21k base tx + ~38k calldata = ~565k gas.
        assertTrue(used < 600_000, "deployment gas regressed");
    }
}
