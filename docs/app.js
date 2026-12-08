// HandlePay frontend — static, no server, no QR-code login, no session storage.
// Talks only to the user's injected wallet (window.ethereum) and to BSC (chain 56).

// Deployed on BNB Chain mainnet 2026-11-18.
const HANDLEPAY_ADDRESS = "0xaa4a4d72b31abb7a4f7824213419de4a4d4da3f4";
const AGENT_ID_ADDRESS = "0x60b9262456de011f7d15a54cdd8c48baaa8b022f";
const USDT_ADDRESS = "0x55d398326f99059fF775485246999027B3197955";
const BSC_CHAIN_ID = 56n;

const HANDLEPAY_ABI = [
  "function payBNB(string calldata handle) external payable",
  "function payToken(string calldata handle, address token, uint256 amount) external",
  "function resolve(string calldata handle) external view returns (address owner, bool valid)",
  "function agentId() external view returns (address)",
];
const AGENT_ID_ABI = [
  "function balanceOf(address account) external view returns (uint256)",
];
const ERC20_ABI = [
  "function approve(address spender, uint256 amount) external returns (bool)",
  "function allowance(address owner, address spender) external view returns (uint256)",
];

const $ = (id) => document.getElementById(id);
const statusEl = $("status");

let provider = null;
let signer = null;
let userAddress = null;
let resolved = null; // { handle, owner, token, amountWei }

function setStatus(msg, isWarn) {
  statusEl.textContent = msg;
  statusEl.className = isWarn ? "warn" : "";
}

function normHandle(raw) {
  let h = (raw || "").trim().toLowerCase();
  if (h.endsWith(".ai")) h = h.slice(0, -3);
  return h;
}

$("connectBtn").onclick = async () => {
  try {
    if (!window.ethereum) {
      setStatus("No injected wallet found. Install a browser wallet extension and reload.", true);
      return;
    }
    provider = new ethers.BrowserProvider(window.ethereum);
    const network = await provider.getNetwork();
    if (network.chainId !== BSC_CHAIN_ID) {
      setStatus(`Wrong network (chain ${network.chainId}). Please switch your wallet to BNB Chain (56).`, true);
      return;
    }
    await provider.send("eth_requestAccounts", []);
    signer = await provider.getSigner();
    userAddress = await signer.getAddress();
    $("accountLine").textContent = `Connected: ${userAddress}`;
    $("resolveBtn").disabled = false;
    // Sender must hold an Agent ID to pay.
    const agentId = new ethers.Contract(AGENT_ID_ADDRESS, AGENT_ID_ABI, provider);
    const bal = await agentId.balanceOf(userAddress);
    if (bal === 0n) {
      setStatus("Connected, but this address holds no Agent ID — only Agent ID holders can send with HandlePay.", true);
    } else {
      setStatus("Connected. Enter a handle, token and amount, then resolve it.");
    }
  } catch (e) {
    setStatus(`Connection failed: ${e.shortMessage || e.message}`, true);
  }
};

$("resolveBtn").onclick = async () => {
  try {
    if (HANDLEPAY_ADDRESS === "0x0000000000000000000000000000000000000000") {
      setStatus("HandlePay is not deployed yet — the contract address is still a placeholder.", true);
      return;
    }
    const handle = normHandle($("handle").value);
    const amountStr = $("amount").value.trim();
    const tokenChoice = $("token").value;
    if (!handle) { setStatus("Enter a recipient handle first.", true); return; }
    if (!amountStr || isNaN(Number(amountStr)) || Number(amountStr) <= 0) {
      setStatus("Enter an amount greater than 0.", true);
      return;
    }
    const amountWei = ethers.parseUnits(amountStr, 18); // BNB and BSC USDT are both 18 decimals
    const hp = new ethers.Contract(HANDLEPAY_ADDRESS, HANDLEPAY_ABI, provider);
    setStatus(`Resolving "${handle}" on-chain…`);
    const [owner, valid] = await hp.resolve(handle);
    if (!valid) { setStatus(`"${handle}" is not a valid Agent ID handle.`, true); return; }
    if (owner === ethers.ZeroAddress) {
      setStatus(`"${handle}" is not registered to any Agent ID holder.`, true);
      return;
    }
    resolved = { handle, owner, token: tokenChoice, amountWei };
    $("showHandle").textContent = handle + ".ai";
    $("showRecipient").textContent = owner;
    const agentId = new ethers.Contract(AGENT_ID_ADDRESS, AGENT_ID_ABI, provider);
    const ownerBal = await agentId.balanceOf(owner);
    $("holderLine").textContent = ownerBal > 0n
      ? "Recipient holds an Agent ID. (verified on-chain)"
      : "Warning: recipient holds no Agent ID right now.";
    $("recipientBox").style.display = "block";
    setStatus(`Resolved. ${amountStr} ${tokenChoice} will go to ${owner}. Review it above, then press Pay and confirm in your wallet.`);
  } catch (e) {
    setStatus(`Resolve failed: ${e.shortMessage || e.message}`, true);
  }
};

$("payBtn").onclick = async () => {
  try {
    if (!resolved || !signer) { setStatus("Resolve a handle first.", true); return; }
    const hp = new ethers.Contract(HANDLEPAY_ADDRESS, HANDLEPAY_ABI, signer);
    let tx;
    if (resolved.token === "BNB") {
      setStatus("Confirm the payment in your wallet…");
      tx = await hp.payBNB(resolved.handle, { value: resolved.amountWei });
    } else {
      // Exact-amount approval only — never unlimited.
      const usdt = new ethers.Contract(USDT_ADDRESS, ERC20_ABI, signer);
      setStatus("Step 1 of 2: confirm the exact-amount token approval in your wallet…");
      const approveTx = await usdt.approve(HANDLEPAY_ADDRESS, resolved.amountWei);
      await approveTx.wait();
      setStatus("Step 2 of 2: confirm the payment in your wallet…");
      tx = await hp.payToken(resolved.handle, USDT_ADDRESS, resolved.amountWei);
    }
    setStatus(`Transaction sent: ${tx.hash}. Waiting for confirmation…`);
    const receipt = await tx.wait();
    setStatus(`Paid! ${resolved.amountWei.toString()} wei of ${resolved.token} to ${resolved.handle}.ai (${resolved.owner}). Tx ${receipt.hash} — see bscscan.com/tx/${receipt.hash}`);
    resolved = null;
    $("recipientBox").style.display = "none";
  } catch (e) {
    setStatus(`Payment failed or rejected: ${e.shortMessage || e.message}`, true);
  }
};
