// Reproduce legacy test failures against the exact code saved before this art pass.
const fs=require('fs');
const root='build/nm-final-art-qa/';
const baseline=root+'baseline/';
fs.mkdirSync(baseline,{recursive:true});
const modules=['main.gd','macedonia.gd','macedonia_scenery.gd','macedonia_combat.gd'];
for(const name of modules) {
 let source=fs.readFileSync(root+name,'utf8');
 for(const module of modules) source=source.split('res://'+module).join('res://'+baseline+module);
 fs.writeFileSync(baseline+name,source);
}
for(const name of ['macedonia_test.gd','macedonia_cities_test.gd']) {
 let source=fs.readFileSync('tests/'+name,'utf8');
 for(const module of modules) source=source.split('res://'+module).join('res://'+baseline+module);
 fs.writeFileSync(baseline+name,source);
}
console.log('Isolated baseline written; production files unchanged.');
const chain=['nm_readability_test.gd','nm_readability_suite.gd','debug_campaign_parity_suite.gd','gameplay_polish_suite.gd'];
for(const name of chain) {
 let source=fs.readFileSync('tests/'+name,'utf8');
 for(const module of modules) source=source.split('res://'+module).join('res://'+baseline+module);
 for(const test of chain) source=source.split('res://tests/'+test).join('res://'+baseline+test);
 fs.writeFileSync(baseline+name,source);
}
