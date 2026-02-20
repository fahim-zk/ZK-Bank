// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ImTree, Poseidon2} from "./imtree.sol";
import {IVerifier} from "./verifier.sol";

contract PrivateBank is ImTree {

        ///////////////////////////////////////////////////  
        ////////////// ////////////////////////////////////
                 /// @notice State Variables 
        ////////////////////////////////////////////////////
        ////////////////////////////////////////////////////

    IVerifier public immutable i_ver;
    uint256 public constant DENOMINATION = 1 ether;

    mapping(bytes32 => bool) public  s_commits; // maping to store whether commits has been stored
    mapping(bytes32 => bool) public s_nullifierHashes; // mapping to store whether nullifier hash has been used before


    event Deposit(bytes32 indexed commit, uint32  leafIndex, uint256 timestamp);
    event Withdrawal(address indexed recipient, bytes32 nullifierHash);



        ///////////////////////////////////////////////////  
        ////////////// ////////////////////////////////////
                 /// @notice Errors          
        ////////////////////////////////////////////////////
        ////////////////////////////////////////////////////

    error PrivateBank__CommitAlreadyAdded(bytes32 commit);
    error PrivateBank__IncorrectDenomination(uint256 SentAmount, uint256 expectedAmount);
    error PrivateBank__InvalidRoot(bytes32 root);
    error PrivateBank__InvalidNullifierHash(bytes32 nullifierHash);
    error PrivateBank__InvalidProof();
    error PrivateBank__PaymentFailed(address recipient, uint256 amount);

   
        ///////////////////////////////////////////////////  
        ////////////// ////////////////////////////////////
                 /// @notice Constructor 
        ////////////////////////////////////////////////////
        ////////////////////////////////////////////////////

    constructor(IVerifier _ver, uint32 _treeDepth, Poseidon2 _hasher) ImTree(_treeDepth, _hasher) {
        i_ver = _ver;
    }


    /// @notice deposit funds into the PrivateBank
    /// @param _commit the poseidon commitment of the nullifier and the secret
    function deposit(bytes32 _commit) external payable {
        // check if the commit has already be used to prevent commits being added twice
        if(s_commits[_commit]) {
            revert PrivateBank__CommitAlreadyAdded(_commit);
        }
        // allow the user to send the Eth and and is of fixed correct denomination
        if(msg.value != DENOMINATION) {
            revert PrivateBank__IncorrectDenomination(msg.value, DENOMINATION);
        }
        // add the commit structure to a data structure containing all of the commits
        uint32 insertedIndex = _insert(_commit);
        s_commits[_commit] = true;
        emit Deposit(_commit, insertedIndex, block.timestamp);
    }

    /// @notice withdraw funds from the bank in a private manner
    /// @param _proof the snark proof that the user has to show the right to withdraw
    function withdraw(
        bytes memory _proof, 
        bytes32 _root,
        bytes32 _nullifierHash,
        address payable _recipient
    ) external {
        //check that the root used in the proof matches the on-chain root
        if(!isKnownRoot(_root)) {
            revert PrivateBank__InvalidRoot(_root);
        }
         // check that the nulllifer hash has not been used b4
        if(s_nullifierHashes[_nullifierHash]) {
            revert PrivateBank__InvalidNullifierHash(_nullifierHash);
        } 

         
        bytes32[] memory pubInputs = new bytes32[](3);
        pubInputs[0] = _root;
        pubInputs[1] = _nullifierHash;
        pubInputs[2] = bytes32(uint256(uint160(address(_recipient))));  

          // check whether the proo is valid by calling the verifier contarct
        if(!i_ver.verify(_proof, pubInputs)) {
            revert PrivateBank__InvalidProof();
        }  
        s_nullifierHashes[_nullifierHash] = true; 
      
       
        // send them the funds
        (bool success, ) = payable(_recipient).call{value: DENOMINATION}("");
        if(!success) {
            revert PrivateBank__PaymentFailed(_recipient, DENOMINATION);
        }
        emit Withdrawal(_recipient, _nullifierHash);
    }
}