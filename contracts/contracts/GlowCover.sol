// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
// GlowCover — USDC insurance pool
contract GlowCover {
    address public owner;
    mapping(address => uint256) public coverage;
    mapping(address => uint256) public premiums;
    struct Claim { address claimant; uint256 amount; uint256 yes; uint256 no; bool resolved; bool paid; }
    Claim[] public claims;
    mapping(uint256 => mapping(address => bool)) public voted;
    event CoverBought(address indexed user, uint256 premium, uint256 coverage);
    event ClaimFiled(uint256 indexed id, address claimant, uint256 amount);
    event ClaimResolved(uint256 indexed id, bool paid);
    constructor() { owner = msg.sender; }
    modifier onlyOwner() { require(msg.sender == owner, "Not owner"); _; }
    function buyCover() external payable {
        require(msg.value > 0, "Zero premium");
        premiums[msg.sender]  += msg.value;
        coverage[msg.sender]  += msg.value * 10;
        emit CoverBought(msg.sender, msg.value, msg.value * 10);
    }
    function fileClaim(uint256 amount) external {
        require(coverage[msg.sender] >= amount, "Exceeds coverage");
        claims.push(Claim(msg.sender, amount, 0, 0, false, false));
        emit ClaimFiled(claims.length - 1, msg.sender, amount);
    }
    function vote(uint256 claimId, bool approve) external {
        require(premiums[msg.sender] > 0, "Not a member");
        require(!voted[claimId][msg.sender], "Already voted");
        voted[claimId][msg.sender] = true;
        if (approve) claims[claimId].yes++;
        else         claims[claimId].no++;
    }
    function resolve(uint256 claimId) external onlyOwner {
        Claim storage c = claims[claimId];
        require(!c.resolved, "Already resolved");
        c.resolved = true;
        if (c.yes > c.no && address(this).balance >= c.amount) {
            c.paid = true;
            coverage[c.claimant] -= c.amount;
            payable(c.claimant).transfer(c.amount);
        }
        emit ClaimResolved(claimId, c.paid);
    }
    function claimCount() external view returns (uint256) { return claims.length; }
}