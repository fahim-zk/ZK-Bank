use poseidon::poseidon2;
mod merkleTree;

fn main (
    // public inputs
    root: pub Field,
    nullifier_hash: pub Field,
    recipient: pub Field,

    // private inputs
    nullifier: Field,
    secret: Field,
    merklePath: [Field; 20],
    is_even: [bool; 20]
) {
    // compute the commitment Poseidon(nullifier, secret)
    let commit: Field = poseidon2::Poseidon2::hash([nullifier, secret],  2);
    // check the nullifer matches the nullifer hash
    let computed_null_hash: Field = poseidon2::Poseidon2::hash([nullifier], 1);
    assert(computed_null_hash == nullifier_hash);

    // check that the commitment is in the merkle tree 
    let computed_root: Field = merkleTree::compute_merkle_root(commit, merklePath, is_even);
    assert(computed_root == root);

    // let recipient_binding: Field = recipient * recipient;
    // assert(recipient_binding == recipient);

}