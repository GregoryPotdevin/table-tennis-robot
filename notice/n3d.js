import * as THREE from "three";
import {OrbitControls} from "three/addons/controls/OrbitControls.js";
import {GLTFLoader} from "three/addons/loaders/GLTFLoader.js";
const V=(x,y,z)=>new THREE.Vector3(x,y,z);
const COL={frame:0xc9ced8,front:0x8fb3e8,sleeve:0x7f9cc4,axle:0xa0a4aa,axleR:0xa0a4aa,axleL:0xa0a4aa,insF:0xc9a227,insR:0xc9a227,hub:0xf28a3c,hubL:0xf28a3c,tyre:0x2b2b2b,tyreL:0x2b2b2b,clamp:0xf6b27a,clampL:0xf6b27a,screwL:0x8d939b,mplate:0x4a78b8,motor:0x55585e,motorL:0x55585e,shim:0xf26b1d,ringn:0x2a9d8f};
const RC=46.5,ANG=[90,210,330].map(a=>a*Math.PI/180);
const wc=i=>V(RC*Math.cos(ANG[i]),0,RC*Math.sin(ANG[i]));
const wa=i=>V(-Math.sin(ANG[i]),0,Math.cos(ANG[i]));
const W=i=>[`motor_${i}`,`hub_${i}`,`tyre_${i}`,`clamp_${i}`];
const ALLW=[0,1,2].flatMap(W),MP=[0,1,2].map(i=>`mplate_${i}`),SH=[0,1,2].map(i=>`shim_${i}`);
const BASE=["frame_0","insF_0","insR_0"];
const CAM={front:{t:V(0,0,0),d:V(.95,1.35,.75),r:330},rear:{t:V(0,-20,0),d:V(.9,-1.35,.7),r:340},wheel:{t:V(0,0,12),d:V(1,.7,.8),r:175},wheelF:{t:V(0,0,-4),d:V(1,.75,-.85),r:175},wheelLow:{t:V(0,0,8),d:V(1,.8,.15),r:190},top:{t:V(-10,10,40),d:V(.35,1.3,1.25),r:250},side:{t:V(0,50,0),d:V(1.4,.9,.55),r:400}};
// mv : [parties, décalage de départ, ordre]
const A={
inserts:{cam:"front",show:["frame_0"],mv:[[["insF_0"],[0,26,0],0],[["insR_0"],[0,-26,0],0]]},
roues:{cam:"wheelF",show:["hubL_0"],mv:[[["tyreL_0"],[0,0,-45],0],[["clampL_0"],[0,0,-45],1],[["screwL_0"],[0,0,-35],2]]},
"roue-moteur":{cam:"wheelLow",show:["motorL_0"],mv:[[["hubL_0","tyreL_0","clampL_0","screwL_0"],[0,0,-60],0]]},
moteurs:{cam:"front",show:BASE,mv:[0,1,2].map(i=>[W(i),[0,95,0],i]).concat([[MP,"radial",3]])},
ecrasement:{cam:"top",show:[...BASE,...ALLW,...MP],mv:[[SH,[0,40,0],0]],hl:SH},
fils:{cam:"rear",show:[...BASE,...ALLW,...MP,...SH],wires:1},
"plaque-avant":{cam:"front",show:[...BASE,...ALLW,...MP,...SH],wiresStatic:1,mv:[[["front_0"],[0,70,0],0]]},
arriere:{cam:"rear",show:[...BASE,...ALLW,...MP,...SH,"front_0"],wiresStatic:1,mv:[[["ringn_0"],[0,-45,0],0],[["sleeve_0"],[0,-70,0],0],[["axleR_0"],[90,0,0],2],[["axleL_0"],[-90,0,0],2]]},
"p-frame":{cam:"front",show:[...ALLW,...MP,"front_0"],mv:[[["frame_0","insF_0","insR_0"],[0,0,-80],0]]},
"p-front":{cam:"front",show:[...BASE,...ALLW,...MP],mv:[[["front_0"],[0,70,0],0]]},
"p-rear":{cam:"rear",show:[...BASE,...ALLW,...MP,"front_0","ringn_0"],mv:[[["sleeve_0"],[0,-70,0],0]]},
"p-hub":{cam:"front",show:[...BASE,...MP,"motor_0","motor_1","motor_2","tyre_0","tyre_1","tyre_2","clamp_0","clamp_1","clamp_2"],mv:[[["hub_0","hub_1","hub_2"],"radial",0]]},
"p-tyre":{cam:"front",show:[...BASE,...MP,"motor_0","motor_1","motor_2","hub_0","hub_1","hub_2","clamp_0","clamp_1","clamp_2"],mv:[[["tyre_0","tyre_1","tyre_2"],"radial",0]]},
"p-clamp":{cam:"front",show:[...BASE,...MP,"motor_0","motor_1","motor_2","hub_0","hub_1","hub_2","tyre_0","tyre_1","tyre_2"],mv:[[["clamp_0","clamp_1","clamp_2"],"radial",0]]},
"p-mplate":{cam:"front",show:[...BASE,...ALLW],mv:[[MP,"radial",0]]},
"p-shims":{cam:"top",show:[...BASE,...ALLW,...MP],mv:[[SH,[0,40,0],0]]},
"p-ringn":{cam:"rear",show:[...BASE,...ALLW,...MP,"front_0"],mv:[[["ringn_0"],[0,-45,0],0]]},
essai:{cam:"side",show:[...BASE,...ALLW,...MP,...SH,"front_0","ringn_0","sleeve_0","axleR_0","axleL_0"],wiresStatic:1,spin:1}};
// ---- v0.9 : modèle complet du robot, chargé seulement à la demande ----
const P9={pied_colonne:["foot_0",[-140,0,0],[0,0,80],[1,1.2,.8],520],coude_support:["elbow_0",[0,0,90],[5,10,195],[1,1.2,.8],400],etrier:["fork_0",[0,0,80],[20,35,225],[1,1.2,.8],400],levier:["lever_0",[70,0,0],[50,62,240],[1.2,.6,.5],260],roue_4bras:["crank_0",[0,0,100],[10,32,90],[1,1.2,.7],380],capot_roue:["cover_0",[0,0,70],[0,50,112],[1,1.2,.9],320],goulotte:["chute_0",[0,-90,0],[0,-70,90],[1,-1.2,.9],500],equerre_moteur:["bracket_0",[0,-70,0],[30,37,45],[1,-.8,.6],330],tiroir_batterie:["cradle_0",[110,0,0],[112,-136,42],[1,-1.1,.9],560]};
const GHOST=/^(base|top|bowl|riser)_/;
const C9=t=>/^(base|top|riser)$/.test(t)?0xcfb48a:/^(bowl)$/.test(t)?0xdfe6ee:/^(servo|panmotor|feedmotor)$/.test(t)?0x2b5fb3:/^(motor|liftmotor|esc|esp|drv|buck|pd|wago|battery|fuse|estop|level|ir|prox)$/.test(t)?0x55585e:/^(tyre)$/.test(t)?0x2b2b2b:0xd9dde5;
let ready9=null,root9=null;
for(const [k,v] of Object.entries(P9))A["p-"+k]={v9:1,show:[],mv:[[["9:"+v[0]],v[1],0]],camo:{t:V(...v[2]),d:V(...v[3]),r:v[4]}};
function init9(){if(ready9)return ready9;ready9=(async()=>{await init();
 const j=await (await fetch("v9_3d.json")).json();const buf=Uint8Array.from(atob(j.glb),c=>c.charCodeAt(0)).buffer;
 const g=await new Promise((ok,ko)=>new GLTFLoader().parse(buf,"",ok,ko));
 root9=new THREE.Group();root9.rotation.x=-Math.PI/2;scene.add(root9);
 const list=[];g.scene.traverse(o=>{if(o.isMesh)list.push(o)});
 for(const o of list){const name=/_\d+$/.test(o.name)?o.name:o.parent.name;const type=name.replace(/_\d+$/,"");const gh=GHOST.test(name);
  o.geometry=o.geometry.toNonIndexed();o.geometry.computeVertexNormals();
  o.material=new THREE.MeshStandardMaterial({color:C9(type),roughness:.6,flatShading:true,side:THREE.DoubleSide,transparent:gh,opacity:gh?.22:1,depthWrite:!gh});o.userData.c=C9(type);
  o.removeFromParent();o.position.set(0,0,0);o.rotation.set(0,0,0);o.scale.set(1,1,1);root9.add(o);meshes["9:"+name]=o}
})();return ready9}
export const has=id=>id in A;
export function zoomBy(f){if(!cam)return;const off=cam.position.clone().sub(ctl.target);const d=THREE.MathUtils.clamp(off.length()*f,ctl.minDistance,ctl.maxDistance);cam.position.copy(ctl.target).add(off.setLength(d));ctl.update()}
let ready=null,meshes={},renderer,scene,cam,ctl,root,pivots=[],arrows=[],wires=[],ball,cur=null,raf=0,t0=0,host=null;
function init(){if(ready)return ready;ready=(async()=>{
 const j=await (await fetch("head3d.json")).json();const buf=Uint8Array.from(atob(j.glb),c=>c.charCodeAt(0)).buffer;
 const g=await new Promise((ok,ko)=>new GLTFLoader().parse(buf,"",ok,ko));
 scene=new THREE.Scene();root=new THREE.Group();root.rotation.x=-Math.PI/2;scene.add(root);
 scene.add(new THREE.HemisphereLight(0xffffff,0x8a8f99,1.7));const d1=new THREE.DirectionalLight(0xffffff,1.4);d1.position.set(300,500,200);scene.add(d1);const d2=new THREE.DirectionalLight(0xffffff,.6);d2.position.set(-300,-100,-300);scene.add(d2);
 for(let i=0;i<3;i++){const o=new THREE.Group();o.position.copy(wc(i));root.add(o);const n=new THREE.Group();n.position.copy(wc(i)).multiplyScalar(-1);o.add(n);pivots.push({o,n,ax:wa(i)})}
 const list=[];g.scene.traverse(o=>{if(o.isMesh)list.push(o)});
 for(const o of list){const name=o.name in COL||/_\d$/.test(o.name)?o.name:o.parent.name;const type=name.replace(/_\d$/,"");
  o.geometry=o.geometry.toNonIndexed();o.geometry.computeVertexNormals();
  o.material=new THREE.MeshStandardMaterial({color:COL[type]??0x999999,roughness:type.startsWith("tyre")?.9:.55,metalness:/motor|axle|ins/.test(type)?.35:0,flatShading:true,side:THREE.DoubleSide});
  o.removeFromParent();o.position.set(0,0,0);o.rotation.set(0,0,0);o.scale.set(1,1,1);
  const wi=/^(hub|tyre|clamp)_(\d)$/.exec(name);(wi?pivots[+wi[2]].n:root).add(o);o.userData.base=new THREE.Vector3();meshes[name]=o}
 // fils moteurs -> trou arrière
 for(let i=0;i<3;i++){const c=wc(i),a=wa(i);for(let k=-1;k<=1;k++){const side=V(0,0,0).crossVectors(a,V(0,1,0)).normalize().multiplyScalar(k*3);
  const p0=c.clone().addScaledVector(a,30).add(side);const P=[p0.clone().setY(-5),p0.clone().setY(-30),p0.clone().setY(-48),p0.clone().setY(-60).lerp(V(0,-75,-40),.5),V(k*4,-85,-70)];
  const m=new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(P),40,1.3,6),new THREE.MeshStandardMaterial({color:[0xd62828,0x222222,0xe0a800][k+1],roughness:.6}));root.add(m);wires.push(m)}}
 ball=new THREE.Mesh(new THREE.SphereGeometry(20,24,16),new THREE.MeshStandardMaterial({color:0xf26b1d,roughness:.5}));root.add(ball);
 renderer=new THREE.WebGLRenderer({antialias:true,alpha:true,preserveDrawingBuffer:true});renderer.setPixelRatio(Math.min(devicePixelRatio,2));
 cam=new THREE.PerspectiveCamera(30,1.6,1,5000);ctl=new OrbitControls(cam,renderer.domElement);ctl.enableDamping=true;ctl.enablePan=false;ctl.minDistance=80;ctl.maxDistance=1200;
 let gS=1;const cv=renderer.domElement;cv.addEventListener("gesturestart",e=>{e.preventDefault();gS=1});cv.addEventListener("gesturechange",e=>{e.preventDefault();zoomBy(gS/e.scale);gS=e.scale});cv.addEventListener("gestureend",e=>e.preventDefault());
})();return ready}
const ease=x=>x<=0?0:x>=1?1:x*x*(3-2*x);
function offsetOf(mv,name){if(mv[1]!=="radial")return V(...mv[1]);const i=+name.slice(-1);return wc(i).normalize().multiplyScalar(30)}
function setup(id){cur=A[id];const vis=new Set([...cur.show,...(cur.mv||[]).flatMap(m=>m[0])]);
 if(cur.v9)for(const n in meshes)if(n.startsWith("9:"))vis.add(n);
 for(const n in meshes)if(n.startsWith("9:"))meshes[n].material.color.setHex(meshes[n].userData.c);
 if(cur.v9)for(const n of cur.mv[0][0])meshes[n].material.color.setHex(0xf26b1d);
 for(const [n,m] of Object.entries(meshes)){m.visible=vis.has(n);m.position.set(0,0,0);m.material.emissive.setHex(0)}
 for(const mv of cur.mv||[])for(const n of mv[0])meshes[n].material.emissive.setHex(0x3a1a00);
 for(const w of wires){w.visible=!!(cur.wires||cur.wiresStatic);w.geometry.setDrawRange(0,Infinity)}
 ball.visible=!!cur.shot;pivots.forEach(p=>p.o.quaternion.identity());
 arrows.forEach(a=>a.removeFromParent());arrows=[];
 for(const mv of cur.mv||[]){const names=mv[0];const box=new THREE.Box3();root.updateMatrixWorld(true);names.forEach(n=>box.expandByObject(meshes[n]));const c=root.worldToLocal(box.getCenter(V(0,0,0)));
  const off=names.length===3&&mv[1]==="radial"?null:offsetOf(mv,names[0]);
  const groups=off?[[c,off]]:names.map(n=>{const b=new THREE.Box3().expandByObject(meshes[n]);return[root.worldToLocal(b.getCenter(V(0,0,0))),offsetOf(mv,n)]});
  for(const [cc,o] of groups){const L=o.length();const dir=o.clone().normalize().negate();const ah=new THREE.ArrowHelper(dir,cc.clone().add(o.clone().multiplyScalar(1.15)),L*.75,0xf26b1d,Math.min(14,L*.3),8);ah.userData.ord=mv[2];ah.line.material.depthTest=false;ah.cone.material.depthTest=false;ah.line.material.linewidth=2;ah.renderOrder=10;ah.line.renderOrder=10;ah.cone.renderOrder=10;root.add(ah);arrows.push(ah)}}
 const c=cur.camo||CAM[cur.cam];const tw=root.localToWorld(c.t.clone());ctl.target.copy(tw);cam.position.copy(tw).add(V(c.d.x,c.d.z,-c.d.y).normalize().multiplyScalar(c.r));ctl.update()}
function pose(t,frozen){const K=Math.max(1,...(cur.mv||[]).map(m=>m[2]+1));
 for(const mv of cur.mv||[]){const p=frozen!=null?frozen:ease(t-mv[2]);for(const n of mv[0])meshes[n].position.copy(offsetOf(mv,n).multiplyScalar(1-p))}
 for(const a of arrows){const p=frozen!=null?frozen:ease(t-a.userData.ord);a.visible=p<.98}
 if(cur.wires){const f=frozen!=null?.7:Math.min(1,t/2);wires.forEach(w=>w.geometry.setDrawRange(0,Math.floor(w.geometry.index?w.geometry.index.count*f:w.geometry.attributes.position.count*f)))}
 if(cur.shot||cur.spin)pivots.forEach((p,i)=>p.o.quaternion.setFromAxisAngle(p.ax,(i===0?1:0)*(frozen??t)*12));if(cur.shot){const u=frozen!=null?.42:(t%1.6)/1.6;ball.position.set(0,-120+u*520,0)}
 return K}
function frame(now){raf=requestAnimationFrame(frame);if(!host)return;const K=Math.max(1,...(cur.mv||[]).map(m=>m[2]+1));const T=cur.shot||cur.spin?1.6:cur.wires?3.2:K+1.4;const t=((now-t0)/1000)%T;pose(t);ctl.update();renderer.render(scene,cam)}
function size(){if(!host)return;const w=host.clientWidth,h=Math.round(w*.62);renderer.setSize(w,h,false);renderer.domElement.style.width="100%";renderer.domElement.style.height=h+"px";cam.aspect=w/h;cam.updateProjectionMatrix()}
const ro=new ResizeObserver(size);
export async function play(id,el){await init();if(A[id]&&A[id].v9)await init9();stop();host=el;setup(id);el.appendChild(renderer.domElement);renderer.domElement.style.display="block";renderer.domElement.style.touchAction="none";ro.observe(el);size();t0=performance.now();raf=requestAnimationFrame(frame)}
export function stop(){cancelAnimationFrame(raf);if(host){ro.unobserve(host);renderer.domElement.remove()}host=null}
export async function still(id,w,h){await init();setup(id);renderer.setPixelRatio(1);renderer.setSize(w,h,false);cam.aspect=w/h;cam.updateProjectionMatrix();renderer.setClearColor(0xf4f4f2,1);pose(0,.45);renderer.render(scene,cam);return renderer.domElement.toDataURL("image/jpeg",.86)}
