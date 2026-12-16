const fs = require('fs');
const crypto = require('crypto');
const root='build/nm-final-art-qa/';
function functions(file) {
 const source=fs.readFileSync(file,'utf8').replace(/\r/g,'');
 const items=[...source.matchAll(/^(?:static )?func ([^(]+)\(/gm)];
 return Object.fromEntries(items.map((item,i)=>[item[1],source.slice(item.index,i+1<items.length?items[i+1].index:source.length).trim()]));
}
const result={};
for(const file of ['main.gd','macedonia.gd','macedonia_scenery.gd','macedonia_combat.gd']) {
 const old=functions(root+file), current=functions(file);
 result[file]={changed:Object.keys(old).filter(k=>old[k]!==current[k]),added:Object.keys(current).filter(k=>!old[k]),unchanged:Object.keys(old).filter(k=>old[k]===current[k]).length};
}
const allowed={'main.gd':['draw_boss_25d'],'macedonia.gd':['warm_art','draw_enemy','draw_boss'],'macedonia_scenery.gd':['draw'],'macedonia_combat.gd':['draw_warning']};
for(const file in result) {
 const unexpected=result[file].changed.filter(k=>!allowed[file].includes(k));
 if(unexpected.length || result[file].added.length) throw Error(`Unexpected gameplay change ${file}: ${unexpected}`);
}
// Explicitly protect all original stats, city/coordinate assignments and names.
const nmBefore=fs.readFileSync(root+'macedonia.gd','utf8').replace(/\r/g,'');
const nmAfter=fs.readFileSync('macedonia.gd','utf8').replace(/\r/g,'');
const constant = (source,key) => source.slice(source.indexOf('const '+key),source.indexOf('\nstatic var meshes'));
if(constant(nmBefore,'FIRST')!==constant(nmAfter,'FIRST')) throw Error('Campaign constants changed');
fs.writeFileSync(root+'function-parity.json',JSON.stringify(result,null,2));
console.log(JSON.stringify(result));
const regressions=[['campaign-regression.log','baseline-campaign.log'],['cities-regression.log','baseline-cities.log'],['readability-regression.log','baseline-readability.log']];
const failures=log=>fs.readFileSync(root+log,'utf8').split(/\r?\n/).filter(line=>line.startsWith('FAIL:')).sort();
const comparison=regressions.map(([current,baseline])=>({current,baseline,current_failure_count:failures(current).length,baseline_failure_count:failures(baseline).length,same_failures:JSON.stringify(failures(current))===JSON.stringify(failures(baseline))}));
fs.writeFileSync(root+'regression-baseline-comparison.json',JSON.stringify(comparison,null,2));
console.log(JSON.stringify(comparison));
