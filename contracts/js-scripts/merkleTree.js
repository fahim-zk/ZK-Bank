import { Barretenberg, Fr } from '@aztec/bb.js';

async function hashLeftRight(left, right) {
  const bb = await Barretenberg.new();
  const frLeft = Fr.fromString(left);
  const frRight = Fr.fromString(right);
  const hash = await bb.poseidon2Hash([frLeft, frRight]);
  return hash.toString();
}

export class PoseidonTree {
  constructor(levels, zeros) {
    if (zeros.length < levels + 1) {
      throw new Error("Not enough zero values provided for the given tree height.");
    }
    this.levels = levels;
    this.hashLeftRight = hashLeftRight;
    this.storage = new Map();
    this.zeros = zeros;
    this.totalLeaves = 0;
  }

  async init(defaultLeaves = []) {
    if (defaultLeaves.length > 0) {
      this.totalLeaves = defaultLeaves.length;

      defaultLeaves.forEach((leaf, index) => {
        this.storage.set(PoseidonTree.indexToKey(0, index), leaf);
      });

      for (let level = 1; level <= this.levels; level++) {
        const numNodes = Math.ceil(this.totalLeaves / (2 ** level));
        for (let i = 0; i < numNodes; i++) {
          const left = this.storage.get(PoseidonTree.indexToKey(level - 1, 2 * i)) || this.zeros[level - 1];
          const right = this.storage.get(PoseidonTree.indexToKey(level - 1, 2 * i + 1)) || this.zeros[level - 1];
          const node = await this.hashLeftRight(left, right);
          this.storage.set(PoseidonTree.indexToKey(level, i), node);
        }
      }
    }
  }

  static indexToKey(level, index) {
    return `${level}-${index}`;
  }

  getIndex(leaf) {
    for (const [key, value] of this.storage.entries()) {
      if (value === leaf && key.startsWith('0-')) {
        return parseInt(key.split('-')[1]);
      }
    }
    return -1;
  }

  root() {
    return this.storage.get(PoseidonTree.indexToKey(this.levels, 0)) || this.zeros[this.levels];
  }

  proof(index) {
    const leaf = this.storage.get(PoseidonTree.indexToKey(0, index));
    if (!leaf) throw new Error("leaf not found");

    const pathElements = [];
    const pathIndices = [];

    this.traverse(index, (level, currentIndex, siblingIndex) => {
      const sibling = this.storage.get(PoseidonTree.indexToKey(level, siblingIndex)) || this.zeros[level];
      pathElements.push(sibling);
      pathIndices.push(currentIndex % 2);
    });

    return {
      root: this.root(),
      pathElements,
      pathIndices,
      leaf,
    };
  }

  async insert(leaf) {
    const index = this.totalLeaves;
    await this.update(index, leaf, true);
    this.totalLeaves++;
  }

  async update(index, newLeaf, isInsert = false) {
    if (!isInsert && index >= this.totalLeaves) {
      throw Error("Use insert method for new elements.");
    } else if (isInsert && index < this.totalLeaves) {
      throw Error("Use update method for existing elements.");
    }

    const keyValueToStore = [];
    let currentElement = newLeaf;

    await this.traverseAsync(index, async (level, currentIndex, siblingIndex) => {
      const sibling = this.storage.get(PoseidonTree.indexToKey(level, siblingIndex)) || this.zeros[level];
      const [left, right] = currentIndex % 2 === 0 ? [currentElement, sibling] : [sibling, currentElement];
      keyValueToStore.push({ key: PoseidonTree.indexToKey(level, currentIndex), value: currentElement });
      currentElement = await this.hashLeftRight(left, right);
    });

    keyValueToStore.push({ key: PoseidonTree.indexToKey(this.levels, 0), value: currentElement });
    keyValueToStore.forEach(({ key, value }) => this.storage.set(key, value));
  }

  traverse(index, fn) {
    let currentIndex = index;
    for (let level = 0; level < this.levels; level++) {
      const siblingIndex = currentIndex % 2 === 0 ? currentIndex + 1 : currentIndex - 1;
      fn(level, currentIndex, siblingIndex);
      currentIndex = Math.floor(currentIndex / 2);
    }
  }

  async traverseAsync(index, fn) {
    let currentIndex = index;
    for (let level = 0; level < this.levels; level++) {
      const siblingIndex = currentIndex % 2 === 0 ? currentIndex + 1 : currentIndex - 1;
      await fn(level, currentIndex, siblingIndex);
      currentIndex = Math.floor(currentIndex / 2);
    }
  }
}

const ZERO_VALUES = [
  "0x0f462b4b6c73eb2efeca5d4a445cf5f9de936e3e25ba84602d9d75de0349f083",
  "0x04d4ada8351c3131885c8547e8cf8cbac9e8ea58fce02a7024e1e75d369e1bc2",
  "0x211a67b0417eb312567297b34ef184f133e2ec7d8916020c82d3d8aa7cd406bf",
  "0x2a4fcefe30b2f9174c27bf83d150f3c5f41e64aee9bd3be92cd7b727ae437341",
  "0x021a454e02fcb837513f302596e38e60d97942ca54786948a2629b9cab322ce2",
  "0x0e32bb8b39aa2f80dc9d10b7cbb5e49cae7667f33299f4427b4a9e02d578f15f",
  "0x026a270b6e481b8908027fad3f40540b53bfa260effd04951c93dbcafe6abaaf",
  "0x29325a5d8bb87888059520eeaf9687f68c3fd0d74b2b241f1dd338bba6aa840a",
  "0x13d265ad05cb94ff8b48097f615433a34d53302ad510eefddf461896168317ba",
  "0x0020dde9c8ddb78769d31349890fd5ccb29d17af5bf7076bf83d8e1609e609b7",
  "0x039afb63bef968d14e230316f025892243446c0f6745ce69a4eca7bf7f72eb7a",
  "0x25ebdc379cb26379d8efc331a76e739c7f678a359e795e5b640fc92f158e5498",
  "0x13df265ae54c0c1712b1673230de62390bd64ceebf0d6638b630d997f51038dc",
  "0x19a4005badd0a722d166f7d5995fd98c8008dd26aa1ee7a0ffbfd43c605ff4fa",
  "0x2efdcb11504716a3e0d604a4811852c46f020d131d562a55dfae86ddfb5a8266",
  "0x172edbb4617040fa8645bcd3d2fd02b2a437151e93c56841227ba4b429eac081",
  "0x23cfda6f93383cca6babe40debea1396f488b6930113b6817d10f5993c4e190a",
  "0x1e021405c7f510d0ea1a04f683d96b1dbb3330c268ad7f53fbb8ec45c0086541",
  "0x0b7f5d7306ec3001b5f39424ff0b43a417f3c6d7216416ab983dca010c0688e6",
  "0x19a459b477c0e4f3cbacb7f2053b38ab809478fefbb70427a776be10ae549782",
  "0x103d8858c28615a9ccfa7e4a8a81cae83f7ae4fe97b866e5071da6eaeaefb7b7"
];

export async function merkleTree(leaves) {
  const TREE_HEIGHT = 20;
  const tree = new PoseidonTree(TREE_HEIGHT, ZERO_VALUES);

  // Initialize tree with no leaves (all zeros)
  await tree.init();

  // Insert some leaves (from input)
  for (const leaf of leaves) {
    await tree.insert(leaf);
  }

  return tree;
}