"""Local private v0.4 export. Never changes existing source files or saves."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parents[1]
QA = ROOT / 'build/windows-playtest-v04-qa'
SOURCE = QA / 'source'
OUT = ROOT / 'build/windows-playtest'
GODOT = ROOT / 'build/weapon-qa/godot/Godot_v4.7.2-stable_win64_console.exe'
TEMPLATE = ROOT / 'build/save-harness-fix-qa/templates/windows_debug_x86_64.exe'
EXE = OUT / 'AdriaticUprising_Playtest.exe'
PROFILE = 'AdriaticUprising/Playtest-v0.4'
TESTS = ('campaign_save', 'weapon_system', 'debug_level_select', 'debug_campaign_parity',
         'screen_wipe', 'brimstone_skill', 'brimstone_transition', 'survival_retry_shop',
         'campaign_density', 'combat_improvements', 'gameplay_polish', 'bosnia_flow',
         'serbian_roster', 'serbia', 'final_encounter', 'spawn_intro', 'resolution_viewport')

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def run(label, args, cwd=SOURCE, timeout=240):
    result = subprocess.run([str(x) for x in args], cwd=cwd, capture_output=True,
                            text=True, encoding='utf-8', errors='replace', timeout=timeout)
    output = result.stdout + result.stderr
    (QA / (label + '.log')).write_text(output, encoding='utf-8')
    print(label, 'exit=', result.returncode, flush=True)
    for line in output.splitlines():
        if re.search(r'QA:|COMPLETE:|FAIL:|SCRIPT ERROR:|Parse Error:|^ERROR:', line):
            print(line, flush=True)
    if result.returncode or re.search(r'SCRIPT ERROR:|Parse Error:|FAIL:|^ERROR:', output, re.M):
        raise RuntimeError(f'{label} failed; see {QA / (label + ".log")}')
    return output

def godot(label, *args):
    return run(label, [GODOT, '--headless', '--path', SOURCE,
                       '--log-file', QA / (label + '-engine.log'), *args])

def prepare():
    SOURCE.mkdir(parents=True, exist_ok=False)
    OUT.mkdir(parents=True, exist_ok=False)
    version = subprocess.check_output([str(GODOT), '--version'], text=True).strip()
    assert version.startswith('4.7.2.stable.'), version
    baseline = {str(p.relative_to(ROOT)): digest(p) for p in ROOT.iterdir() if p.is_file()}
    for folder in ('tests', 'tools', 'docs', 'packaging', '.github'):
        baseline.update({str(p.relative_to(ROOT)): digest(p) for p in (ROOT/folder).rglob('*') if p.is_file()})
    (QA/'original-files.json').write_text(json.dumps(baseline, indent=2), encoding='utf-8')
    (QA/'git-status-before.txt').write_bytes(subprocess.check_output(['git','status','--porcelain=v1','-uall'],cwd=ROOT))
    (QA/'stashes-before.txt').write_bytes(subprocess.check_output(['git','stash','list','--format=%H %gs'],cwd=ROOT))
    # Follow real resource references from the actual local main scene, including untracked work.
    pending = ['main.tscn']
    copied = set()
    while pending:
        name = pending.pop()
        if name in copied:
            continue
        assert '..' not in Path(name).parts and not name.startswith(('addons/','build/','tests/'))
        src = ROOT/name
        assert src.is_file(), f'Missing dependency {name}'
        dst = SOURCE/name
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src,dst)
        if src.with_suffix(src.suffix+'.uid').exists():
            shutil.copy2(src.with_suffix(src.suffix+'.uid'),dst.with_suffix(dst.suffix+'.uid'))
        copied.add(name)
        if src.suffix in ('.gd','.tscn','.tres'):
            pending.extend(re.findall(r'res://([^\s\"\']+)',src.read_text(encoding='utf-8')))
    assert {'final_encounter.gd','serbia.gd','debug_screen_wipe.gd','regular_tank_atlas.res'} <= copied
    config = (ROOT/'project.godot').read_text(encoding='utf-8')
    for section in ('autoload','editor_plugins'):
        config = re.sub(r'(?ms)^\['+section+r'\].*?(?=^\[|\Z)','',config)
    config = re.sub(r'(?m)^config/(?:use_custom_user_dir|custom_user_dir_name)=.*\n?','',config)
    config = config.replace('[application]', '[application]\nconfig/use_custom_user_dir=true\n'
                            f'config/custom_user_dir_name="{PROFILE}"\nconfig/version="0.4"')
    config = config.replace('window/stretch/mode="canvas_items"',
                            'window/stretch/mode="canvas_items"\nwindow/stretch/aspect="keep"')
    (SOURCE/'project.godot').write_text(config,encoding='utf-8')
    # Private-copy changes only: isolate controls too, and present the requested menu order.
    script = (SOURCE/'main.gd').read_text(encoding='utf-8')
    script = script.replace('const CONTROL_SAVE_FOLDER := "AdriaticUprising"',f'const CONTROL_SAVE_FOLDER := "{PROFILE}"')
    script = script.replace('func apply_debug_weapon(choice: int) -> void:\n',
        'func apply_debug_weapon(choice: int) -> void:\n'
        '\tif not DEBUG_SELECT.enabled() or choice < 0 or choice > 6: return\n'
        '\tget_debug_selector().capture()\n'
        '\tif choice >= 5: nm_weapons_unlocked = true # Only inside the captured private sandbox.\n')
    script = script.replace('if level <= CROATIA_FINAL_LEVEL and choice >= 3:',
        'if level <= CROATIA_FINAL_LEVEL and choice >= 3 and not debug_session_active():')
    script = script.replace('var locked: bool = (level <= CROATIA_FINAL_LEVEL and i in [3,4]) or (i >= 5 and not nm_weapons_unlocked)',
        'var locked: bool = not DEBUG_SELECT.enabled() and ((level <= CROATIA_FINAL_LEVEL and i in [3,4]) or (i >= 5 and not nm_weapons_unlocked))')
    script = script.replace('for item_index in range(MENU_ITEMS.size()):\n\t\tvar top := 372.0 + float(item_index) * 82.0',
                            'for visual_index in range(MENU_ITEMS.size()):\n\t\tvar item_index: int = [1,0,2,3,4][visual_index]\n\t\tvar top := 372.0 + float(visual_index) * 82.0')
    for sign in ('-','+'):
        script = script.replace(f'main_menu_selection = posmod(main_menu_selection {sign} 1, MENU_ITEMS.size())',
                                f'main_menu_selection = [1,0,2,3,4][posmod([1,0,2,3,4].find(main_menu_selection) {sign} 1, MENU_ITEMS.size())]')
    (SOURCE/'main.gd').write_text(script,encoding='utf-8')
    preset = (ROOT/'export_presets.cfg').read_text(encoding='utf-8')
    preset = preset.replace('custom_features=""','custom_features="trusted_debug,private_playtest"')
    # all_resources is safe in this dependency-only staging directory. Godot's
    # scene-only filter misses the GDScript-loaded procedural runtime modules.
    preset = preset.replace('exclude_filter=""','exclude_filter="tests/*,build/*,addons/*,tools/*,*.cfg"')
    preset = preset.replace('custom_template/debug=""',f'custom_template/debug="{TEMPLATE.as_posix()}"')
    preset = preset.replace('application/file_version="0.1.0"','application/file_version="0.4.0"')
    preset = preset.replace('application/product_version="0.1.0"','application/product_version="0.4.0"')
    preset = preset.replace('[preset.0.options]', 'script_export_mode=2\n\n[preset.0.options]')
    preset = preset.replace('Adriatic Uprising - Croatia campaign','Adriatic Uprising - Private Playtest v0.4')
    (SOURCE/'export_presets.cfg').write_text(preset,encoding='utf-8')
    shutil.copytree(ROOT/'tests',SOURCE/'tests',ignore=shutil.ignore_patterns('__pycache__'))
    (QA/'resources.json').write_text(json.dumps(sorted(copied),indent=2),encoding='utf-8')
    (QA/'staging-changes.txt').write_text('Only staged copy: remove editor plugin/autoload; private trusted_debug feature; debug x64 template; isolated v0.4 campaign/control profile; v0.4 metadata; New Game first visual/menu navigation order; keep viewport aspect. Original source unchanged.\n',encoding='utf-8')
    print('Prepared',len(copied),'runtime resources from local working tree',flush=True)

def test():
    godot('import','--editor','--quit')
    results = {}
    for name in TESTS:
        try:
            output = godot(name,'--script',f'res://tests/{name}_test.gd')
            assert re.search(r'\d+ checks, 0 failures|"failures":0',output), 'Missing passing summary'
            results[name]='PASS'
        except Exception as error:
            results[name]=str(error)
    (QA/'test-results.json').write_text(json.dumps(results,indent=2),encoding='utf-8')
    assert all(v=='PASS' for v in results.values()),results

def export():
    godot('export','--export-debug','Windows Desktop',EXE)
    data = EXE.read_bytes()
    assert data[:2]==b'MZ'
    offset = struct.unpack_from('<I',data,0x3c)[0]
    assert data[offset:offset+4]==b'PE\0\0' and struct.unpack_from('<H',data,offset+4)[0]==0x8664
    assert len(data)>TEMPLATE.stat().st_size,'Embedded resources missing'
    print('Windows x86_64 debug EXE:',len(data),'bytes',flush=True)

def package():
    shutil.copy2(ROOT/'packaging/playtest-v04-README.txt',OUT/'README.txt')
    shutil.copy2(ROOT/'docs/CAMPAIGN_GEOGRAPHY.md',OUT/'MAP_CREDITS.md')
    names = ['AdriaticUprising_Playtest.exe','README.txt','MAP_CREDITS.md']
    pck = EXE.with_suffix('.pck')
    if pck.exists(): names.append(pck.name)
    archive = OUT/'AdriaticUprising_Playtest_Win64.zip'
    with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED) as z:
        for name in names: z.write(OUT/name,name)
    with zipfile.ZipFile(archive) as z:
        assert set(z.namelist())==set(names) and z.testzip() is None
    manifest = {name:{'bytes':(OUT/name).stat().st_size,'sha256':digest(OUT/name)} for name in [*names,archive.name]}
    (QA/'package-manifest.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
    print(json.dumps(manifest,indent=2))
    verify_originals()

def verify_originals():
    before=json.loads((QA/'original-files.json').read_text(encoding='utf-8'))
    # These two files were introduced by this task, not existing user work.
    own_new_files = {'tools\\build_playtest_v04.py','packaging\\playtest-v04-README.txt'}
    changed=[name for name,value in before.items() if name not in own_new_files and (not (ROOT/name).is_file() or digest(ROOT/name)!=value)]
    stashes=subprocess.check_output(['git','stash','list','--format=%H %gs'],cwd=ROOT)
    assert not changed,changed
    assert stashes==(QA/'stashes-before.txt').read_bytes(),'Stashes changed'
    count = len(set(before)-own_new_files)
    (QA/'preservation.txt').write_text(f'{count} existing source/config/document/test files unchanged byte-for-byte. Both stash hashes unchanged. No original save writes performed.\n',encoding='utf-8')
    print('Original files and stashes preserved')

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action',choices=['prepare','test','export','package','verify_originals'])
    globals()[parser.parse_args().action]()
