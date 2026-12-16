// Bot de ayuda (tffy.html): nombre, imagen y color. Lo usan el bot, el catálogo y Administración.
// Hay dos bots:
// - Bot administrativo (privado): en el teléfono o la computadora con la sesión de Administración
//   abierta. Su aspecto se arma en Administración > Bot > "Bot administrativo" y queda SOLO en ese
//   teléfono (si no se cambia: TFFY). Además de las preguntas de los clientes, responde las preguntas
//   privadas, que solo se ven con la sesión abierta.
// - Bot de los clientes: el que ven todos. Su aspecto se arma en Administración > Bot > "Bot de los
//   clientes" y se guarda en Supabase (tffy_config; si no se cambia: DEC). Cada cliente le puede
//   cambiar el nombre con el lápiz ✏️ (queda en su teléfono).
// Con ?cliente en la dirección (tffy.html?cliente) se ve el bot como lo ve un cliente.
window.BOT=(function(){
 const NOMBRE_ADMIN='TFFY',NOMBRE_CLIENTES='DEC',K='bot_nombre',KI='bot_img',KC='bot_color',KR='bot_ref';
 const lee=k=>{try{return localStorage.getItem(k)}catch{return null}};
 const pon=(k,v)=>{try{v?localStorage.setItem(k,v):localStorage.removeItem(k);return true}catch{return false}};
 const comoCliente=/[?&]cliente\b/.test(location.search);
 // La sesión de Administración (Supabase) se guarda en este navegador como sb-…-auth-token
 const sesion=(()=>{try{const k=Object.keys(localStorage).find(k=>/^sb-.+-auth-token$/.test(k));return k?JSON.parse(localStorage.getItem(k)):null}catch{return null}})();
 const esAdmin=!comoCliente&&!!sesion;
 // Token de la sesión (para leer las preguntas privadas); null si no hay o ya venció
 const token=()=>{const s=sesion?.access_token&&sesion;return s&&(!s.expires_at||s.expires_at*1000>Date.now()+30000)?s.access_token:null};
 const okImg=v=>/^data:image\/(png|jpe?g|webp|gif);base64,[A-Za-z0-9+/=]+$/.test(v||'')?v:'';
 const okCol=v=>/^#[0-9a-f]{6}$/i.test(v||'')?v:'';
 const limpia=t=>String(t||'').replace(/\s+/g,' ').trim().slice(0,20);
 // Bot de los clientes (copia de lo último que vino de Supabase, para mostrarlo al instante)
 let REF={};try{REF=JSON.parse(lee(KR)||'{}')||{}}catch{}
 const ref=()=>({nombre:limpia(REF.nombre)||NOMBRE_CLIENTES,img:okImg(REF.img),color:okCol(REF.color),frase:String(REF.frase||'').trim()});
 const DEF=()=>esAdmin?NOMBRE_ADMIN:ref().nombre;
 // Lo propio de este teléfono manda; si no hay: el de los clientes, o TFFY en Administración
 const nombre=()=>(comoCliente?'':limpia(lee(K)))||DEF();
 const imagen=()=>esAdmin?okImg(lee(KI)):ref().img;
 const color=()=>esAdmin?okCol(lee(KC)):ref().color;
 // Lo que va en el círculo: hasta 4 letras (DEC → DEC; TFFY → TFFY; Pepe → PEPE; Don Pepe → DP)
 const iniciales=n=>{const p=String(n).split(' ').filter(Boolean);return(p.length>1?p.slice(0,3).map(x=>x[0]).join(''):String(n).slice(0,4)).toUpperCase()};
 // Devuelve el nombre guardado, o null si no se pudo guardar. Vacío = vuelve al nombre de siempre.
 function cambia(t){if(comoCliente)return null;const n=limpia(t);return pon(K,n)?nombre():null}
 // Círculo del bot: la imagen si hay, si no las letras del nombre
 function pintaAvatar(el,im=imagen(),n=nombre()){const i=iniciales(n);el.textContent='';el.style.fontSize='';el.style.padding='';
  if(im){const g=document.createElement('img');g.src=im;g.alt='';g.style.cssText='width:100%;height:100%;object-fit:cover;border-radius:50%;display:block';el.style.padding='0';el.style.overflow='hidden';el.append(g)}
  else{el.textContent=i;if(i.length>3)el.style.fontSize='.68rem'}}
 // Trae de Supabase el bot de los clientes y la frase del día. Devuelve true si algo cambió.
 async function actualiza(url,key){try{const r=await fetch(url+'/rest/v1/tffy_config?select=bot_nombre,bot_img,bot_color,frase&id=eq.1',{headers:{apikey:key,Authorization:'Bearer '+key}});
  if(!r.ok)return false;const d=(await r.json())[0]||{};const n={nombre:d.bot_nombre||'',img:d.bot_img||'',color:d.bot_color||'',frase:d.frase||''};
  const antes=JSON.stringify(REF);REF=n;const s=JSON.stringify(n);pon(KR,s);return antes!==s}catch{return false}}
 return{nombre,iniciales,cambia,DEF,esAdmin,comoCliente,token,imagen,color,ref,frase:()=>ref().frase,pintaAvatar,actualiza,okImg,okCol,
  NOMBRE_ADMIN,NOMBRE_CLIENTES,ponImagen:v=>pon(KI,okImg(v)),ponColor:v=>pon(KC,okCol(v))}})();
