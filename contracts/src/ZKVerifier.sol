// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import "./Intent.sol";
interface IFinalizedRoots {
    function isFinalized(uint256 chainId,bytes32 stateRoot) external view returns(bool);
}
interface IStorageProof {
    // Implementation MUST verify the exact statement, including account and storage MPT paths.
    function verify(bytes32 root,address account,bytes32 slot,bytes32 value,bytes calldata proof) external view returns(bool);
}
contract ZKVerifier is IReceiptVerifier {
    IFinalizedRoots public immutable roots;
    IStorageProof public immutable storageProof;
    constructor(IFinalizedRoots r,IStorageProof p) {
        require(address(r).code.length>0 && address(p).code.length>0,"missing adapters");
        roots=r;storageProof=p;
    }
    function verify(uint256 chainId,address settler,bytes32 id,address solver,bytes calldata data) external view returns(bool) {
        if(solver==address(0)) return false;
        (bytes32 root,bytes memory proof)=abi.decode(data,(bytes32,bytes));
        if(!roots.isFinalized(chainId,root)) return false;
        return storageProof.verify(root,settler,keccak256(abi.encode(id,uint256(0))),bytes32(uint256(uint160(solver))),proof);
    }
}
// Safe default until real chain-specific adapters are available.
contract DisabledRoots is IFinalizedRoots {
    function isFinalized(uint256,bytes32) external pure returns(bool){return false;}
}
contract DisabledProof is IStorageProof {
    function verify(bytes32,address,bytes32,bytes32,bytes calldata) external pure returns(bool){return false;}
}
