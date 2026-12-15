// Búsqueda por foto, gratis: un modelo de inteligencia artificial (CLIP) corre en el propio teléfono o computadora.
// Cada foto se convierte en una "huella" de 512 números; dos fotos del mismo producto tienen huellas parecidas.
// Las huellas de las fotos del catálogo se preparan en Administración y se guardan en la tabla img_vec.
// El modelo (unos 55 MB) se descarga solo la primera vez y queda guardado en el navegador ("transformers-cache";
// sw.js no lo borra al actualizarse).
window.FOTO=(function(){
 const LIB='https://cdn.jsdelivr.net/npm/@huggingface/transformers@3.8.1/dist/transformers.min.js',MOD='Xenova/clip-vit-base-patch32';
 let listo=null;
 // prog(texto): avisa cómo va la descarga del modelo
 function prepara(prog){return listo??=(async()=>{const T=await import(LIB);T.env.allowLocalModels=false;const B={};
   const cb=p=>{if(p.status=='progress'&&p.total){B[p.file]=[p.loaded,p.total];const[l,t]=Object.values(B).reduce((a,x)=>[a[0]+x[0],a[1]+x[1]],[0,0]);prog?.(`Preparando la búsqueda por foto (solo la primera vez): ${Math.round(l/1e6)} de ${Math.round(t/1e6)} MB`)}};
   const[proc,mod]=await Promise.all([T.AutoProcessor.from_pretrained(MOD),T.CLIPVisionModelWithProjection.from_pretrained(MOD,{dtype:'q4f16',progress_callback:cb})]);
   return{T,proc,mod}})().catch(e=>{listo=null;throw e})}
 // Huella de una imagen (Blob/File o dirección web), con largo 1
 async function huella(src,prog){const{T,proc,mod}=await prepara(prog);
  const img=src instanceof Blob?await T.RawImage.fromBlob(src):await T.RawImage.fromURL(src);
  const{image_embeds}=await mod(await proc(img));const v=Array.from(image_embeds.data);const n=Math.hypot(...v)||1;return v.map(x=>x/n)}
 // Guardada en poco espacio: la escala y cada número como un byte, en base64 ("escala|datos")
 function aTexto(v){const m=Math.max(...v.map(Math.abs))||1,s=127/m,b=new Int8Array(v.map(x=>Math.round(x*s)));
  let t='';for(const x of new Uint8Array(b.buffer))t+=String.fromCharCode(x);return s.toFixed(4)+'|'+btoa(t)}
 function deTexto(t){const[s,d]=String(t).split('|'),r=atob(d||''),b=new Int8Array(r.length);for(let i=0;i<r.length;i++)b[i]=r.charCodeAt(i)<<24>>24;
  const v=Array.from(b,x=>x/+s),n=Math.hypot(...v)||1;return v.map(x=>x/n)}
 const parecido=(a,b)=>{let s=0;for(let i=0;i<a.length;i++)s+=a[i]*b[i];return s};
 return{prepara,huella,aTexto,deTexto,parecido}})();
