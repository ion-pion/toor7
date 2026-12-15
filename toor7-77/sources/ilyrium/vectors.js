const C=require('./ilyrium_v1_core.js');
const cubes=[{axis:'X',steps:0},{axis:'Y',steps:1},{axis:'Z',steps:2},{axis:'X',steps:3},{axis:'Y',steps:4},{axis:'Z',steps:5},{axis:'X',steps:6}];
const iv=[...Array(16).keys()].map(i=>(i*37+11)&255), salt=[...Array(8).keys()].map(i=>(i*91+5)&255);
const tseed=[...Array(24).keys()].map(i=>(i*53+7)&255);
const traj=C.generateTrajectory(7,tseed);
const txt="E pur si torque. Toor7-77 + ILYRIUM in Oberon!";
const p=Array.from(Buffer.from(txt));
const c=C.encrypt_ILYRIUM(p,cubes,iv,salt,traj);
console.log(JSON.stringify(traj)); console.log(C.deriveKeySeed(cubes,salt,traj)>>>0);
console.log(C.packOutput(iv,salt,c));
// long vector: 3000 bytes of i*7
const p2=[...Array(3000).keys()].map(i=>(i*7)&255); const c2=C.encrypt_ILYRIUM(p2,cubes,iv,salt,traj);
let h=0x811c9dc5; for(const b of c2) h=Math.imul(h^b,0x01000193)>>>0; console.log(h);
