// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Poseidon2, Field} from "@poseidon/src/Poseidon2.sol";

contract ImTree is Poseidon2 {

    Poseidon2 public immutable i_hasher;
    
    uint32 public immutable i_depth; 
    uint32 public constant ROOT_HIST_SIZE = 30;
    uint32 public s_nextLeafIndexAdded = 0;
    uint32 public s_rootIndexToFill = 0;

    mapping(uint256 => bytes32) public s_root;
    mapping(uint32 => bytes32) public s_cachedSubTree;

    error ImTree__DepthShouldBeGreaterThanZero();
    error ImTree__DepthShouldBeLessThan32();
    error ImTree__LevelOutOfBounds(uint256 level);
    error ImTree__MerkleTreeFull(uint32 nextLeafIndexAdded);

    constructor (uint32 _depth, Poseidon2 _hasher) {
        if(_depth == 0) {
            revert ImTree__DepthShouldBeGreaterThanZero();
        }
        if (_depth >= 32) {
            revert ImTree__DepthShouldBeLessThan32();
        }
        i_depth = _depth;
        i_hasher = _hasher;

        // initialize the tree with zeros(precompute all the zero subtrees)
        // store all the initial root in the storage
        s_root[0] = zeros(_depth); // store the ID zero root as the zero depth tree
    }

    function _insert(bytes32 _leaf) internal returns (uint32 insertedIndex) {
        // add the leaf to the tree incremental merkle tree
        uint32 _nextLeafIndexAdded = s_nextLeafIndexAdded;
         // check that the index of the leaf being added is within the max index
        if(_nextLeafIndexAdded == uint32(2) ** i_depth) {
            revert ImTree__MerkleTreeFull(_nextLeafIndexAdded);
        }

        // figure out if the index is even  
         // do all of this all the way up the tree   
         uint32 LeafIndexToFill = _nextLeafIndexAdded;
         bytes32 HashToFill = _leaf;
         bytes32 left;
         bytes32 right;
        for (uint32 i = 0; i < i_depth; i++) {
            if (LeafIndexToFill % 2 == 0) {
                 // - if even, we need to put it on the left of the hash and a zero tree on the right
                left = HashToFill;
                right = zeros(i);
                s_cachedSubTree[i] = HashToFill;  // store the result as a cached sub tree
            } else {
                   // if odd, we need the leaf to be on the right and cached subtree of the left
                left = s_cachedSubTree[i];
                right = HashToFill;   
       

            }
            // do the hash
            HashToFill = Field.toBytes32(i_hasher.hash_2(Field.toField(left), Field.toField(right)));
            // update the LeafIndexToFill
            LeafIndexToFill = LeafIndexToFill / 2;

        }
        // upadate the root in the storage to the most recent hash
        uint32 newRootIndexToFill = (s_rootIndexToFill + 1) % ROOT_HIST_SIZE;
        s_rootIndexToFill = newRootIndexToFill;
        s_root[newRootIndexToFill] = HashToFill;
        //increment the next leaf index
        s_nextLeafIndexAdded = _nextLeafIndexAdded + 1;
        return _nextLeafIndexAdded;


   
    }

    function isKnownRoot(bytes32 _root) public  view returns(bool) {
        // prevent the scenaro of zero root being considered as a valid root
        if(_root == bytes32(0)) {
            return false;
        }
        // check if the root matches one in the s_root mapping
        uint32 _rootIndexToFill = s_rootIndexToFill;
        uint32 i = _rootIndexToFill;
        do {

            if(_root == s_root[i]) {
                return true;
            }
            if(i == 0) {
                i = ROOT_HIST_SIZE;
            }
            i--;
            
        } while ( i != _rootIndexToFill);
        return false;
        
    }

    function zeros(uint32 i) public pure returns (bytes32) {
        if (i == 0) return(0x0f462b4b6c73eb2efeca5d4a445cf5f9de936e3e25ba84602d9d75de0349f083);
        else if(i == 1) return (0x04d4ada8351c3131885c8547e8cf8cbac9e8ea58fce02a7024e1e75d369e1bc2);
        else if(i == 2) return (0x211a67b0417eb312567297b34ef184f133e2ec7d8916020c82d3d8aa7cd406bf);
        else if(i == 3) return (0x2a4fcefe30b2f9174c27bf83d150f3c5f41e64aee9bd3be92cd7b727ae437341);
        else if(i == 4) return (0x021a454e02fcb837513f302596e38e60d97942ca54786948a2629b9cab322ce2);
        else if(i == 5) return (0x0e32bb8b39aa2f80dc9d10b7cbb5e49cae7667f33299f4427b4a9e02d578f15f);
        else if(i == 6) return (0x026a270b6e481b8908027fad3f40540b53bfa260effd04951c93dbcafe6abaaf);
        else if(i == 7) return (0x29325a5d8bb87888059520eeaf9687f68c3fd0d74b2b241f1dd338bba6aa840a);
        else if(i == 8) return (0x13d265ad05cb94ff8b48097f615433a34d53302ad510eefddf461896168317ba);
        else if(i == 9) return (0x0020dde9c8ddb78769d31349890fd5ccb29d17af5bf7076bf83d8e1609e609b7);
        else if(i == 10) return (0x039afb63bef968d14e230316f025892243446c0f6745ce69a4eca7bf7f72eb7a);
        else if(i == 11) return (0x25ebdc379cb26379d8efc331a76e739c7f678a359e795e5b640fc92f158e5498);
        else if(i == 12) return (0x13df265ae54c0c1712b1673230de62390bd64ceebf0d6638b630d997f51038dc);
        else if(i == 13) return (0x19a4005badd0a722d166f7d5995fd98c8008dd26aa1ee7a0ffbfd43c605ff4fa);
        else if(i == 14) return (0x2efdcb11504716a3e0d604a4811852c46f020d131d562a55dfae86ddfb5a8266);
        else if(i == 15) return (0x172edbb4617040fa8645bcd3d2fd02b2a437151e93c56841227ba4b429eac081);
        else if(i == 16) return (0x23cfda6f93383cca6babe40debea1396f488b6930113b6817d10f5993c4e190a);
        else if(i == 17) return (0x1e021405c7f510d0ea1a04f683d96b1dbb3330c268ad7f53fbb8ec45c0086541);
        else if(i == 18) return (0x0b7f5d7306ec3001b5f39424ff0b43a417f3c6d7216416ab983dca010c0688e6);
        else if(i == 19) return (0x19a459b477c0e4f3cbacb7f2053b38ab809478fefbb70427a776be10ae549782);
        else if(i == 20) return (0x103d8858c28615a9ccfa7e4a8a81cae83f7ae4fe97b866e5071da6eaeaefb7b7);
        else if(i == 21) return (0x12cfd1d3de098b8de743c18c78605ee4dd1b77e84c63642b784a0e3867d4663f);
        else if(i == 22) return (0x0af64584acea6a82c2cc3819a46022c93253fe0d9ff3541f980d5f2cd4041dce);
        else if(i == 23) return (0x285d3cb150e44731cef023ca0193c5ca4e8045b687841cd17f959fc1b3b32c64);
        else if(i == 24) return (0x19692060f87ff4aec6d73770c461ffff98fb2074de5d8a2093879c0f7aac627b);
        else if(i == 25) return (0x173530f6d6b6ffd4d509efad3f818db0e5e75dbf1da1bec89eeb010d9571d962);
        else if(i == 26) return (0x1a34ef3b130bf936945a6592e127d463ac5c367cb4a0287358a876fbbafa1a41);
        else if(i == 27) return (0x1f4e1c272c844f65b6ffc84b46a0acddeaf670d21f055708b06ca47c8e59a56d);
        else if(i == 28) return (0x20a0a026267f57fa47c11c99f8398f8b4e22caabf7ccdfb05235d5ea6aec461c);
        else if(i == 29) return (0x11e87c7335a02fe37b01aa94c4fd2490c7607c552c57204c5a426aab5277c00b);
        else if(i == 30) return (0x12f5deea4b7fcf749877d67fbb7743ab776d7a21ce7b6b2f1d9ea007f51b6771);
        else if(i == 31) return (0x0420d6195a6c8fef7b4aa99cab8616b1d468f0d5047d1c7eea660c7b1a5d74c8);
        else revert ImTree__LevelOutOfBounds(i);

    }

}