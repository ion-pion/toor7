const N7 = 7;
const LCM154 = 154;
const MU = 154;

function mod7(v){ return ((v % N7) + N7) % N7; }

function makeRotation(axis, steps) {
  const s = mod7(steps);
  return function(x, y, z) {
    if(axis === 'X') return [x, mod7(y + s), mod7(z + s)];
    if(axis === 'Y') return [mod7(x + s), y, mod7(z + s)];
                     return [mod7(x + s), mod7(y + s), z];
  };
}

// Fibonacci mod 7, period 16: 0,1,1,2,3,5,1,6,0,6,6,5,4,2,6,1
const FIB7 = [0,1,1,2,3,5,1,6,0,6,6,5,4,2,6,1];

function opalPhase(step) {
  const p = [1,3,5,7,11];
  return p.reduce((acc, pr) => acc ^ (step % pr), step);
}

function makeLCG(seed) {
  let s = (seed ^ 0xdeadbeef) >>> 0;
  return () => { s = (Math.imul(1664525, s) + 1013904223) >>> 0; return s / 4294967296; };
}

function gaussSeed(mu, sigma, rng) {
  let u=0, v=0;
  while(!u) u=rng(); while(!v) v=rng();
  return mu + sigma * Math.sqrt(-2*Math.log(u)) * Math.cos(2*Math.PI*v);
}

// ═══════════════════════════════════════════════════════
//  ILYRIUM CRYPTO CORE
// ═══════════════════════════════════════════════════════

// FNV-1a 32bit
function fnv1a(h, data) {
  const FNV_PRIME = 0x01000193;
  for(const b of data) {
    h = Math.imul(h ^ b, FNV_PRIME) >>> 0;
  }
  return h;
}

// Key derivation: cuburi + salt (public) + trajectory (secret)
function deriveKeySeed(cubState, saltBytes, trajectory) {
  let h = 0x811c9dc5; // FNV offset
  // Cube config (secret)
  cubState.slice(1).forEach((c, i) => {
    const cData = [c.axis.charCodeAt(0) * 31 + c.steps * 127, i * 7 + 3];
    h = fnv1a(h, cData);
  });
  // Salt (public — prevents precomputed tables)
  h = fnv1a(h, saltBytes);
  // Trajectory (secret — massive key expansion)
  trajectory.forEach(([x,y,z], i) => {
    h = fnv1a(h, [x*49+y*7+z, i*17+3]);
  });
  return h;
}

// Core keystream byte — CBC variant
// cbcPrev: previous ciphertext byte (or iv[0] for byte 0)
function rolerByte_ILYRIUM(byteIdx, rotations, cbcPrev, iv, keySeed) {
  // Position + CBC chain + IV all feed into seed
  let seed = (keySeed ^ (byteIdx * 2654435761) >>> 0) >>> 0;
  seed = (seed ^ (cbcPrev * 1664525 + 1013904223)) >>> 0;
  seed = (seed ^ (iv[byteIdx % iv.length] * 6364136223)) >>> 0;

  const rng = makeLCG(seed);

  // Starting Z₇³ position perturbed by IV and CBC
  let x = mod7(byteIdx % 7 + iv[byteIdx % 16] % 7);
  let y = mod7((byteIdx >> 1) % 7 + iv[(byteIdx + 1) % 16] % 7 + cbcPrev % 7);
  let z = mod7((byteIdx >> 2) % 7 + iv[(byteIdx + 2) % 16] % 7);

  let acc = 0;
  for(let step = 0; step < LCM154; step++) {
    const cubIdx = step % 6;
    if(cubIdx < rotations.length) {
      [x, y, z] = rotations[cubIdx](x, y, z);
    }
    // Gaussian sigma scales with step phase
    const sigma = 3 + (step % 7) * 0.7 + (cbcPrev % 7) * 0.3;
    const g = gaussSeed(MU, sigma, rng);
    const perturb = Math.round(Math.abs(g)) % N7;
    x = mod7(x + perturb);
    y = mod7(y + ((opalPhase(step) >> 1) & 3));
    z = mod7(z + ((step * 3 + 1) % N7));
    acc ^= (x * 49 + y * 7 + z);
  }
  return acc & 0xFF;
}

// CBC Encrypt — returns ciphertext bytes only (no IV/Salt prefix here)
function encrypt_ILYRIUM(plainBytes, cubState, iv, salt, trajectory) {
  const keySeed = deriveKeySeed(cubState, salt, trajectory);
  const rotations = cubState.slice(1).map(c => makeRotation(c.axis, c.steps));
  const enc = [];
  let cbcPrev = iv[0]; // CBC init from IV

  for(let i = 0; i < plainBytes.length; i++) {
    const kByte = rolerByte_ILYRIUM(i, rotations, cbcPrev, iv, keySeed);
    // XOR plain with keystream and IV layer
    const cipherByte = (plainBytes[i] ^ kByte ^ iv[i % iv.length]) & 0xFF;
    enc.push(cipherByte);
    cbcPrev = cipherByte; // CBC CHAIN: next byte depends on this
  }
  return enc;
}

// CBC Decrypt
function decrypt_ILYRIUM(cipherBytes, cubState, iv, salt, trajectory) {
  const keySeed = deriveKeySeed(cubState, salt, trajectory);
  const rotations = cubState.slice(1).map(c => makeRotation(c.axis, c.steps));
  const plain = [];
  let cbcPrev = iv[0]; // Same CBC init

  for(let i = 0; i < cipherBytes.length; i++) {
    const kByte = rolerByte_ILYRIUM(i, rotations, cbcPrev, iv, keySeed);
    const plainByte = (cipherBytes[i] ^ kByte ^ iv[i % iv.length]) & 0xFF;
    plain.push(plainByte);
    cbcPrev = cipherBytes[i]; // CBC: use CIPHERTEXT for next (same as encrypt)
  }
  return plain;
}

// Format: [IV 32hex][SALT 16hex][CIPHER ...]
function packOutput(iv, salt, cipherBytes) {
  const ivHex  = iv.map(b => b.toString(16).padStart(2,'0')).join('');
  const saltHex = salt.map(b => b.toString(16).padStart(2,'0')).join('');
  const ciphHex = cipherBytes.map(b => b.toString(16).padStart(2,'0')).join('');
  return ivHex + saltHex + ciphHex;
}

function unpackInput(hex) {
  hex = hex.trim();
  if(hex.length < 48) return null; // 32+16 prefix minimum
  const iv   = [];
  const salt = [];
  for(let i=0;i<16;i++) iv.push(parseInt(hex.slice(i*2,i*2+2),16));
  for(let i=0;i<8;i++)  salt.push(parseInt(hex.slice(32+i*2,32+i*2+2),16));
  const ciphHex = hex.slice(48);
  const cipher = [];
  for(let i=0;i<ciphHex.length;i+=2) cipher.push(parseInt(ciphHex.slice(i,i+2),16));
  return {iv, salt, cipher};
}


function generateTrajectory(n, seedBytes) {
  const nodes = []; let x = seedBytes[0] % 7, y = seedBytes[1] % 7, z = seedBytes[2] % 7; nodes.push([x, y, z]);
  for(let i = 1; i < n; i++) { const f = FIB7[i % 16]; x = mod7(x + f + 2); y = mod7(y + seedBytes[(i*2) % seedBytes.length] % 7 + 1); z = mod7(z + FIB7[(i+3) % 16]); nodes.push([x, y, z]); }
  return nodes;
}
module.exports={encrypt_ILYRIUM,decrypt_ILYRIUM,packOutput,generateTrajectory,deriveKeySeed};
