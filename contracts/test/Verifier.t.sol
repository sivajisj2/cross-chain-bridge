// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import "../src/ZKVerifier.sol";
contract VerifierTest {
    function testDisabledRootRejects() public {
        ZKVerifier v=new ZKVerifier(new DisabledRoots(),new DisabledProof());
        require(!v.verify(31338,address(1),bytes32(uint256(2)),address(3),abi.encode(bytes32(uint256(4)),hex"")),"accepted disabled root");
    }
    function testFuzzDisabledProofRejects(bytes32 root,address account,bytes32 slot,bytes32 value,bytes calldata proof) public {
        DisabledProof p=new DisabledProof();
        require(!p.verify(root,account,slot,value,proof),"accepted disabled proof");
    }
}
