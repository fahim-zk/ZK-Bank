import {Barretenberg, Fr} from "@aztec/bb.js";
import {ethers} from "ethers";

export default async function generateCommit(): Promise<string> {

    // initialize the barretenberg library
    const bb = await Barretenberg.new();
    // geenrate the nullifier and the secret from the random fn in the Field
    const nullifier = Fr.random();
    const secret = Fr.random();

    const commit: Fr = await bb.poseidon2Hash([nullifier, secret]);

    const result = ethers.AbiCoder.defaultAbiCoder().encode(
        ["bytes32", "bytes32", "bytes32"],
        [commit.toString(), nullifier.toString(), secret.toString()]

    )
    return result;


}

(async () => {
    generateCommit()
    .then((result) => {
        process.stdout.write(result);
        process.exit(0);
    })
    .catch((error) => {
        console.error(error);
        process.exit(1);
    });
}) ();

