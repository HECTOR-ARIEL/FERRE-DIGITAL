-- Pega todo esto en Supabase > SQL Editor > Run.
-- Se puede ejecutar varias veces: sirve para crear la base desde cero
-- y también para actualizar una base que ya tenga productos.

-- ===================== PRODUCTOS =====================
create table if not exists productos(
  id bigint generated always as identity primary key,
  codigo text unique,                       -- tu código propio (opcional)
  nombre text not null,                     -- descripción que se muestra (editable)
  stock numeric(12,2) not null default 0,
  activo boolean not null default true      -- false = oculto en el catálogo
);
alter table productos add column if not exists costo numeric(12,2) not null default 0;     -- precio del Excel
alter table productos add column if not exists ganancia numeric(9,4) not null default 0;   -- % de ganancia
alter table productos add column if not exists imagen text;                                -- URL de la foto
alter table productos add column if not exists clave text;  -- descripción original del Excel (no se edita)
alter table productos add column if not exists borrado boolean not null default false;  -- en la papelera
alter table productos add column if not exists minimo numeric(12,2);  -- compra mínima en el catálogo (vacío = por unidad)
alter table productos add column if not exists cod_prov text;  -- código del proveedor en el Excel (no es tu código; sirve para reconocer productos renombrados)
alter table productos add column if not exists marca text;  -- color en el catálogo: 'sube' (rojo) o 'baja' (verde) respecto al Excel anterior
alter table productos add column if not exists nuevo_ts timestamptz;  -- cuándo apareció en el catálogo (amarillo durante 7 días)
alter table productos alter column codigo drop not null;

-- Versión anterior: "precio" era un número fijo. Ahora pasa a ser el costo,
-- y el precio de venta se calcula solo: costo + % de ganancia.
do $$ begin
  if exists(select 1 from information_schema.columns
            where table_schema='public' and table_name='productos' and column_name='precio' and is_generated='NEVER') then
    execute 'update productos set costo = precio';
    execute 'alter table productos drop column precio';
  end if;
end $$;
alter table productos add column if not exists precio numeric(12,2)
  generated always as (round(costo * (1 + ganancia / 100), 2)) stored;

-- Clave para reconocer cada producto al importar el Excel (por su descripción)
update productos p set clave = s.k
from (select id, lower(regexp_replace(trim(nombre), '\s+', ' ', 'g')) k,
             row_number() over (partition by lower(regexp_replace(trim(nombre), '\s+', ' ', 'g')) order by id) n
      from productos) s
where p.id = s.id and s.n = 1 and p.clave is null;
create unique index if not exists productos_clave_key on productos(clave);

-- ===================== SECTORES =====================
-- Cada producto puede estar en un sector (Herramientas, Electricidad...). Los sectores se crean desde el panel.
create table if not exists sectores(
  id bigint generated always as identity primary key,
  nombre text not null unique
);
-- Al borrar un sector, sus productos quedan "sin sector" (no se borran)
alter table productos add column if not exists sector_id bigint references sectores(id) on delete set null;
create index if not exists productos_sector_idx on productos(sector_id);
-- Sectores iniciales (solo la primera vez, cuando todavía no hay ninguno)
insert into sectores(nombre)
  select x from unnest(array['Herramientas','Jardinería','Electricidad','Grasas','Lubricantes']) x
  where not exists (select 1 from sectores);

-- ===================== PRESUPUESTOS =====================
create table if not exists presupuestos(
  id bigint generated always as identity primary key,
  fecha timestamptz default now(),
  cliente text,
  total numeric(12,2),
  lineas jsonb
);
-- Presupuestos unificados: los originales guardan en qué presupuesto final quedaron (unificado_en)
-- y el final guarda qué presupuestos junta (une). El final no descuenta stock ni cuenta para el pedido.
alter table presupuestos add column if not exists unificado_en bigint;
alter table presupuestos add column if not exists une bigint[];
-- Entregas: fecha en que se entregó el presupuesto al cliente (vacío = sin entregar)
alter table presupuestos add column if not exists entregado timestamptz;

-- ===================== PEDIDOS AL PROVEEDOR =====================
-- Cada pedido enviado recuerda hasta qué presupuesto incluyó:
-- el siguiente pedido cuenta las ventas a partir de ahí.
create table if not exists pedidos(
  id bigint generated always as identity primary key,
  fecha timestamptz default now(),
  hasta_presupuesto bigint not null default 0,
  lineas jsonb                              -- [{id, nombre, cantidad}] lo que se pidió
);
-- Borrador del pedido (una sola fila): lo que cambias a mano en la pestaña Pedido
-- (cantidades editadas y productos agregados). Se vacía al marcar el pedido como enviado.
create table if not exists pedido_borrador(
  id int primary key default 1 check (id = 1),
  datos jsonb not null default '{}',        -- {ed: {id: {p: cantidad, v: vendido al editar}}, mano: {id: cantidad}}
  actualizado timestamptz default now()
);
insert into pedido_borrador(id) values (1) on conflict (id) do nothing;
alter table pedido_borrador enable row level security;
drop policy if exists "admin pedido_borrador" on pedido_borrador;
create policy "admin pedido_borrador" on pedido_borrador for all to authenticated using (true) with check (true);
revoke all on pedido_borrador from anon;
-- ===================== PEDIDOS WEB (CARRITO DEL CATÁLOGO) =====================
-- Lo que los clientes arman en el carrito y envían. No descuenta stock:
-- desde el panel (pestaña "Pedidos web") se pasa a presupuesto y ahí se descuenta.
create table if not exists solicitudes(
  id bigint generated always as identity primary key,
  fecha timestamptz default now(),
  cliente text not null,
  telefono text,
  nota text,
  total numeric(12,2),                      -- total estimado con los precios del momento
  lineas jsonb not null,                    -- [{id, codigo, nombre, precio, cantidad, reservado}]
  estado text not null default 'nuevo',     -- nuevo · presupuestado · descartado
  presupuesto_id bigint
);
create index if not exists solicitudes_estado_idx on solicitudes(estado, id);

-- ===================== PERMISOS =====================
alter table solicitudes enable row level security;
drop policy if exists "admin solicitudes" on solicitudes;
-- Solo tú (con sesión) ves y cambias los pedidos web. Los clientes los envían con enviar_solicitud().
create policy "admin solicitudes" on solicitudes for all to authenticated using (true) with check (true);
alter table productos enable row level security;
alter table presupuestos enable row level security;
alter table pedidos enable row level security;
drop policy if exists "admin pedidos" on pedidos;
create policy "admin pedidos" on pedidos for all to authenticated using (true) with check (true);
alter table sectores enable row level security;
drop policy if exists "ver sectores" on sectores;
drop policy if exists "admin sectores" on sectores;
create policy "ver sectores" on sectores for select using (true);
create policy "admin sectores" on sectores for all to authenticated using (true) with check (true);
drop policy if exists "catalogo publico" on productos;
drop policy if exists "admin productos" on productos;
drop policy if exists "admin presupuestos" on presupuestos;
-- Cualquiera puede VER el catálogo; solo usuarios con sesión pueden modificar
create policy "catalogo publico" on productos for select using (activo and not borrado);
create policy "admin productos" on productos for all to authenticated using (true) with check (true);
create policy "admin presupuestos" on presupuestos for all to authenticated using (true) with check (true);
-- OFERTAS: con la tilde "oferta", el producto se vende con otra ganancia (más baja) mientras la tilde esté puesta.
-- precio_oferta se calcula solo (como precio); vacío = el producto no está en oferta.
alter table productos add column if not exists oferta boolean not null default false;
alter table productos add column if not exists ganancia_oferta numeric;
alter table productos add column if not exists precio_oferta numeric(12,2)
  generated always as (case when oferta and ganancia_oferta is not null then round(costo * (1 + ganancia_oferta / 100), 2) end) stored;
-- Los visitantes no pueden ver tu costo ni tu % de ganancia
revoke select on productos from anon;
grant select (id, codigo, nombre, precio, imagen, stock, activo, borrado, sector_id, minimo, marca, nuevo_ts, oferta, precio_oferta) on productos to anon;

-- ===================== COLORES DEL CATÁLOGO =====================
-- Amarillo = producto nuevo: se marca la hora en que aparece en el catálogo por primera vez
-- (tiene código, está visible y no está en la papelera). El catálogo lo pinta 7 días.
-- Los productos que ya se veían reciben una fecha vieja, así no se pintan nunca.
update productos set nuevo_ts = '2000-01-01'
 where nuevo_ts is null and coalesce(codigo,'') <> '' and activo and not borrado;
create or replace function tg_nuevo() returns trigger language plpgsql set search_path = public as $$
begin
  if new.nuevo_ts is null and coalesce(new.codigo, '') <> '' and new.activo and not new.borrado
     and (tg_op = 'INSERT' or not (coalesce(old.codigo, '') <> '' and old.activo and not old.borrado)) then
    new.nuevo_ts := now();
  end if;
  return new;
end $$;
drop trigger if exists productos_nuevo on productos;
create trigger productos_nuevo before insert or update of codigo, activo, borrado on productos
  for each row execute function tg_nuevo();
-- "Volvió a entrar" en el catálogo: cuándo entró mercadería (el stock subió por recepción o carga a mano,
-- tuviera o no stock antes). Se muestra 7 días. No cuenta el stock que vuelve al anular un presupuesto
-- o rechazar/cambiar un pedido web.
alter table productos add column if not exists repuesto_ts timestamptz;
grant select (repuesto_ts) on productos to anon;
create or replace function public.tg_repuesto() returns trigger language plpgsql set search_path=public as $$
begin
  if coalesce(new.stock, 0) > coalesce(old.stock, 0) and coalesce(new.stock, 0) > 0
     and current_query() !~* '(anular_presupuesto|estado_solicitud|cantidad_solicitud)' then
    new.repuesto_ts := now();
  end if;
  return new;
end $$;
drop trigger if exists productos_repuesto on productos;
create trigger productos_repuesto before update of stock on productos for each row execute function public.tg_repuesto();
revoke execute on function public.tg_repuesto() from public, anon, authenticated;

-- ===================== COMPRA POR CANTIDAD FIJA (PLATA A SEPARAR) =====================
-- Productos que se compran de a muchas unidades (bulto de fichas, canillas de a 100…): no entran en el
-- pedido común. Cada venta suma a compra_vendido: esas unidades, a costo, son la plata a separar.
-- Son columnas internas: el catálogo público no las ve (ver el grant de arriba).
alter table productos add column if not exists compra_cant numeric;        -- se compra de a tantas (null = pedido común)
alter table productos add column if not exists compra_aviso numeric;       -- avisar cuando el stock llegue a esto
alter table productos add column if not exists compra_vendido numeric not null default 0;     -- vendidas desde la última compra
alter table productos add column if not exists compra_pendiente boolean not null default false; -- comprado, falta sumar el stock

-- ===================== CAJA =====================
-- Cada movimiento guarda cuánto suma o resta al capital, a la ganancia y a la deuda del cliente.
-- Los saldos son la suma de los movimientos: borrar un movimiento mal cargado corrige todo.
create table if not exists caja_mov(
  id bigint generated always as identity primary key,
  fecha timestamptz default now(),
  tipo text not null check (tipo in ('cobro','fiado','compra','gasto','retiro','inicial')),
  detalle text,                         -- proveedor, tipo de gasto o aclaración
  cliente text,
  monto numeric not null default 0,
  capital numeric not null default 0,
  ganancia numeric not null default 0,
  deuda numeric not null default 0,     -- + el cliente debe más, - pagó deuda
  bulto boolean not null default false  -- compra de bulto: se paga con la plata a separar
);
-- Descuento al cobrar: no entra a la caja, pero baja la deuda del cliente (26/11/2026)
alter table caja_mov add column if not exists descuento numeric not null default 0;
alter table caja_mov add column if not exists descuento_pct numeric not null default 0;
-- Compra que es el pago del pedido de la semana pasada: no se resta de "Plata que entró" de esta semana (26/11/2026)
alter table caja_mov add column if not exists ped_ant boolean not null default false;
-- costo_vendido: costo de lo vendido desde que existe la Caja (sin los productos con compra por cantidad).
create table if not exists caja_config(
  id int primary key default 1 check (id = 1),
  divisor numeric not null default 1.3,
  costo_vendido numeric not null default 0
);
insert into caja_config(id) values (1) on conflict (id) do nothing;
-- "Vendido" en la Caja: fechas elegidas a mano (vacío = semana de sábado a viernes)
alter table caja_config add column if not exists ven_desde date;
alter table caja_config add column if not exists ven_hasta date;
-- "Mercadería vendida sin reponer" = costo_vendido − compras. Si las compras pagadas pasan lo vendido a costo
-- (el pedido trajo mercadería extra), queda en 0 y vuelve a contar desde ahí: lo extra es stock nuevo.
create or replace function public.tg_compra_reponer() returns trigger language plpgsql security definer set search_path=public as $$
begin
  update caja_config set costo_vendido = greatest(costo_vendido,
    coalesce((select sum(monto) from caja_mov where tipo = 'compra' and not coalesce(bulto, false)), 0)) where id = 1;
  return null;
end $$;
drop trigger if exists compra_reponer on caja_mov;
create trigger compra_reponer after insert or update on caja_mov for each row when (new.tipo = 'compra') execute function public.tg_compra_reponer();
revoke execute on function public.tg_compra_reponer() from public, anon, authenticated;
alter table caja_mov enable row level security;
alter table caja_config enable row level security;
drop policy if exists "admin caja_mov" on caja_mov;
create policy "admin caja_mov" on caja_mov for all to authenticated using (true) with check (true);
drop policy if exists "admin caja_config" on caja_config;
create policy "admin caja_config" on caja_config for all to authenticated using (true) with check (true);
revoke all on caja_mov from anon;
revoke all on caja_config from anon;

-- Lista de clientes: la usan Nuevo presupuesto, Pedidos web y Caja. Los que ya estaban en la Caja se pasan solos.
create table if not exists clientes(
  id bigint generated always as identity primary key,
  nombre text not null,
  telefono text
);
create unique index if not exists clientes_nombre_uq on clientes(lower(nombre));
insert into clientes(nombre)
  select distinct on (lower(cliente)) cliente from caja_mov where cliente is not null and trim(cliente) <> ''
  on conflict do nothing;
alter table clientes enable row level security;
drop policy if exists "admin clientes" on clientes;
create policy "admin clientes" on clientes for all to authenticated using (true) with check (true);
revoke all on clientes from anon;
-- Día de entrega de cada cliente (lun, mar, mie, jue, vie, sab). Sirve para filtrar el Historial por día de reparto.
alter table clientes add column if not exists dia_entrega text;
alter table clientes drop constraint if exists clientes_dia_entrega_chk;
alter table clientes add constraint clientes_dia_entrega_chk check (dia_entrega is null or dia_entrega in ('lun','mar','mie','jue','vie','sab'));

-- ===================== MOSQUITEROS =====================
-- Precios del cotizador de mosquiteros (una sola fila). Solo tú (con sesión) los ves y cambias.
create table if not exists mosq_config(
  id int primary key default 1 check (id = 1),
  datos jsonb not null default '{}'  -- {marco, travesano, tope, tejido, burlete, escuadra, tornillo, tornillo_trav, patin_sup, patin_inf, ganancia, sierra, despunte}
);
alter table mosq_config enable row level security;
drop policy if exists "admin mosq_config" on mosq_config;
create policy "admin mosq_config" on mosq_config for all to authenticated using (true) with check (true);
revoke all on mosq_config from anon;
-- Historial de presupuestos de mosquiteros (aparte del Historial de la ferretería: no toca stock ni pedidos).
create table if not exists mosq_presupuestos(
  id bigint generated always as identity primary key,
  fecha timestamptz default now(),
  cliente text, telefono text, direccion text,
  total numeric,                       -- total de los mosquiteros al guardar (sin colocación)
  colocacion numeric default 0,
  items jsonb                          -- los mosquiteros: [{ub, li, co, fi, an, al, ca, tr, tra, to, precio}]
);
alter table mosq_presupuestos enable row level security;
drop policy if exists "admin mosq_presupuestos" on mosq_presupuestos;
create policy "admin mosq_presupuestos" on mosq_presupuestos for all to authenticated using (true) with check (true);
revoke all on mosq_presupuestos from anon;

-- ===================== AVISO DE CAMBIOS =====================
-- Una sola fila con la hora del último cambio en productos.
-- El catálogo la consulta cada pocos segundos y, si cambió, recarga los productos.
create table if not exists cambios(id int primary key default 1, ts timestamptz not null default now());
insert into cambios(id) values (1) on conflict (id) do nothing;
alter table cambios enable row level security;
drop policy if exists "leer cambios" on cambios;
create policy "leer cambios" on cambios for select using (true);
create or replace function marcar_cambio() returns trigger
language plpgsql security definer set search_path = public as $$
begin update cambios set ts = now() where id = 1; return null; end $$;
drop trigger if exists productos_cambio on productos;
create trigger productos_cambio after insert or update or delete on productos
  for each statement execute function marcar_cambio();
drop trigger if exists sectores_cambio on sectores;
create trigger sectores_cambio after insert or update or delete on sectores
  for each statement execute function marcar_cambio();

-- ===================== IMÁGENES =====================
insert into storage.buckets (id, name, public) values ('imagenes', 'imagenes', true)
  on conflict (id) do update set public = true;
drop policy if exists "admin imagenes" on storage.objects;
create policy "admin imagenes" on storage.objects for all to authenticated
  using (bucket_id = 'imagenes') with check (bucket_id = 'imagenes');

-- ===================== NOTA DE PEDIDO =====================
-- La última nota del proveedor que importaste (con los precios actuales) se guarda aquí
-- para completar el pedido con ella. Carpeta privada: tus costos no son públicos.
insert into storage.buckets (id, name, public) values ('notas', 'notas', false)
  on conflict (id) do update set public = false;
drop policy if exists "admin notas" on storage.objects;
create policy "admin notas" on storage.objects for all to authenticated
  using (bucket_id = 'notas') with check (bucket_id = 'notas');

-- ===================== FUNCIONES =====================
-- Importa filas del Excel. Reconoce cada producto por su descripción ORIGINAL del Excel,
-- así que puedes cambiar la descripción visible y el código sin perder el vínculo.
-- Existentes: actualiza costo (y stock si viene). Nuevos: los crea con p_ganancia.
-- Los que están en la papelera se ignoran (no se actualizan ni se vuelven a crear).
-- Renombrados: si la fila trae "reemplaza" (id de un producto que confirmaste en el panel), ese producto
-- pasa a usar la descripción nueva del proveedor en vez de crear otro. Conserva tu código, ganancia,
-- foto, sector y stock; la descripción visible cambia solo si no la habías editado.
-- "cod" es el código del proveedor: se guarda en cod_prov (tu código no se toca).
-- Colores: compara el costo nuevo con el del Excel anterior → 'sube' (rojo), 'baja' (verde) o nada.
-- Diferencias de menos del 0,5 % (redondeos) no cuentan. p_limpiar (el panel lo manda en el primer bloque)
-- borra los colores del Excel anterior: el color dura hasta el próximo Excel.
create or replace function marca_precio(viejo numeric, nuevo numeric) returns text
language sql immutable as $$
  select case when coalesce(viejo, 0) <= 0 then null
              when nuevo > viejo * 1.005 then 'sube'
              when nuevo < viejo * 0.995 then 'baja' end $$;
drop function if exists importar_productos(jsonb, numeric);
create or replace function importar_productos(p_filas jsonb, p_ganancia numeric, p_limpiar boolean default false)
returns json language plpgsql as $$
declare f jsonb; d text; k text; b boolean; r bigint; vieja text;
        nuevos int := 0; actualizados int := 0; omitidos int := 0; reemplazados int := 0;
begin
  if p_limpiar then update productos set marca = null where marca is not null; end if;
  for f in select * from jsonb_array_elements(p_filas) loop
    d := regexp_replace(trim(f->>'descripcion'), '\s+', ' ', 'g');
    k := lower(d);
    continue when k = '';
    r := (f->>'reemplaza')::bigint;
    if r is not null and not exists(select 1 from productos where clave = k) then
      select clave into vieja from productos where id = r and not borrado;
      if found then
        update productos set clave = k,
          nombre = case when lower(regexp_replace(trim(nombre), '\s+', ' ', 'g')) = vieja then d else nombre end,
          marca = marca_precio(costo, (f->>'costo')::numeric),
          costo = (f->>'costo')::numeric, stock = coalesce((f->>'stock')::numeric, stock),
          cod_prov = coalesce(nullif(f->>'cod', ''), cod_prov)
          where id = r;
        reemplazados := reemplazados + 1;
        continue;
      end if;
    end if;
    select borrado into b from productos where clave = k;
    if not found then
      insert into productos(clave, nombre, costo, ganancia, stock, cod_prov)
        values (k, d, (f->>'costo')::numeric, coalesce(p_ganancia, 0), coalesce((f->>'stock')::numeric, 0),
                nullif(f->>'cod', ''));
      nuevos := nuevos + 1;
    elsif b then
      omitidos := omitidos + 1;
    else
      update productos set marca = marca_precio(costo, (f->>'costo')::numeric),
                           costo = (f->>'costo')::numeric,
                           stock = coalesce((f->>'stock')::numeric, stock),
                           cod_prov = coalesce(nullif(f->>'cod', ''), cod_prov)
        where clave = k;
      actualizados := actualizados + 1;
    end if;
  end loop;
  return json_build_object('nuevos', nuevos, 'actualizados', actualizados, 'omitidos', omitidos, 'reemplazados', reemplazados);
end $$;

-- Crea el presupuesto y descuenta el stock en una sola operación.
-- Los precios se toman de la base de datos (no del navegador).
-- De cada producto se descuenta y se cobra solo lo que hay en stock ("disponible").
-- Lo que falta queda registrado para mostrarlo en rojo en el PDF.
-- Si viene de un pedido web (p_solicitud), primero se devuelve lo que ese pedido tenía reservado
-- y después se descuenta lo del presupuesto: así no se descuenta dos veces aunque cambies cantidades.
drop function if exists crear_presupuesto(text, jsonb);
drop function if exists crear_presupuesto(text, jsonb, bigint);
create function crear_presupuesto(p_cliente text, p_lineas jsonb, p_solicitud bigint default null)
returns jsonb language plpgsql as $$
declare l jsonb; n bigint; t numeric := 0; c numeric; d numeric; pr record; lineas jsonb := '[]'; s record;
begin
  if p_solicitud is not null then
    select * into s from solicitudes where id = p_solicitud for update;
    if not found then raise exception 'No existe el pedido web Nº %', p_solicitud; end if;
    if s.estado <> 'nuevo' then raise exception 'El pedido web Nº % ya no está pendiente (%)', p_solicitud, s.estado; end if;
    for l in select * from jsonb_array_elements(s.lineas) loop
      update productos set stock = stock + coalesce((l->>'reservado')::numeric, 0)
        where id = (l->>'id')::bigint and coalesce((l->>'reservado')::numeric, 0) > 0;
    end loop;
  end if;
  for l in select * from jsonb_array_elements(p_lineas) loop
    c := (l->>'cantidad')::numeric;
    if c is null or c < 0 then raise exception 'Cantidad no válida: %', l->>'nombre'; end if;
    -- en oferta se cobra el precio de oferta; "antes" guarda el precio normal para mostrarlo tachado
    select id, codigo, nombre, coalesce(precio_oferta, precio) precio, precio_oferta is not null oferta, precio antes,
           stock, costo, compra_cant into pr from productos where id = (l->>'id')::bigint for update;
    if not found then raise exception 'Producto no encontrado: %', l->>'nombre'; end if;
    d := least(c, greatest(pr.stock, 0));
    if d > 0 then
      update productos set stock = stock - d,
        compra_vendido = compra_vendido + case when compra_cant is not null then d else 0 end
        where id = pr.id;
      -- para la Caja: mercadería vendida que hay que reponer (rep = esta línea se contó)
      if pr.compra_cant is null then
        update caja_config set costo_vendido = costo_vendido + d * coalesce(pr.costo, 0) where id = 1;
      end if;
    end if;
    lineas := lineas || (jsonb_build_object('id', pr.id, 'codigo', pr.codigo, 'nombre', pr.nombre,
                                           'precio', pr.precio, 'cantidad', c, 'disponible', d,
                                           'costo', coalesce(pr.costo, 0), 'rep', pr.compra_cant is null)
              || case when pr.oferta then jsonb_build_object('oferta', true, 'antes', pr.antes) else '{}' end);
    t := t + d * pr.precio;
  end loop;
  insert into presupuestos(cliente, total, lineas) values (p_cliente, t, lineas) returning id into n;
  if p_solicitud is not null then
    update solicitudes set estado = 'presupuestado', presupuesto_id = n where id = p_solicitud;
  end if;
  return jsonb_build_object('id', n, 'total', t, 'lineas', lineas);
end $$;

-- Anular productos de un presupuesto (o todos): devuelve al stock lo que se había descontado
-- ("disponible", no lo pedido) y la línea queda marcada "anulado": no sale en el PDF ni se pide al proveedor.
-- p_lineas son las posiciones de las líneas (0, 1, 2…). Una línea ya anulada no se devuelve dos veces.
-- Si el presupuesto se cargó en la Caja, lo anulado se le descuenta al cliente de su deuda
-- (si ya lo había pagado, le queda a favor). La plata de la caja no cambia.
create or replace function anular_presupuesto(p_id bigint, p_lineas int[])
returns jsonb language plpgsql as $$
declare pr record; l jsonb; i int := 0; d numeric; nuevas jsonb := '[]'; t numeric := 0; st jsonb := '[]'; v numeric; cli text; baja numeric := 0;
begin
  select * into pr from presupuestos where id = p_id for update;
  if not found then raise exception 'No existe el presupuesto Nº %', p_id; end if;
  if pr.une is not null or pr.unificado_en is not null then
    raise exception 'El presupuesto Nº % está unificado. Primero deshacé la unificación.', p_id; end if;
  for l in select * from jsonb_array_elements(pr.lineas) loop
    if i = any(p_lineas) and not coalesce((l->>'anulado')::boolean, false) then
      d := coalesce((l->>'disponible')::numeric, (l->>'cantidad')::numeric, 0);
      if d > 0 then
        update productos set stock = stock + d, compra_vendido = greatest(0, compra_vendido - d)
          where id = (l->>'id')::bigint returning stock into v;
        if found then st := st || jsonb_build_object('id', (l->>'id')::bigint, 'stock', v); end if;
        if coalesce((l->>'rep')::boolean, false) then
          update caja_config set costo_vendido = greatest(0, costo_vendido - d * coalesce((l->>'costo')::numeric, 0)) where id = 1;
        end if;
      end if;
      l := l || '{"anulado": true}';
    end if;
    if not coalesce((l->>'anulado')::boolean, false) then
      t := t + coalesce((l->>'disponible')::numeric, (l->>'cantidad')::numeric, 0) * coalesce((l->>'precio')::numeric, 0);
    end if;
    nuevas := nuevas || jsonb_build_array(l);
    i := i + 1;
  end loop;
  update presupuestos set lineas = nuevas, total = t where id = p_id;
  select cliente into cli from caja_mov where detalle = 'Presupuesto Nº ' || p_id and cliente is not null order by id limit 1;
  baja := round(coalesce(pr.total, 0) - t, 2);
  if cli is not null and baja > 0 then
    insert into caja_mov(tipo, cliente, detalle, monto, deuda)
      values ('fiado', cli, 'Anulación del presupuesto Nº ' || p_id, baja, -baja);
  else baja := 0;
  end if;
  return jsonb_build_object('lineas', nuevas, 'total', t, 'stock', st, 'cliente', cli, 'baja_deuda', baja);
end $$;
revoke execute on function anular_presupuesto(bigint, int[]) from public, anon;
grant execute on function anular_presupuesto(bigint, int[]) to authenticated;

-- Unificar varios presupuestos de un cliente en uno final (para mandarle un solo PDF).
-- No toca el stock (ya se descontó con cada presupuesto), ni la Caja (la deuda ya está cargada),
-- ni el pedido al proveedor (las ventas se siguen contando por los presupuestos originales).
-- Un mismo producto se suma en una línea si tiene el mismo precio; lo que salió sin stock sigue en rojo.
create or replace function unificar_presupuestos(p_ids bigint[])
returns jsonb language plpgsql as $$
declare pr record; l jsonb; lineas jsonb := '[]'; t numeric := 0; n bigint; cli text; k int; ids bigint[];
begin
  select array_agg(distinct x order by x) into ids from unnest(p_ids) x;
  if coalesce(array_length(ids, 1), 0) < 2 then raise exception 'Elegí al menos dos presupuestos'; end if;
  for pr in select * from presupuestos where id = any(ids) order by id for update loop
    if pr.une is not null then raise exception 'El Nº % ya es un presupuesto unificado', pr.id; end if;
    if pr.unificado_en is not null then raise exception 'El Nº % ya está unificado en el Nº %', pr.id, pr.unificado_en; end if;
    cli := coalesce(cli, pr.cliente);
    for l in select * from jsonb_array_elements(coalesce(pr.lineas, '[]')) loop
      continue when coalesce((l->>'anulado')::boolean, false);
      k := null;
      select i - 1 into k from jsonb_array_elements(lineas) with ordinality e(x, i)
        where x->>'id' = l->>'id' and (x->>'precio')::numeric = (l->>'precio')::numeric limit 1;
      if k is null then
        lineas := lineas || jsonb_build_array(jsonb_build_object('id', (l->>'id')::bigint, 'codigo', l->'codigo', 'nombre', l->>'nombre',
          'precio', (l->>'precio')::numeric, 'cantidad', coalesce((l->>'cantidad')::numeric, 0),
          'disponible', coalesce((l->>'disponible')::numeric, (l->>'cantidad')::numeric, 0))
          || case when coalesce((l->>'oferta')::boolean, false) then jsonb_build_object('oferta', true, 'antes', l->'antes') else '{}' end);
      else
        lineas := jsonb_set(lineas, array[k::text], (lineas->k) || jsonb_build_object(
          'cantidad', (lineas->k->>'cantidad')::numeric + coalesce((l->>'cantidad')::numeric, 0),
          'disponible', (lineas->k->>'disponible')::numeric + coalesce((l->>'disponible')::numeric, (l->>'cantidad')::numeric, 0)));
      end if;
      t := t + coalesce((l->>'disponible')::numeric, (l->>'cantidad')::numeric, 0) * coalesce((l->>'precio')::numeric, 0);
    end loop;
  end loop;
  if (select count(*) from presupuestos where id = any(ids)) <> array_length(ids, 1) then
    raise exception 'Algún presupuesto elegido ya no existe'; end if;
  insert into presupuestos(cliente, total, lineas, une) values (cli, t, lineas, ids) returning id into n;
  update presupuestos set unificado_en = n where id = any(ids);
  return jsonb_build_object('id', n, 'total', t, 'lineas', lineas, 'une', to_jsonb(ids), 'cliente', cli);
end $$;
revoke execute on function unificar_presupuestos(bigint[]) from public, anon;
grant execute on function unificar_presupuestos(bigint[]) to authenticated;

-- Deshace una unificación: borra el presupuesto final y los originales vuelven a quedar sueltos.
create or replace function deshacer_unificacion(p_id bigint)
returns void language plpgsql as $$
begin
  if not exists(select 1 from presupuestos where id = p_id and une is not null) then
    raise exception 'El Nº % no es un presupuesto unificado', p_id; end if;
  update presupuestos set unificado_en = null where unificado_en = p_id;
  delete from presupuestos where id = p_id;
end $$;
revoke execute on function deshacer_unificacion(bigint) from public, anon;
grant execute on function deshacer_unificacion(bigint) to authenticated;

-- Importar Excel de cantidades: SUMA la cantidad al stock que ya tiene cada producto.
-- Recibe [{id, cantidad}] (el panel ya reconoció cada fila). Los productos en la papelera se ignoran.
create or replace function sumar_stock(p_filas jsonb)
returns int language plpgsql as $$
declare f jsonb; n int := 0;
begin
  for f in select * from jsonb_array_elements(p_filas) loop
    update productos set stock = stock + (f->>'cantidad')::numeric
      where id = (f->>'id')::bigint and not borrado;
    if found then n := n + 1; end if;
  end loop;
  return n;
end $$;

-- Carrito del catálogo: el cliente envía su pedido. Los precios y nombres se toman de la base
-- (no del navegador) y se ignoran los productos ocultos o en la papelera.
-- El stock se RESERVA en el momento (se descuenta lo que haya; queda como "reservado" en cada línea),
-- así el catálogo muestra enseguida lo que queda. Al pasarlo a presupuesto no se descuenta otra vez;
-- si se descarta, el stock vuelve.
-- Límites para evitar abusos: textos cortos, hasta 300 productos y 30 pedidos cada 10 minutos.
create or replace function enviar_solicitud(p_cliente text, p_telefono text, p_nota text, p_lineas jsonb)
returns jsonb language plpgsql security definer set search_path = public as $$
declare l jsonb; c numeric; d numeric; pr record; lineas jsonb := '[]'; t numeric := 0; n bigint; falta boolean := false;
begin
  p_cliente := left(trim(coalesce(p_cliente, '')), 100);
  p_telefono := left(trim(coalesce(p_telefono, '')), 40);
  p_nota := left(trim(coalesce(p_nota, '')), 1000);
  if p_cliente = '' then raise exception 'Falta el nombre'; end if;
  if jsonb_typeof(p_lineas) is distinct from 'array' or jsonb_array_length(p_lineas) = 0 then
    raise exception 'El carrito está vacío'; end if;
  if jsonb_array_length(p_lineas) > 300 then raise exception 'Demasiados productos en el carrito'; end if;
  if (select count(*) from solicitudes where fecha > now() - interval '10 minutes') >= 30 then
    raise exception 'Hay muchos pedidos seguidos. Probá de nuevo en unos minutos'; end if;
  for l in select * from jsonb_array_elements(p_lineas) loop
    c := (l->>'cantidad')::numeric;
    if c is null or c <= 0 or c > 100000 then raise exception 'Cantidad no válida'; end if;
    select id, codigo, nombre, coalesce(precio_oferta, precio) precio, precio_oferta is not null oferta, precio antes,
           stock, minimo into pr from productos
      where id = (l->>'id')::bigint and activo and not borrado for update;
    continue when not found;
    continue when coalesce(pr.precio, 0) <= 0;  -- a $ 0 no se vende por el carrito
    -- respeta la compra mínima: se vende de a esa cantidad (6, 12, 18…); lo que no llega se sube al múltiplo siguiente
    if coalesce(pr.minimo, 0) > 1 then c := ceil(c / pr.minimo - 1e-9) * pr.minimo; end if;
    d := least(c, greatest(pr.stock, 0));
    if d > 0 then update productos set stock = stock - d where id = pr.id; end if;
    if d < c then falta := true; end if;
    lineas := lineas || (jsonb_build_object('id', pr.id, 'codigo', pr.codigo, 'nombre', pr.nombre,
                                           'precio', pr.precio, 'cantidad', c, 'reservado', d)
              || case when pr.oferta then jsonb_build_object('oferta', true, 'antes', pr.antes) else '{}' end);
    t := t + c * pr.precio;
  end loop;
  if jsonb_array_length(lineas) = 0 then raise exception 'Los productos del carrito ya no están disponibles'; end if;
  insert into solicitudes(cliente, telefono, nota, total, lineas)
    values (p_cliente, nullif(p_telefono, ''), nullif(p_nota, ''), t, lineas) returning id into n;
  return jsonb_build_object('id', n, 'total', t, 'falta', falta);
end $$;
revoke execute on function enviar_solicitud(text, text, text, jsonb) from public;
grant execute on function enviar_solicitud(text, text, text, jsonb) to anon, authenticated;

-- Pedidos web: descartar devuelve al stock lo reservado; recuperar un descartado lo vuelve a reservar.
create or replace function estado_solicitud(p_id bigint, p_estado text)
returns void language plpgsql as $$
declare s record; l jsonb; c numeric; d numeric; st numeric; nuevas jsonb := '[]';
begin
  select * into s from solicitudes where id = p_id for update;
  if not found then raise exception 'No existe el pedido web Nº %', p_id; end if;
  if s.estado = 'nuevo' and p_estado = 'descartado' then
    for l in select * from jsonb_array_elements(s.lineas) loop
      update productos set stock = stock + coalesce((l->>'reservado')::numeric, 0)
        where id = (l->>'id')::bigint and coalesce((l->>'reservado')::numeric, 0) > 0;
      nuevas := nuevas || jsonb_set(l, '{reservado}', '0');
    end loop;
  elsif s.estado = 'descartado' and p_estado = 'nuevo' then
    for l in select * from jsonb_array_elements(s.lineas) loop
      c := (l->>'cantidad')::numeric;
      select stock into st from productos where id = (l->>'id')::bigint for update;
      d := case when found then least(c, greatest(st, 0)) else 0 end;
      if d > 0 then update productos set stock = stock - d where id = (l->>'id')::bigint; end if;
      nuevas := nuevas || jsonb_set(l, '{reservado}', to_jsonb(d));
    end loop;
  else
    raise exception 'No se puede pasar el pedido de "%" a "%"', s.estado, p_estado;
  end if;
  update solicitudes set estado = p_estado, lineas = nuevas where id = p_id;
end $$;
revoke execute on function estado_solicitud(bigint, text) from public, anon;
grant execute on function estado_solicitud(bigint, text) to authenticated;

-- Pedidos web: cambiar la cantidad de un producto de un pedido nuevo (0 = quitarlo).
-- Devuelve al stock lo que tenía reservado y vuelve a reservar la cantidad nueva (lo que haya).
create or replace function cantidad_solicitud(p_id bigint, p_producto bigint, p_cantidad numeric)
returns jsonb language plpgsql as $$
declare s record; l jsonb; v_nuevas jsonb := '[]'; v_total numeric := 0; v_r numeric; v_d numeric; v_st numeric; v_hay boolean := false;
begin
  if p_cantidad is null or p_cantidad < 0 or p_cantidad > 100000 then raise exception 'Cantidad no válida'; end if;
  select * into s from solicitudes where id = p_id for update;
  if not found then raise exception 'No existe el pedido web Nº %', p_id; end if;
  if s.estado <> 'nuevo' then raise exception 'Solo se pueden editar pedidos nuevos (este está %)', s.estado; end if;
  for l in select * from jsonb_array_elements(s.lineas) loop
    if (l->>'id')::bigint = p_producto then
      v_hay := true;
      v_r := coalesce((l->>'reservado')::numeric, 0);
      update productos set stock = stock + v_r where id = p_producto returning stock into v_st;
      v_d := least(p_cantidad, greatest(coalesce(v_st, 0), 0));
      if v_d > 0 then update productos set stock = stock - v_d where id = p_producto returning stock into v_st; end if;
      if p_cantidad > 0 then
        l := jsonb_set(jsonb_set(l, '{cantidad}', to_jsonb(p_cantidad)), '{reservado}', to_jsonb(v_d));
      else
        l := null;
      end if;
    end if;
    if l is not null then
      v_nuevas := v_nuevas || l;
      v_total := v_total + (l->>'cantidad')::numeric * (l->>'precio')::numeric;
    end if;
  end loop;
  if not v_hay then raise exception 'Ese producto ya no está en el pedido'; end if;
  if jsonb_array_length(v_nuevas) = 0 then raise exception 'No se puede dejar el pedido vacío: usa Descartar'; end if;
  update solicitudes set lineas = v_nuevas, total = v_total where id = p_id;
  return jsonb_build_object('lineas', v_nuevas, 'total', v_total, 'stock', v_st);
end $$;
revoke execute on function cantidad_solicitud(bigint, bigint, numeric) from public, anon;
grant execute on function cantidad_solicitud(bigint, bigint, numeric) to authenticated;

revoke execute on function importar_productos(jsonb, numeric, boolean) from public, anon;
revoke execute on function sumar_stock(jsonb) from public, anon;
grant execute on function sumar_stock(jsonb) to authenticated;
revoke execute on function crear_presupuesto(text, jsonb, bigint) from public, anon;
grant execute on function importar_productos(jsonb, numeric, boolean) to authenticated;
grant execute on function crear_presupuesto(text, jsonb, bigint) to authenticated;

-- ===================== AVISO POR TELEGRAM =====================
-- Cada pedido web nuevo te llega como mensaje de Telegram (ver LEEME.md, "Aviso por Telegram").
-- La clave del bot y tu número de chat se guardan en la tabla "telegram": no van en los archivos de GitHub
-- y nadie la puede leer desde el catálogo ni desde el panel (solo el SQL Editor de Supabase).
-- Si Telegram falla o no está configurado, el pedido se guarda igual: solo se pierde el aviso.
create extension if not exists pg_net with schema extensions;
create table if not exists telegram(
  id int primary key default 1 check (id = 1),  -- una sola fila
  token text not null,                          -- clave del bot (te la da @BotFather)
  chat_id text not null                         -- tu número de chat (o el de un grupo)
);
alter table telegram enable row level security;  -- sin políticas: nadie la ve desde la web
revoke all on telegram from anon, authenticated;

-- Números como en el panel: 4.500,00 y cantidades sin ceros de más (1,5)
create or replace function tg_num(x numeric, con_dec boolean default true) returns text
language sql immutable as $$
  select case when con_dec then translate(to_char(x, 'FM999,999,999,990.00'), ',.', '.,')
              else replace(trim_scale(x)::text, '.', ',') end
$$;

-- Manda un mensaje al chat configurado. Devuelve false si falta configurar Telegram.
create or replace function tg_enviar(p_texto text) returns boolean
language plpgsql security definer set search_path = public as $$
declare cfg record;
begin
  select * into cfg from telegram where id = 1;
  if not found then return false; end if;
  perform net.http_post(
    url := 'https://api.telegram.org/bot' || cfg.token || '/sendMessage',
    body := jsonb_build_object('chat_id', cfg.chat_id, 'text', left(p_texto, 4000)),
    headers := '{"Content-Type": "application/json"}',
    timeout_milliseconds := 30000);  -- a veces Telegram tarda más de los 5 s que espera por defecto
  return true;
end $$;
revoke execute on function tg_enviar(text) from public, anon, authenticated;

-- Arma el mensaje de un pedido web nuevo (como mucho 40 productos, para que no sea eterno)
create or replace function tg_pedido() returns trigger
language plpgsql security definer set search_path = public as $$
declare l jsonb; i int := 0; r numeric; txt text; mon text := '$ ';
begin
  begin
    txt := '🛒 Nuevo pedido web Nº ' || new.id || E'\n'
        || 'Cliente: ' || new.cliente || coalesce(' · Tel: ' || new.telefono, '') || E'\n';
    for l in select * from jsonb_array_elements(new.lineas) loop
      i := i + 1;
      if i <= 40 then
        r := (l->>'reservado')::numeric;
        txt := txt || E'\n• ' || tg_num((l->>'cantidad')::numeric, false) || ' × ' || (l->>'nombre')
            || case when r is null or r >= (l->>'cantidad')::numeric then ''
                    when r > 0 then ' (solo había ' || tg_num(r, false) || ')'
                    else ' (sin stock)' end;
      end if;
    end loop;
    if i > 40 then txt := txt || E'\n… y ' || (i - 40) || ' producto(s) más'; end if;
    txt := txt || E'\n\nTotal estimado: ' || mon || tg_num(new.total)
        || coalesce(E'\nNota: ' || new.nota, '')
        || E'\n\nPanel > Pedidos web';
    perform tg_enviar(txt);
  exception when others then
    raise warning 'No se pudo avisar por Telegram: %', sqlerrm;  -- el pedido se guarda igual
  end;
  return new;
end $$;
revoke execute on function tg_pedido() from public, anon, authenticated;
drop trigger if exists aviso_telegram on solicitudes;
create trigger aviso_telegram after insert on solicitudes for each row execute function tg_pedido();

-- Para probar desde el SQL Editor: select probar_telegram();
create or replace function probar_telegram() returns text
language plpgsql security definer set search_path = public as $$
begin
  if not tg_enviar('✅ Aviso de pedidos web activado. Desde ahora te llega un mensaje con cada pedido del catálogo.') then
    return 'Falta cargar la clave del bot y tu número de chat (ver LEEME.md).';
  end if;
  return 'Mensaje enviado. Si no te llega en unos segundos, revisa la clave y el número de chat.';
end $$;
revoke execute on function probar_telegram() from public, anon, authenticated;

-- ===================== BUSCAR POR CÓDIGO DE BARRAS Y POR FOTO =====================
-- barras: el código de barras del producto (se carga en la ficha, escribiéndolo o con la cámara).
-- Se puede poner más de uno separado por espacios o comas (por ejemplo, de dos proveedores).
alter table productos add column if not exists barras text;
grant select (barras) on productos to anon;
-- img_vec: la "huella" de la foto de cada producto, para buscar con una foto en el catálogo.
-- La prepara Administración (botón "Preparar búsqueda por foto"); img es la foto con la que se hizo,
-- así se rehace solo cuando la foto cambia. Va en una tabla aparte para no hacer pesada la lista de productos.
create table if not exists img_vec(
  producto_id bigint primary key references productos(id) on delete cascade,
  img text not null,
  vec text not null
);
alter table img_vec enable row level security;
drop policy if exists "ver img_vec" on img_vec;
drop policy if exists "admin img_vec" on img_vec;
create policy "ver img_vec" on img_vec for select using (exists (select 1 from productos p where p.id = producto_id and p.activo and not p.borrado));
create policy "admin img_vec" on img_vec for all to authenticated using (true) with check (true);
grant select on img_vec to anon;

-- ============ BOT: BOT DE LOS CLIENTES, FRASE DEL DÍA Y PREGUNTAS PRIVADAS (15/12/2026) ============
alter table tffy_config add column if not exists bot_nombre text, add column if not exists bot_img text, add column if not exists bot_color text, add column if not exists frase text;
alter table tffy_config add constraint tffy_config_bot_img_tam check (bot_img is null or length(bot_img) < 200000) not valid;
alter table tffy_preguntas add column if not exists privada boolean not null default false, add column if not exists imagen text;
alter table tffy_preguntas add constraint tffy_preguntas_imagen_tam check (imagen is null or length(imagen) < 700000) not valid;
drop policy if exists "tffy lectura publica" on tffy_preguntas;
create policy "tffy lectura publica" on tffy_preguntas for select to anon, authenticated using (activo and not privada);

-- ============ BOT ADMINISTRATIVO PRIVADO (igual en la compu y en el teléfono) (15/12/2026) ============
create table if not exists bot_admin(id int primary key default 1 check (id = 1), nombre text, img text check (img is null or length(img) < 200000), color text, frases jsonb not null default '[]'::jsonb, cambiado timestamptz not null default now());
insert into bot_admin(id) values (1) on conflict do nothing;
create table if not exists bot_admin_fondos(id bigint generated always as identity primary key, img text not null check (length(img) < 1500000), orden int not null default 0, creado timestamptz not null default now());
alter table bot_admin enable row level security;
alter table bot_admin_fondos enable row level security;
revoke all on bot_admin, bot_admin_fondos from anon;
grant select, insert, update, delete on bot_admin, bot_admin_fondos to authenticated;
create policy "solo admin bot_admin" on bot_admin for all to authenticated using (true) with check (true);
create policy "solo admin bot_admin_fondos" on bot_admin_fondos for all to authenticated using (true) with check (true);

-- Colores del fondo de la frase del día ("#aaaaaa,#bbbbbb,#cccccc"; vacío = arcoíris)
alter table tffy_config add column if not exists frase_colores text;
alter table tffy_config add constraint tffy_config_frase_colores_ok check (frase_colores is null or frase_colores ~ '^(#[0-9a-fA-F]{6})(,#[0-9a-fA-F]{6}){0,4}$') not valid;

-- Temporizador del bot administrativo ({t, fin, c}); bot_admin ya es solo para la sesión abierta
alter table bot_admin add column if not exists timer jsonb;
