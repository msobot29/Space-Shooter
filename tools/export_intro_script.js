// Exports the exact authoritative English narration and cue timings for recording.
const fs = require('fs');
const data = JSON.parse(fs.readFileSync('assets/cinematic_intro/timeline.en.json','utf8'));
const stamp = t => {
  const ms=Math.round(t*1000), h=Math.floor(ms/3600000), m=Math.floor(ms/60000)%60, s=Math.floor(ms/1000)%60;
  return [h,m,s].map(n=>String(n).padStart(2,'0')).join(':')+','+String(ms%1000).padStart(3,'0');
};
let script = '# Captain recording cue sheet\n\n'+data.voice_direction+'\n\n';
script += 'Final original human performance is still required. No synthetic actor imitation is supplied.\n\n';
script += 'Deliver 23 clean mono WAV files (44.1 or 48 kHz, PCM 16-bit), named n01.wav through n23.wav in this folder. No music, room reverb, leading count-in or embedded fades. Maintain consistent level and clean room tone.\n\n';
script += 'These times describe the 120-second subtitle fallback. Recorded clip lengths are measured at load time; subsequent cues and scene ends shift later when necessary. Edit timeline.en.json to refine pauses. Keep scenes 6–8 free of campaign spoilers.\n\n';
let start=0, number=0, srt='';
for(const scene of data.scenes) {
  script += `## ${scene.title} / ${stamp(start).replace(',','.') }\n\n`;
  for(const cue of scene.cues) {
    number++;
    const at=stamp(start+cue.at), end=stamp(start+cue.end);
    script+=`**${cue.id}.wav** — ${at} → ${end}\n\n${cue.text}\n\n`;
    let text=cue.text;
    if(text.length>75) {
      let split=text.indexOf(' ',Math.floor(text.length*.5));
      if(split>0) text=text.slice(0,split)+'\n'+text.slice(split+1);
    }
    srt+=`${number}\n${at} --> ${end}\n${text}\n\n`;
  }
  start+=scene.duration;
}
fs.writeFileSync('assets/cinematic_intro/audio/narration/README.md',script);
fs.writeFileSync('assets/cinematic_intro/narration.en.srt',srt);
console.log(`Exported ${number} exact narration cues and English SRT.`);
