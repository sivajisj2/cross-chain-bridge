// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import "./Intent.sol";
contract EscrowVault {
    struct Deposit { address user; address token; uint256 amount; uint256 destinationChain; address settler; uint256 refundDeadline; uint8 status; }
    mapping(bytes32=>Deposit) public deposits;
    mapping(address=>mapping(uint256=>bool)) public usedNonce;
    IReceiptVerifier public immutable verifier;
    address public immutable destinationSettler;
    uint256 public immutable destinationChain;
    uint256 private locked=1;
    event IntentCreated(bytes32 indexed id, IntentLib.Intent intent);
    event Settled(bytes32 indexed id,address indexed solver);
    event Refunded(bytes32 indexed id);
    modifier guard(){require(locked==1,"reentrant");locked=2;_;locked=1;}
    constructor(IReceiptVerifier v,uint256 chain,address settler){require(address(v).code.length>0 && chain!=block.chainid && settler!=address(0),"config");verifier=v;destinationChain=chain;destinationSettler=settler;}
    function open(IntentLib.Intent calldata i,bytes calldata signature) external guard returns(bytes32 id){
        require(i.sourceChainId==block.chainid && i.destinationChainId==destinationChain && i.settler==destinationSettler,"route");
        require(i.user!=address(0)&&i.recipient!=address(0)&&i.sourceAmount>0&&i.destinationAmount>0,"intent");
        require(i.fillDeadline>block.timestamp && i.refundDeadline>=i.fillDeadline+1 days,"deadline");
        id=IntentLib.digest(i,address(this));
        require(IntentLib.recover(id,signature)==i.user && !usedNonce[i.user][i.nonce],"authorization");
        usedNonce[i.user][i.nonce]=true;
        deposits[id]=Deposit(i.user,i.sourceToken,i.sourceAmount,i.destinationChainId,i.settler,i.refundDeadline,1);
        IERC20 t=IERC20(i.sourceToken); uint256 beforeBalance=t.balanceOf(address(this));
        require(t.transferFrom(i.user,address(this),i.sourceAmount),"transfer");
        require(t.balanceOf(address(this))-beforeBalance==i.sourceAmount,"unsupported token");
        emit IntentCreated(id,i);
    }
    function claim(bytes32 id,address solver,bytes calldata proof) external guard {
        Deposit storage d=deposits[id]; require(d.status==1 && block.timestamp<d.refundDeadline && solver!=address(0),"inactive");
        require(verifier.verify(d.destinationChain,d.settler,id,solver,proof),"invalid proof");
        d.status=2; require(IERC20(d.token).transfer(solver,d.amount),"transfer"); emit Settled(id,solver);
    }
    function refund(bytes32 id) external guard {
        Deposit storage d=deposits[id]; require(d.status==1 && block.timestamp>=d.refundDeadline,"not refundable");
        d.status=3; require(IERC20(d.token).transfer(d.user,d.amount),"transfer"); emit Refunded(id);
    }
}
