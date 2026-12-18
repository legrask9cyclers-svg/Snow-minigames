import {mkdirSync, writeFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {join} from 'node:path';

const sampleRate = 44100;
const target = fileURLToPath(new URL('./public/audio/',import.meta.url));
mkdirSync(target,{recursive:true});

function write(name, seconds, sample) {
  const count = Math.ceil(seconds*sampleRate);
  const wav = Buffer.alloc(44+count*2);
  wav.write('RIFF',0); wav.writeUInt32LE(wav.length-8,4);
  wav.write('WAVEfmt ',8); wav.writeUInt32LE(16,16);
  wav.writeUInt16LE(1,20); wav.writeUInt16LE(1,22);
  wav.writeUInt32LE(sampleRate,24); wav.writeUInt32LE(sampleRate*2,28);
  wav.writeUInt16LE(2,32); wav.writeUInt16LE(16,34);
  wav.write('data',36); wav.writeUInt32LE(count*2,40);
  for(let i=0;i<count;i++) wav.writeInt16LE(Math.round(Math.max(-1,Math.min(1,sample(i/sampleRate,i)))*32760),44+i*2);
  writeFileSync(join(target,name),wav);
}

const tau = 2*Math.PI;
const tone = (f,t) => Math.sin(tau*f*t);
const bell = (f,t) => t<0 ? 0 : (tone(f,t)+.36*tone(f*2.004,t)+.12*tone(f*3.01,t))*Math.min(1,t/.009)*Math.exp(-t*5.5);

// An original light, icy motif. There is no recorded or generated speech.
const progression = [[146.83,220,293.66],[130.81,196,261.63],[116.54,174.61,233.08],[130.81,196,293.66]];
const melody = [587.33,659.25,880,659.25,523.25,587.33,783.99,659.25];
write('winter-bed.wav',40,t=>{
  const measure = Math.floor(t/3.2)%progression.length;
  const beat = Math.floor(t/.8);
  const age = t-beat*.8;
  const pad = progression[measure].reduce((sum,f)=>sum+tone(f,t)*.024+tone(f*2.001,t)*.006,0);
  const lead = bell(melody[beat%melody.length],age)*.09;
  const envelope = Math.min(1,t/.65)*Math.min(1,(40-t)/1.5);
  return (pad+lead)*envelope;
});
write('countdown.wav',.32,t=>bell(932.33,t)*.34*Math.max(0,1-t/.32));
write('go.wav',.9,t=>(bell(587.33,t)+bell(739.99,t-.035)+bell(880,t-.07))*.21);
write('winner.wav',1.55,t=>(bell(587.33,t)+bell(739.99,t-.08)+bell(880,t-.16)+bell(1174.66,t-.26))*.14);

let noiseSeed=6042026;
let previous=0;
write('ice-crack.wav',.7,t=>{
  noiseSeed=(Math.imul(noiseSeed,1664525)+1013904223)>>>0;
  const white=noiseSeed/4294967296*2-1;
  const highs=white-previous*.72; previous=white;
  let impulse=0;
  for(const start of [.02,.056,.103,.19]) {
    const age=t-start;
    if(age>=0) impulse+=Math.exp(-age*36)*Math.min(1,age/.003);
  }
  const rattle=(.17*tone(1080,t)+.10*tone(1735,t)+.06*tone(2840,t))*Math.exp(-t*7);
  return (highs*.22*impulse+rattle)*Math.min(1,t/.004);
});
