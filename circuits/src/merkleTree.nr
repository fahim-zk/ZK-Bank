use poseidon::poseidon2;

pub fn compute_merkle_root (
    leaf: Field,
    merklePath: [Field; 20],
    is_even: [bool; 20],

) -> Field {

    // temporary var to store the hash for the current level we are working on
    let mut hash: Field = leaf;

    // increment through the levels
    for i in 0..20 {
        let (left, right) = if is_even[i] {
            (hash, merklePath[i])
        } else {
            (merklePath[i], hash)
        };
        hash = poseidon2::Poseidon2::hash([left,right], 2);
    }

    hash
}