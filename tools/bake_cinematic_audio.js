// Original offline score and sound design. No samples, recordings or dependencies.
// Run: node tools/bake_cinematic_audio.js
const fs = require('fs');
const path = require('path');
const timeline = JSON.parse(fs.readFileSync('assets/cinematic_intro/timeline.en.json', 'utf8'));
const rate = 32000;
const tau = Math.PI * 2;
const note = n => 440 * 2 ** ((n - 69) / 12);
const sin = (f,t) => Math.sin(tau*f*t);
const clamp = (v,a,b) => Math.max(a,Math.min(b,v));
let rng = 173029;
const noise = () => { rng = (Math.imul(rng,1664525)+1013904223) >>> 0; return rng/2147483648-1; };
function wav(file, seconds, render) {
  const frames = Math.ceil(seconds*rate), bytes = frames*4;
  const buffer = Buffer.alloc(44+bytes);
  buffer.write('RIFF',0); buffer.writeUInt32LE(36+bytes,4); buffer.write('WAVEfmt ',8);
  buffer.writeUInt32LE(16,16); buffer.writeUInt16LE(1,20); buffer.writeUInt16LE(2,22);
  buffer.writeUInt32LE(rate,24); buffer.writeUInt32LE(rate*4,28);
  buffer.writeUInt16LE(4,32); buffer.writeUInt16LE(16,34);
  buffer.write('data',36); buffer.writeUInt32LE(bytes,40);
  let peak = 0, energy = 0;
  for(let i=0;i<frames;i++) {
    const t=i/rate, edge=Math.min(clamp(t/.12,0,1),clamp((seconds-t)/.9,0,1));
    const [left,right]=render(t);
    for(let channel=0;channel<2;channel++) {
      const sample = clamp((channel===0?left:right)*edge,-.92,.92);
      peak=Math.max(peak,Math.abs(sample)); energy+=sample*sample;
      buffer.writeInt16LE(Math.round(sample*32767),44+i*4+channel*2);
    }
  }
  // Normalize each stem before the game's independent music/SFX faders.
  const gain = Math.min(6, .78 / Math.max(.001,peak));
  for(let offset=44;offset<buffer.length;offset+=2) {
    buffer.writeInt16LE(Math.round(clamp(buffer.readInt16LE(offset)*gain,-32767,32767)),offset);
  }
  fs.writeFileSync(file,buffer);
  return {file,seconds,peak:peak*gain,rms:Math.sqrt(energy/(frames*2))*gain,gain,rate,channels:2};
}
// Bespoke restrained D-minor motif, becoming F-major at the resistance reveal.
const chords = [[50,57,65],[46,53,62],[48,55,64],[45,52,61]];
const hopeChords = [[53,60,69],[48,55,64],[50,57,65],[46,53,62]];
const motif = [74,77,76,69,72,74,77,81];
const results=[];
for(let s=0;s<timeline.scenes.length;s++) {
 const scene=timeline.scenes[s], length=scene.duration+2;
 let low=0, smooth=0;
 results.push(wav(`assets/cinematic_intro/audio/${scene.id}-music.wav`,length,t=>{
   const global=t+s*12, beat=60/(s>=6?74:56), bar=beat*4;
   const chord=(s>=4?hopeChords:chords)[Math.floor(t/bar)%4];
   let pad=0;
   for(let j=0;j<3;j++) {
     const f=note(chord[j]);
     // Warm sustained bowed texture, gently detuned and slow tremolo.
     pad+=(sin(f,t)+.23*sin(f*2,t)+.12*sin(f*3,t)+.26*sin(f*1.0018,t))*.027;
   }
   const bowed=sin(note(chord[0]-12)*(1+.0018*Math.sin(t*5)),t)*(.05+.01*Math.sin(t*3));
   const hit=t%(beat*(s<2?2:1)), n=motif[(Math.floor(t/(beat*(s<2?2:1)))+s)%motif.length];
   const piano=(sin(note(n),hit)+.3*sin(note(n)*2.002,hit)+.12*sin(note(n)*3.995,hit))*Math.exp(-hit*2.4)*Math.min(1,hit*100)*.085;
   const tension=s>=1&&s<=3 ? sin(42,t)*.028+sin(44.4,t)*.018 : 0;
   const pulse=s>=6? sin(55,t)*Math.exp(-(t%beat)*9)*.06 : 0;
   const rise=s>=4? .9+.15*Math.min(1,t/length):.8;
   const v=(pad+bowed+piano+tension+pulse)*rise;
   return [v+.004*sin(130.8,global),v+.004*sin(131.1,global)];
 }));
 results.push(wav(`assets/cinematic_intro/audio/${scene.id}-ambience.wav`,length,t=>{
   const n=noise(); low=low*.995+n*.005; smooth=smooth*.92+n*.08;
   let v=0, accent=0;
   if(s===0) {
     v=smooth*(.10+.05*Math.sin(t*.6))+low*.16;
     // Brief gull-like chirps and distant bell partials, all synthesized.
     const bird=t%6;
     if(bird>.4&&bird<1.2) accent+=sin(1100+180*Math.sin(bird*11),t)*Math.sin((bird-.4)/.8*Math.PI)*.018;
     const bell=t%9;
     accent+=(sin(659,bell)+.35*sin(997,bell)+.2*sin(1539,bell))*Math.exp(-bell*.8)*.026;
   } else if(s===1) v=low*.5+(sin(31,t)+.4*sin(47,t))*.06+smooth*.025;
   else if(s===2||s===3) {
     const blast=(t+(s===3?2:0))%5.7;
     v=low*.30+smooth*.06;
     accent=(low*3+sin(43,t)*.08)*Math.exp(-blast*2.1)*Math.min(1,blast*45);
     if(s===3) accent+=sin(380+65*Math.sin(t*2.4),t)*Math.max(0,1-t/length)*.012;
   } else if(s===4) v=low*.10+smooth*.015+sin(78,t)*.009;
   else if(s===5) {
     v=low*.2+sin(58,t)*.025+sin(116,t)*.01;
     const spark=t%3.4;
     accent=n*.10*Math.max(0,1-Math.abs(spark-.9)*5);
     const clank=t%4.2;
     accent+=(sin(250,clank)+.3*sin(680,clank))*Math.exp(-clank*30)*.045;
   } else {
     const throttle=clamp(t/(s===6?8:3),0,1);
     v=low*(.20+.25*throttle)+smooth*.025+(sin(46,t)+.2*sin(92,t))*(.025+.05*throttle);
   }
   return [v+accent,(v+accent)*.94+smooth*.009];
 }));
}
fs.mkdirSync('build/cinematic-intro-qa',{recursive:true});
fs.writeFileSync('build/cinematic-intro-qa/audio-analysis.json',JSON.stringify(results,null,2));
console.log(`Created ${results.length} original stereo WAV assets; no external samples.`);
