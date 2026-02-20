// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {PrivateBank} from "../src/bank.sol";
import {HonkVerifier} from "../src/verifier.sol";
import {Test, console} from "forge-std/Test.sol";
import {Poseidon2} from "@poseidon/src/Poseidon2.sol";


contract BankTest is Test {
    PrivateBank public bk;
    HonkVerifier public ver;
    Poseidon2 public hasher;

    address public recipient = makeAddr("recipient");
    
    bytes32[] public leaves;
    bytes32 commit;
    bytes32 nullifier;
    bytes32 secret;
    bytes proof;
    bytes32[] pubInputs;

  
    // bytes memory _proof = _getProof(_nullifier, _secret, _recipient, leaves);

    

    event Deposit(bytes32 indexed commit, uint32 leafIndex, uint256 timestamp);
    event Withdrawal(address indexed recipient, bytes32 nullifierHash);

    function setUp() public {
        // deploy the verifier contract
        ver = new HonkVerifier();
        // deploy the hasher contract
        hasher = new Poseidon2();
        // deploy the bank contract
        bk = new PrivateBank(ver, 20, hasher);

        (commit, nullifier, secret) = _getCommit();

        leaves = new bytes32[](1);
        leaves[0] = commit;

       
        (proof, pubInputs) = _getProof(nullifier, secret, recipient, leaves);

       

    }

    function _getCommit() public  returns(bytes32 _commit, bytes32 _nullifier, bytes32 _secret) {
        string[] memory inputs = new string[](3);
        inputs[0] = "npx";
        inputs[1] = "tsx";
        inputs[2] = "js-scripts/generateCommit.ts";
        // use ffi to run script in the CLI to generate the commitment
        bytes memory results = vm.ffi(inputs);
        // ABI decode the results to get the commitment
        (_commit, _nullifier, _secret) = abi.decode(results, (bytes32, bytes32, bytes32));

        return (_commit, _nullifier, _secret);

    }

    function _getProof(bytes32 _nullifier, bytes32 _secret, address _recipient, bytes32[] memory _leaves) public returns(bytes memory _proof, bytes32[] memory _pubInputs) {
        string[] memory inputs = new string[](6 + _leaves.length);
        inputs[0] = "npx";
        inputs[1] = "tsx";
        inputs[2] = "js-scripts/generateProof.ts";
        inputs[3] = vm.toString(_nullifier);
        inputs[4] = vm.toString(_secret);
        inputs[5] = vm.toString(bytes32(uint256(uint160(_recipient))));

        for (uint256 i = 0; i < _leaves.length; i++) {
            inputs[6 + i] = vm.toString(_leaves[i]);
        }

        // use ffi to run the scripts in the CLI create the proof
        bytes memory results = vm.ffi(inputs);
        // ABI decode the results to get the proof
        (_proof, _pubInputs) = abi.decode(results, (bytes, bytes32[]));

        return (_proof, _pubInputs);


    }

    function testMakeDeposit() public {
        // get the commitment and  make a deposit
        console.log("Commitment: ");
        console.logBytes32(commit);
        vm.expectEmit(true, false, false, true);
        emit Deposit(commit, 0, block.timestamp);
        bk.deposit{value: bk.DENOMINATION()}(commit);

    }

    function testMakeWithdrawal() public {
        // make a deposit first b4 withdrawing
        console.log("Commitment: ");
        console.logBytes32(commit);
        vm.expectEmit(true, false, false, true);
        emit Deposit(commit, 0, block.timestamp);
        bk.deposit{value: bk.DENOMINATION()}(commit);
        
        // bytes32[] memory leaves = new bytes32[](1);
        // leaves[0] = commit;
        // create a proof off-chain using the same CLI script but with different arguments to generate a proof for the withdrawal
        // console.log("Proof: ");
        // // console.logBytes(proof); 


        // make a withdrawl then
        assertTrue(ver.verify(proof, pubInputs));




    }
}

