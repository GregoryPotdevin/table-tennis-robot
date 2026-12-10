"""Version statique de la notice pour GitHub Pages : site/notice/ + site/stl/.
La notice (notice/, identique à l'artefact claude.ai) utilise deux fonctions des artefacts :
 - claude.use("db") pour la progression -> ici localStorage du navigateur ;
 - claude.use("downloads") + /_blob/<id> pour les STL -> ici les fichiers de stl/ du dépôt, servis par Pages.
On injecte une petite cale JavaScript avant le script de la notice : le HTML de l'artefact n'est pas modifié.
Usage : python3 notice_statique.py   (depuis outils/)"""
import os, re, shutil, json, zipfile, sys
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
SRC, OUT, STL = os.path.join(ROOT, 'notice'), os.path.join(ROOT, 'site', 'notice'), os.path.join(ROOT, 'site', 'stl')
ZIPS = {'tete_impression.zip': 'tete', 'roues.zip': 'roues', 'v09_impression.zip': 'v0.9', 'decos.zip': 'deco'}

shutil.rmtree(OUT, ignore_errors=True); shutil.rmtree(STL, ignore_errors=True)
shutil.copytree(SRC, OUT); shutil.copytree(os.path.join(ROOT, 'stl'), STL)
for z, d in ZIPS.items():
    with zipfile.ZipFile(os.path.join(STL, z), 'w', zipfile.ZIP_DEFLATED) as f:
        for n in sorted(os.listdir(os.path.join(ROOT, 'stl', d))): f.write(os.path.join(ROOT, 'stl', d, n), n)

html = open(os.path.join(SRC, 'index.html'), encoding='utf-8').read()
# fichiers proposés par la notice -> chemin dans stl/ (pièces de la tête et des roues d'abord dans leur dossier)
ids = {}                                   # nom -> identifiant du fichier dans l'artefact
for m in re.finditer(r'const (DL9?)=(\{[^}]*\})', html): ids.update(json.loads(m.group(2)))
for m in re.finditer(r'\bfc?:\[([^\]]*)\]', html):   # fichiers de la liste PRINT pas encore dans DL/DL9 (nouvelle pièce) : clé = nom du fichier
    for n in re.findall(r'"([^"]+\.(?:stl|zip))"', m.group(1)): ids.setdefault(n, n)
noms = set(ids)
if not noms: sys.exit('notice : tables DL/DL9 introuvables')
chemin = {}
for n in sorted(noms):
    if n in ZIPS: chemin[n] = 'stl/' + n; continue
    for d in ('v0.9', 'tete', 'roues'):
        if os.path.exists(os.path.join(ROOT, 'stl', d, n)): chemin[n] = f'stl/{d}/{n}'; break
    else: sys.exit(f'notice : {n} absent de stl/')

cale = """<script>
/* Notice statique (GitHub Pages) : remplace les fonctions des artefacts claude.ai. Générée par outils/notice_statique.py */
(()=>{const K="notice-robot-ping-pong",F=%s,ZIP=%s,BASE=new URL("../",location.href);   /* F : identifiant -> fichier */
const of=window.fetch.bind(window);
window.fetch=(u,o)=>{const m=typeof u==="string"&&u.match(/^\\/_blob\\/(.+)$/);if(m){
  if(F[m[1]])return of(new URL(F[m[1]],BASE),o)}return of(u,o)};
const snap=()=>{let d=null;try{d=JSON.parse(localStorage.getItem(K))}catch(_){}
  return{exists:!!d,data:()=>d,metadata:{fromCache:false,hasPendingWrites:false}}};
window.claude={async use(n){
  if(n==="db")return{doc:()=>({onSnapshot(cb){setTimeout(()=>cb(snap()));const h=e=>{if(e.key===K)cb(snap())};
      addEventListener("storage",h);return()=>removeEventListener("storage",h)},
    set(d){try{localStorage.setItem(K,JSON.stringify(d));return Promise.resolve()}catch(e){return Promise.reject(e)}}})};
  if(n==="downloads")return{async save({filename,data}){
      const name=ZIP.includes(filename)?filename:filename.replace(/\\.zip$/,".stl");   // un STL seul : pas de zip
      const a=document.createElement("a");a.href=URL.createObjectURL(data);a.download=name;
      document.body.appendChild(a);a.click();a.remove();setTimeout(()=>URL.revokeObjectURL(a.href),10000)}};
  return null}};
// étiquettes : « cadre.zip » -> « cadre.stl » (ici, un STL seul se télécharge directement)
const fix=()=>document.querySelectorAll("[data-dl$='.stl']").forEach(b=>{for(const t of b.childNodes)
  if(t.nodeType===3&&/\\.zip\\b/.test(t.data))t.data=t.data.replace(/\\.zip\\b/g,".stl")});
new MutationObserver(fix).observe(document.documentElement,{childList:true,subtree:true,characterData:true});
})();
</script>
""" % (json.dumps({ids[n]: p for n, p in chemin.items()}, ensure_ascii=False), json.dumps(list(ZIPS)))
i = html.find('<script type="importmap">')
if i < 0: sys.exit('notice : point d\'injection introuvable')
html = html[:i] + cale + html[i:]
html = html.replace('Progression non enregistrée ici', 'Progression non enregistrée (navigateur privé ?)')
open(os.path.join(OUT, 'index.html'), 'w', encoding='utf-8').write(html)
print(f'site/notice/ : {len(chemin)} fichiers proposés, site/stl/ : {len(ZIPS)} zips')
