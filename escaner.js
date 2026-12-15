// Lector de código de barras con la cámara (gratis, funciona en el mismo teléfono o computadora).
// escanear() abre una ventana con la cámara y devuelve el número leído, o null si se cierra sin leer.
// La librería se descarga solo la primera vez que se usa.
(function(){
 const LIB='https://cdn.jsdelivr.net/npm/html5-qrcode@2.3.8/html5-qrcode.min.js';
 let carga=null;
 const libreria=()=>carga??=new Promise((ok,ko)=>{if(window.Html5Qrcode)return ok();const s=document.createElement('script');s.src=LIB;s.onload=ok;
  s.onerror=()=>{carga=null;ko(new Error('No se pudo cargar el lector. Revisá la conexión a internet.'))};document.head.append(s)});
 function ventana(){let d=document.getElementById('dscan');if(d)return d;d=document.createElement('dialog');d.id='dscan';
  d.innerHTML=`<div style="display:grid;gap:10px;padding:16px"><div style="display:flex;align-items:center;justify-content:space-between;gap:8px"><h2 style="margin:0;font-size:18px">Escaneá el código de barras</h2>
   <button type="button" class="s" data-x title="Cerrar" style="width:38px;height:38px;padding:0">✕</button></div>
   <div id="dscanv" style="width:100%;min-height:220px;background:#000;border-radius:10px;overflow:hidden"></div>
   <p class="m" id="dscanm" style="margin:0;font-size:13px;text-align:center">Apuntá la cámara al código de barras del producto.</p>
   <form style="display:flex;gap:8px;padding:0" data-f><input data-n inputmode="numeric" autocomplete="off" placeholder="O escribí el número" style="flex:1;min-width:0"><button>Buscar</button></form></div>`;
  document.body.append(d);return d}
 window.escanear=function(){return new Promise(async fin=>{const d=ventana(),msg=d.querySelector('#dscanm');let lector=null,listo=false;
  const termina=async v=>{if(listo)return;listo=true;try{if(lector?.isScanning)await lector.stop();lector?.clear()}catch{}if(d.open)d.close();fin(v)};
  d.querySelector('[data-x]').onclick=()=>termina(null);d.oncancel=e=>{e.preventDefault();termina(null)};
  d.querySelector('[data-f]').onsubmit=e=>{e.preventDefault();const v=d.querySelector('[data-n]').value.trim();if(v)termina(v)};
  d.querySelector('[data-n]').value='';msg.textContent='Abriendo la cámara…';d.showModal();
  try{await libreria();if(listo)return;
   lector=new Html5Qrcode('dscanv',{verbose:false,experimentalFeatures:{useBarCodeDetectorIfSupported:true}});
   const ancho=Math.min(320,d.querySelector('#dscanv').clientWidth-20);
   await lector.start({facingMode:'environment'},{fps:12,qrbox:{width:ancho,height:Math.round(ancho*.5)}},t=>{navigator.vibrate?.(80);termina(String(t).trim())},()=>{});
   msg.textContent='Apuntá la cámara al código de barras del producto.';
   if(listo){try{await lector.stop();lector.clear()}catch{}}}  // se cerró mientras abría la cámara: apagarla
  catch(e){const t=String(e?.message||e);msg.textContent=/Permission|NotAllowed/i.test(t)?'No hay permiso para usar la cámara. Permitilo en el navegador, o escribí el número abajo.'
   :/NotFound|no camera|Requested device not found/i.test(t)?'No se encontró una cámara. Escribí el número abajo.':'No se pudo abrir la cámara. Escribí el número abajo.';d.querySelector('[data-n]').focus()}})};
})();
