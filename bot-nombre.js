// Nombre del bot de ayuda (tffy.html). Lo usan el bot y el catálogo.
// - Cada uno le puede poner el nombre que quiera con el lápiz ✏️; queda guardado en su teléfono.
// - Si no le puso nombre: TFFY para el administrador (el teléfono o la computadora con la sesión
//   de Administración abierta) y DEC para los clientes. Estos dos se cambian aquí, en este archivo.
window.BOT=(function(){
 const NOMBRE_ADMIN='TFFY',NOMBRE_CLIENTES='DEC',K='bot_nombre';
 const lee=k=>{try{return localStorage.getItem(k)}catch{return null}};
 // La sesión de Administración (Supabase) se guarda en este navegador como sb-…-auth-token
 const esAdmin=(()=>{try{return Object.keys(localStorage).some(k=>/^sb-.+-auth-token$/.test(k)&&localStorage.getItem(k))}catch{return false}})();
 const DEF=esAdmin?NOMBRE_ADMIN:NOMBRE_CLIENTES;
 const limpia=t=>String(t||'').replace(/\s+/g,' ').trim().slice(0,20);
 const nombre=()=>limpia(lee(K))||DEF;
 // Lo que va en el círculo: hasta 4 letras (DEC → DEC; TFFY → TFFY; Pepe → PEPE; Don Pepe → DP)
 const iniciales=n=>{const p=n.split(' ').filter(Boolean);return(p.length>1?p.slice(0,3).map(x=>x[0]).join(''):n.slice(0,4)).toUpperCase()};
 // Devuelve el nombre guardado, o null si no se pudo guardar. Vacío = vuelve al nombre de siempre.
 function cambia(t){const n=limpia(t);try{n?localStorage.setItem(K,n):localStorage.removeItem(K)}catch{return null}return nombre()}
 return{nombre,iniciales,cambia,DEF,esAdmin}})();
