const fs=require('fs');
const root='build/podgorica-final-art-qa/';
const allowed={'main.gd':['draw_campaign_background','_draw'],'brimstone.gd':['draw_background'],'cached_combat_art.gd':['armor']};
function functions(path) {
 const s=fs.readFileSync(path,'utf8').replace(/\r/g,'');
 const matches=[...s.matchAll(/^(?:static )?func ([^(]+)\(/gm)];
 return Object.fromEntries(matches.map((m,i)=>[m[1],s.slice(m.index,i+1<matches.length?matches[i+1].index:s.length).trim()]));
}
const result={};
for(const file in allowed) {
 const a=functions(root+file),b=functions(file);
 const changed=Object.keys(a).filter(k=>a[k]!==b[k]);
 const unexpected=changed.filter(k=>!allowed[file].includes(k));
 if(unexpected.length) throw Error('Unexpected gameplay change '+file+': '+unexpected);
 result[file]={changed,unchanged:Object.keys(a).filter(k=>a[k]===b[k]).length};
}
const a=fs.readFileSync(root+'brimstone.gd','utf8').replace(/\r/g,'');
const b=fs.readFileSync('brimstone.gd','utf8').replace(/\r/g,'');
const constants=s=>s.slice(s.indexOf('const LEVEL'),s.indexOf('static func wave_spec'));
if(constants(a)!==constants(b)) throw Error('Survival duration/wave constants changed');
fs.writeFileSync(root+'function-parity.json',JSON.stringify(result,null,2));
console.log(JSON.stringify(result));
