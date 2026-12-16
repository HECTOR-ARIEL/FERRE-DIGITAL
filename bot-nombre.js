// Bot de ayuda (tffy.html): nombre, imagen y color. Lo usan el bot, el catálogo y Administración.
// Hay dos bots:
// - Bot administrativo (privado): se ve en el teléfono o la computadora con la sesión de Administración
//   abierta. Nombre, imagen del globo, color, frases y fondos se arman en Administración > Bot >
//   "Bot administrativo" y se guardan en Supabase (tablas bot_admin y bot_admin_fondos, que solo se
//   leen con la sesión abierta), así se ven igual en la compu y en el teléfono. Si no se cambia: TFFY.
// - Bot de los clientes: el que ven todos. Se arma en Administración > Bot > "Bot de los clientes" y
//   se guarda en Supabase (tffy_config; si no se cambia: DEC). Cada cliente le puede cambiar el
//   nombre con el lápiz ✏️ (queda en su teléfono).
// Con ?cliente en la dirección (tffy.html?cliente) se ve el bot como lo ve un cliente.
window.BOT=(function(){
 const NOMBRE_ADMIN='TFFY',NOMBRE_CLIENTES='DEC',K='bot_nombre',KR='bot_ref',KA='bot_adm';
 const lee=k=>{try{return localStorage.getItem(k)}catch{return null}};
 const pon=(k,v)=>{try{v?localStorage.setItem(k,v):localStorage.removeItem(k);return true}catch{return false}};
 const comoCliente=/[?&]cliente\b/.test(location.search);
 // La sesión de Administración (Supabase) se guarda en este navegador como sb-…-auth-token
 const esAdmin=!comoCliente&&(()=>{try{return Object.keys(localStorage).some(k=>/^sb-.+-auth-token$/.test(k)&&localStorage.getItem(k))}catch{return false}})();
 const okImg=v=>/^data:image\/(png|jpe?g|webp|gif);base64,[A-Za-z0-9+/=]+$/.test(v||'')?v:'';
 const okCol=v=>/^#[0-9a-f]{6}$/i.test(v||'')?v:'';
 const limpia=t=>String(t||'').replace(/\s+/g,' ').trim().slice(0,20);
 const json=k=>{try{return JSON.parse(lee(k)||'{}')||{}}catch{return{}}};
 // Copias de lo último que vino de Supabase, para mostrar todo al instante
 let REF=json(KR),ADM=json(KA);
 const ref=()=>({nombre:limpia(REF.nombre)||NOMBRE_CLIENTES,img:okImg(REF.img),color:okCol(REF.color),frase:String(REF.frase||'').trim(),colores:colores(REF.colores)});
 // Colores del fondo de la frase del día ("#aaaaaa,#bbbbbb,…"); vacío = el arcoíris de siempre
 function colores(v){return String(v||'').split(',').map(okCol).filter(Boolean).slice(0,5)}
 const adm=()=>({nombre:limpia(ADM.nombre)||NOMBRE_ADMIN,img:okImg(ADM.img),color:okCol(ADM.color),frases:frasesDe(ADM.frases)});
 // Frases del bot administrativo: {t: texto, f: fecha y hora en que se cargó}. Las viejas (solo texto) no tienen fecha.
 function frasesDe(L){return(Array.isArray(L)?L:[]).map(x=>typeof x=='string'?{t:x,f:''}:{t:String(x?.t||''),f:String(x?.f||'')}).filter(x=>x.t.trim())}
 // "16/12/2026 17:05 hs"
 function fechaHora(f){const d=new Date(f);return f&&!isNaN(d)?d.toLocaleString('es-AR',{day:'2-digit',month:'2-digit',year:'numeric',hour:'2-digit',minute:'2-digit',hour12:false}).replace(',','')+' hs':''}
 const DEF=()=>esAdmin?NOMBRE_ADMIN:ref().nombre;
 const nombre=()=>esAdmin?adm().nombre:(comoCliente?'':limpia(lee(K)))||ref().nombre;
 const imagen=()=>esAdmin?adm().img:ref().img;
 const color=()=>esAdmin?adm().color:ref().color;
 // Lo que va en el círculo: hasta 4 letras (DEC → DEC; TFFY → TFFY; Pepe → PEPE; Don Pepe → DP)
 const iniciales=n=>{const p=String(n).split(' ').filter(Boolean);return(p.length>1?p.slice(0,3).map(x=>x[0]).join(''):String(n).slice(0,4)).toUpperCase()};
 // Nombre que el CLIENTE le pone con el lápiz (en su teléfono). Vacío = vuelve al de siempre.
 function cambia(t){if(esAdmin||comoCliente)return null;const n=limpia(t);return pon(K,n)?nombre():null}
 // Círculo del bot: la imagen si hay, si no las letras del nombre
 function pintaAvatar(el,im=imagen(),n=nombre()){const i=iniciales(n);el.textContent='';el.style.fontSize='';el.style.padding='';
  if(im){const g=document.createElement('img');g.src=im;g.alt='';g.style.cssText='width:100%;height:100%;object-fit:cover;border-radius:50%;display:block';el.style.padding='0';el.style.overflow='hidden';el.append(g)}
  else{el.textContent=i;if(i.length>3)el.style.fontSize='.68rem'}}
 // Trae de Supabase el bot de los clientes y la frase del día. Devuelve true si algo cambió.
 async function actualiza(url,key){try{const r=await fetch(url+'/rest/v1/tffy_config?select=bot_nombre,bot_img,bot_color,frase,frase_colores&id=eq.1',{headers:{apikey:key,Authorization:'Bearer '+key}});
  if(!r.ok)return false;const d=(await r.json())[0]||{};const n={nombre:d.bot_nombre||'',img:d.bot_img||'',color:d.bot_color||'',frase:d.frase||'',colores:d.frase_colores||''};
  const antes=JSON.stringify(REF);REF=n;const s=JSON.stringify(n);pon(KR,s);return antes!==s}catch{return false}}
 // Trae el bot administrativo (necesita el cliente de Supabase con la sesión abierta). Devuelve true si algo cambió.
 async function actualizaAdmin(sb){if(!esAdmin||!sb)return false;try{const{data,error}=await sb.from('bot_admin').select('nombre,img,color,frases').eq('id',1).maybeSingle();
  if(error||!data)return false;const n={nombre:data.nombre||'',img:data.img||'',color:data.color||'',frases:data.frases||[]};
  const antes=JSON.stringify(ADM);ADM=n;const s=JSON.stringify(n);pon(KA,s);return antes!==s}catch{return false}}
 // Para Administración: guarda la copia local después de cambiar el bot administrativo
 function ponAdmin(n){ADM={...ADM,...n};pon(KA,JSON.stringify(ADM))}
 // Frase del día: los iconos (emojis) van en <span class="emo"> para que salten; si no tiene ninguno, se agrega 🔥 adelante
 function pintaFrase(el,t,cols=ref().colores){t=String(t||'').trim();el.textContent='';
  el.style.backgroundImage=cols.length>1?`linear-gradient(100deg,${[...cols,cols[0]].join(',')})`:cols.length?`linear-gradient(${cols[0]},${cols[0]})`:'';if(!t)return;const re=/(\p{Extended_Pictographic}(?:\uFE0F|\u200D\p{Extended_Pictographic}\uFE0F?)*)/gu;
  if(!re.test(t))t='🔥 '+t;re.lastIndex=0;let k=0;t.split(re).forEach((p,i)=>{if(!p)return;if(i%2){const s=document.createElement('span');s.className='emo';s.style.animationDelay=(k++*.15)+'s';s.textContent=p;el.append(s)}else el.append(p)})}
 return{pintaFrase,nombre,iniciales,cambia,DEF,esAdmin,comoCliente,imagen,color,ref,adm,frase:()=>ref().frase,frases:()=>adm().frases,pintaAvatar,frasesDe,fechaHora,actualiza,actualizaAdmin,ponAdmin,okImg,okCol,
  NOMBRE_ADMIN,NOMBRE_CLIENTES}})();
