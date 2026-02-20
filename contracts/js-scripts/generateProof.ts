import {Barretenberg, Fr, UltraHonkBackend} from "@aztec/bb.js";
import {ethers} from "ethers";
import {Noir} from "@noir-lang/noir_js";
import fs from "fs";
import path from "path";

import {merkleTree} from "./merkleTree.js";

const circuit = JSON.parse(
                    fs.readFileSync(
                        path.resolve(
                            __dirname, "../../circuits/target/circuits.json"
                        ), "utf8"
                    ));

    
export default async function generateProof() {

    const bb = await Barretenberg.new();
    const cli_inputs = process.argv.slice(2);

    const nullifier = Fr.fromString(cli_inputs[0]);
    const secret = Fr.fromString(cli_inputs[1]);
    const nullifierHash = await bb.poseidon2Hash([nullifier]);
    const commit = await bb.poseidon2Hash([nullifier, secret]);
    const recipient = cli_inputs[2];

    const leaves = cli_inputs.slice(3);
    const tree = await merkleTree(leaves);
    const merkelProof = tree.proof(tree.getIndex(commit.toString()));
    
    
    
    try {
        const noir = new Noir(circuit);
        const honk = new UltraHonkBackend(circuit.bytecode, {threads: 1});

        //    // public inputs
        // root: pub Field,
        // nullifier_hash: pub Field,
        // recipient: pub Field,

        // // private inputs
        // nullifier: Field,
        // secret: Field,
        // merklePath: [Field; 20],
        // is_even: [bool; 20]
        const inputs = {
            //pub inputs
            root: merkelProof.root.toString(),
            nullifier_hash: nullifierHash.toString(),
            recipient: recipient,

            // private inputs
            nullifier: nullifier.toString(),
            secret: secret.toString(),
            merklePath: merkelProof.pathElements.map(i => i.toString()),
            is_even: merkelProof.pathIndices.map(i => i % 2 ==0),

        };
        const {witness} = await noir.execute(inputs);
        const originalLog = console.log;
        console.log = () => {}; // Suppress Noir's output
        const { proof, publicInputs } = await honk.generateProof(witness, {keccak: true});
        console.log = originalLog; // Restore the original logs
        const result = ethers.AbiCoder.defaultAbiCoder().encode(
            ["bytes", "bytes32[]"],
            [proof, publicInputs]
        

        );
        return result;


    } catch (error) {
        console.log(error);
        throw error;
    }

}                     


(async () => {
    generateProof()
    .then((result) => {
        process.stdout.write(result);
        process.exit(0);
    })
    .catch((error) => {
        console.error(error);
        process.exit(1);
    })
})();

