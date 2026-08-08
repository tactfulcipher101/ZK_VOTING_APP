fn main(
    // === PRIVATE INPUTS (known only to the voter) ===
    voter_secret_key: Field,
    sibling_hashes: [Field; 20],
    i_am_left_child: [Field; 20],

    // === PUBLIC INPUTS ===
    expected_merkle_root: pub Field,
    election_identifier: pub Field,
    candidate_selection: pub Field,
) -> pub Field {
    // --- STEP 1: Recompute the voter's leaf commitment ---
    let mut current_node_hash = std::hash::pedersen_hash([voter_secret_key]);

    // --- STEP 2: Walk up the tree, one level per loop iteration ---
    for i in 0..20 {
        assert(i_am_left_child[i] * (i_am_left_child[i] - 1) == 0);

        let (left, right) = if i_am_left_child[i] == 1 {
            (current_node_hash, sibling_hashes[i])
        } else {
            (sibling_hashes[i], current_node_hash)
        };

        current_node_hash = std::hash::pedersen_hash([left, right]);
    }

    // --- STEP 3: Enforce the recomputed root matches the public root ---
    assert(current_node_hash == expected_merkle_root);

    // --- STEP 4: Enforce the vote is for a valid candidate (0, 1, or 2) ---
    assert(candidate_selection as u32 < 3);

    // --- STEP 5: Return the nullifier as the proof's public output ---
    std::hash::pedersen_hash([voter_secret_key, election_identifier])
}

#[test]
fn compute_test_witness() {
    // Four pretend voters, arbitrary secret keys
    let secret0 = 111;
    let secret1 = 222; // <-- this will be OUR voter
    let secret2 = 333;
    let secret3 = 444;

    let leaf0 = std::hash::pedersen_hash([secret0]);
    let leaf1 = std::hash::pedersen_hash([secret1]);
    let leaf2 = std::hash::pedersen_hash([secret2]);
    let leaf3 = std::hash::pedersen_hash([secret3]);

    let node_a = std::hash::pedersen_hash([leaf0, leaf1]);
    let node_b = std::hash::pedersen_hash([leaf2, leaf3]);
    let real_root = std::hash::pedersen_hash([node_a, node_b]);

    println("leaf0");
    println(leaf0);
    println("leaf1 (our voter's commitment)");
    println(leaf1);
    println("node_a");
    println(node_a);
    println("node_b");
    println(node_b);
    println("real_root (only 2 levels deep)");
    println(real_root);

    // Our circuit always walks 20 levels, so we pad the remaining
    // 18 levels with sibling=0, flag=0 ("sibling is the left child,
    // I keep being the right child") -- this just extends the SAME
    // real tree upward with predictable, known hashes so our test
    // values will actually satisfy the 20-level circuit.
    let mut current = real_root;
    for _i in 0..18 {
        current = std::hash::pedersen_hash([0, current]);
    }

    println("expected_merkle_root (after padding to 20 levels)");
    println(current);

    let election_identifier = 1;
    let nullifier = std::hash::pedersen_hash([secret1, election_identifier]);
    println("expected_nullifier (this circuit's expected return value)");
    println(nullifier);
}
