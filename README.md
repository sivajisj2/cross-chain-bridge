# AegisIntent

Experimental cross-chain intent settlement protocol. Not audited; do not deposit real assets.

Users authorize ERC-20 transfers with EIP-712 intents. Solvers fill destination orders and claim source escrow through a receipt verifier. The verifier must authenticate finalized destination state, contract identity, storage key and receipt value. A proof against an untrusted root is insufficient.

Development milestones: escrow and destination settlement; proof integration; solver; tests and deployment. ERC-7683 interoperability and ERC-4337 are future work until conformance is demonstrated.
