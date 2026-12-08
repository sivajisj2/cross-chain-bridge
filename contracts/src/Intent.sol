// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
library IntentLib {
    struct Intent {
        address user;
        address sourceToken;
        address destinationToken;
        address recipient;
        address settler;
        uint256 sourceChainId;
        uint256 destinationChainId;
        uint256 sourceAmount;
        uint256 destinationAmount;
        uint256 nonce;
        uint256 fillDeadline;
        uint256 refundDeadline;
    }
    bytes32 internal constant TYPEHASH = keccak256("Intent(address user,address sourceToken,address destinationToken,address recipient,address settler,uint256 sourceChainId,uint256 destinationChainId,uint256 sourceAmount,uint256 destinationAmount,uint256 nonce,uint256 fillDeadline,uint256 refundDeadline)");
    function hash(Intent calldata i) internal pure returns (bytes32) {
        return keccak256(abi.encode(TYPEHASH,i));
    }
    function digest(Intent calldata i,address vault) internal pure returns (bytes32) {
        bytes32 domain = keccak256(abi.encode(keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),keccak256("AegisIntent"),keccak256("1"),i.sourceChainId,vault));
        return keccak256(abi.encodePacked(hex"1901",domain,hash(i)));
    }
    function recover(bytes32 d,bytes calldata sig) internal pure returns(address signer) {
        require(sig.length == 65,"signature length");
        bytes32 r; bytes32 s; uint8 v;
        assembly { r := calldataload(sig.offset) s := calldataload(add(sig.offset,32)) v := byte(0,calldataload(add(sig.offset,64))) }
        require(uint256(s)<=0x7fffffffffffffffffffffffffffffff5d576e7357a4501ddfe92f46681b20a0 && (v==27 || v==28),"signature malleability");
        signer=ecrecover(d,v,r,s); require(signer!=address(0),"invalid signature");
    }
}
interface IERC20 {
    function balanceOf(address) external view returns(uint256);
    function transfer(address,uint256) external returns(bool);
    function transferFrom(address,address,uint256) external returns(bool);
}
interface IReceiptVerifier {
    function verify(uint256 chainId,address settler,bytes32 id,address solver,bytes calldata proof) external view returns(bool);
}
