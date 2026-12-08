// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import "./Intent.sol";
contract IntentSettler {
    // Mapping at storage slot zero. Value is the solver address, padded to 32 bytes.
    mapping(bytes32=>address) public fulfilled;
    uint256 private locked=1;
    event Filled(bytes32 indexed id,address indexed solver);
    function fill(IntentLib.Intent calldata i,address sourceVault,bytes calldata signature) external {
        require(locked==1,"reentrant");locked=2;
        require(i.destinationChainId==block.chainid && i.settler==address(this) && i.sourceChainId!=block.chainid,"route");
        require(block.timestamp<=i.fillDeadline && i.destinationAmount>0 && i.recipient!=address(0) && i.recipient!=msg.sender,"invalid fill");
        bytes32 id=IntentLib.digest(i,sourceVault);
        require(IntentLib.recover(id,signature)==i.user && fulfilled[id]==address(0),"authorization");
        fulfilled[id]=msg.sender;
        IERC20 t=IERC20(i.destinationToken); uint256 beforeBalance=t.balanceOf(i.recipient);
        require(t.transferFrom(msg.sender,i.recipient,i.destinationAmount),"transfer");
        require(t.balanceOf(i.recipient)-beforeBalance==i.destinationAmount,"unsupported token");
        locked=1; emit Filled(id,msg.sender);
    }
}
