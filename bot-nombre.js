// Nombre y aspecto del bot de ayuda (tffy.html). Lo usan el bot, el catálogo y Administración.
// - Cada uno le puede poner el nombre que quiera con el lápiz ✏️; queda guardado en su teléfono.
// - Si no le puso nombre: TFFY para el administrador (el teléfono o la computadora con la sesión
//   de Administración abierta) y DEC para los clientes. Estos dos se cambian aquí, en este archivo.
// - Imagen y color: se eligen en Administración > Bot > Mi bot y quedan SOLO en ese teléfono
//   (los clientes no los ven).
window.BOT=(function(){
 const NOMBRE_ADMIN='TFFY',NOMBRE_CLIENTES='DEC',K='bot_nombre',KI='bot_img',KC='bot_color';
 const lee=k=>{try{return localStorage.getItem(k)}catch{return null}};
 const pon=(k,v)=>{try{v?localStorage.setItem(k,v):localStorage.removeItem(k);return true}catch{return false}};
 // La sesión de Administración (Supabase) se guarda en este navegador como sb-…-auth-token
 const esAdmin=(()=>{try{return Object.keys(localStorage).some(k=>/^sb-.+-auth-token$/.test(k)&&localStorage.getItem(k))}catch{return false}})();
 const DEF=esAdmin?NOMBRE_ADMIN:NOMBRE_CLIENTES;
 const limpia=t=>String(t||'').replace(/\s+/g,' ').trim().slice(0,20);
 const nombre=()=>limpia(lee(K))||DEF;
 // Lo que va en el círculo: hasta 4 letras (DEC → DEC; TFFY → TFFY; Pepe → PEPE; Don Pepe → DP)
 const iniciales=n=>{const p=n.split(' ').filter(Boolean);return(p.length>1?p.slice(0,3).map(x=>x[0]).join(''):n.slice(0,4)).toUpperCase()};
 // Devuelve el nombre guardado, o null si no se pudo guardar. Vacío = vuelve al nombre de siempre.
 function cambia(t){const n=limpia(t);return pon(K,n)?nombre():null}
 const imagen=()=>{const v=lee(KI)||'';return/^data:image\//.test(v)?v:''};
 const color=()=>{const v=lee(KC)||'';return/^#[0-9a-f]{6}$/i.test(v)?v:''};
 // Círculo del bot: la imagen si hay, si no las letras del nombre
 function pintaAvatar(el){const im=imagen(),i=iniciales(nombre());el.textContent='';el.style.fontSize='';el.style.padding='';
  if(im){const g=document.createElement('img');g.src=im;g.alt='';g.style.cssText='width:100%;height:100%;object-fit:cover;border-radius:50%;display:block';el.style.padding='0';el.style.overflow='hidden';el.append(g)}
  else{el.textContent=i;if(i.length>3)el.style.fontSize='.68rem'}}
 return{nombre,iniciales,cambia,DEF,esAdmin,imagen,color,pintaAvatar,ponImagen:v=>pon(KI,v),ponColor:v=>pon(KC,v)}})();
