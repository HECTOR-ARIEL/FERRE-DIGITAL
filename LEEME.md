# Puesta en marcha (todo gratis)

## 1. Supabase (la base de datos)
1. Crea un proyecto en supabase.com.
2. Ve a SQL Editor, pega el contenido de `supabase.sql` y pulsa Run.
   - Si ya lo habías ejecutado antes, vuelve a ejecutarlo: actualiza la base sin borrar tus productos
     (el precio que tenían pasa a ser el **costo**, con 0 % de ganancia).
3. Authentication > Users > Add user: crea tu usuario (email y contraseña).
4. Authentication > Sign In / Providers: desactiva "Allow new users to sign up", para que nadie más pueda registrarse.
5. Project Settings > API: copia la Project URL y la clave `anon public`, y pégalas en `config.js`.
   En `config.js` también puedes cambiar el nombre del negocio y el símbolo de moneda.

## 2. GitHub Pages (la web)
1. Crea un repositorio nuevo y sube todos los archivos de esta carpeta.
2. Settings > Pages > Deploy from a branch > main, carpeta / (root).
3. Catálogo para clientes: `https://TU-USUARIO.github.io/TU-REPO/`
4. Panel de administración: botón **Administrar** del catálogo (o `.../admin.html`).

## 3. Instalar en el teléfono o el ordenador
Abre `admin.html` y usa "Instalar" (Chrome/Edge) o "Añadir a pantalla de inicio" (Safari/Chrome móvil).

## Cómo funcionan los precios
- **Costo**: el precio que viene en el Excel.
- **Ganancia %**: la pones tú, por producto o a muchos a la vez (filtra con el buscador y pulsa "Aplicar").
- **Precio venta** = costo + ganancia. Es el que ve el cliente. Si escribes el precio de venta a mano, se calcula la ganancia.
- Los visitantes del catálogo nunca ven tu costo ni tu ganancia.

## Excel
Primera fila con las columnas: `descripcion` y `precio` (el costo) y, opcionalmente, `stock`.
(También se aceptan `nombre`/`producto` en lugar de `descripcion`, y `costo` en lugar de `precio`.)

Cada producto se reconoce por su **descripción original del Excel**, no por el código:
- Si la descripción ya existe, se actualiza el costo (y el stock si viene). Tu código, descripción editada, ganancia e imagen se mantienen.
- Si no existe, se crea con el % de ganancia indicado en "Ganancia para productos nuevos".
- Si cambias la descripción en el panel, el producto sigue vinculado a su fila del Excel.
- Si en el Excel del proveedor cambia la descripción, al importar aparece la lista **"¿Son el mismo producto con otro nombre?"**:
  - Muestra cada descripción nueva junto al producto anterior que se le parece (y que ya no viene en el Excel).
  - Vienen marcados los casi iguales; los dudosos (por ejemplo "PLOMADA 400GR" → "PLOMADA 500GR") vienen sin marcar.
  - Los marcados **reemplazan** al producto anterior: cambia la descripción del proveedor y el costo, y se conservan tu código, ganancia, foto, sector, stock e historial. Si no habías editado la descripción, también se actualiza la que se ve.
  - Los no marcados se crean como productos nuevos, como antes.
- El código del Excel se guarda como **código del proveedor** (no reemplaza tu código). Si un producto tiene guardado otro código del proveedor, no se sugiere: así no se confunde cuando el proveedor reutiliza un código para otro producto.
- La primera vez hay que ejecutar otra vez `supabase.sql` (crea la columna `cod_prov`). Hasta entonces no aparece la lista.

## Productos a $ 0
- El presupuesto no se genera si hay un producto a $ 0: dice cuál es, para cargarle el costo o quitarlo.
- En el catálogo sale "Consultar precio" y no se puede agregar al carrito. En Productos, el filtro **Sin precio (a $ 0)** los muestra juntos.
- Al importar el Excel, las filas sin precio se ignoran. Si alguna es un producto tuyo, el aviso lo nombra: sigue con su costo anterior.

## Capital en mercadería
- En Productos, debajo de los botones, se ve la plata invertida en mercadería (stock × costo de lo que no está en la papelera). Se actualiza solo al cargar stock o costos.

## Último código
- Al editar un producto **sin código**, al lado de "Código" aparece el último código cargado y el siguiente (por ejemplo "último código creado: A420 · siguiente: A421"). Tocando el siguiente se completa solo.

## Sectores
- Botón **Sectores** (pestaña Productos): crear, renombrar o borrar sectores. Al borrar uno, sus productos quedan "sin sector".
- Cada producto tiene su sector en la ficha. Para muchos a la vez: márcalos y usa **Mover a sector…** en la barra de abajo.
- En el catálogo, los clientes ven un botón por sector (solo los que tienen productos).
- Si los sectores no aparecen, ejecuta otra vez `supabase.sql` en Supabase.

## Importar cantidades (stock)
- Botón **Importar cantidades**: el Excel necesita una columna **Cantidad** (o Cant. / Unidades / Stock) y otra **Producto** (o Descripción) y/o **Código**.
- La cantidad se **suma** al stock actual (stock 10 + Excel 5 = 15). Antes de sumar muestra cuántos reconoció y cuáles no.
- Cada fila se reconoce por la descripción; si no coincide, por tu código.

## Anular un presupuesto (pestaña Historial)
- Si el cliente no se lleva algunos productos (o nada), pulsa **Anular** en ese presupuesto y marca cuáles (o **Todos**).
- Lo que se había descontado **vuelve al stock** (lo que había, no lo pedido: si pidió 25 y había 20, vuelven 20).
- Los anulados dejan de salir en el PDF, el total se recalcula y no se piden al proveedor. Si se anula todo, el PDF dice "PRESUPUESTO ANULADO".
- El presupuesto queda en el Historial, con la etiqueta "Anulado" o "X anulado(s)". Un producto ya anulado no se puede anular dos veces.
- Si ese presupuesto ya entró en un pedido enviado al proveedor, avisa: el stock se devuelve igual, pero lo ya pedido no cambia.
- **Eliminar** un presupuesto no devuelve stock: si el cliente no compró, usa **Anular**.
- La primera vez hay que ejecutar otra vez `supabase.sql` en Supabase (crea la función `anular_presupuesto`).

## Pedido al proveedor (pestaña Pedido)
- Suma lo vendido en los presupuestos **desde el último pedido enviado**: solo lo que se descontó del stock.
  Lo que faltó (pidieron más de lo que había) se ve en la columna "Faltó" pero **no se pide solo**: si lo quieres, escribe la cantidad a mano.
  Los productos anulados en el Historial no se cuentan.
- Productos por bulto (la descripción del proveedor dice "MINIMO 6", "MIN 10", "MINIMO 12 UNID"…): se piden bultos completos, y solo si el stock quedó por debajo de 5 (o de la mitad del bulto en los de 20 o más).
- Puedes cambiar cualquier cantidad antes de completar la nota.
- **Completar nota de pedido**: usa sola la **última nota que importaste** en "Importar Excel" (la de los precios actuales) y descarga una copia con las cantidades escritas en la columna "Cantidad", con el mismo formato. Al lado del botón dice qué nota se va a usar.
  - El **encabezado** sale completo solo: CLIENTE Silvina Daniela De Cia, DIRECCION, CEL, EXPRESO, la **fecha del día** en que se genera y el **número de nota** (el del nombre del archivo, ej. "NOTA DE PEDIDO 301.xlsx"). Para cambiar algún dato fijo, editar `DATOS_NOTA` en admin.html.
  - Cada vez que importas una nota nueva, reemplaza a la anterior. Así nunca se completa el pedido con una nota vieja.
  - **Usar otro archivo…** permite elegir otra a mano (avisa si no es la última importada).
  - La primera vez hay que ejecutar otra vez `supabase.sql` (crea la carpeta privada `notas`) y volver a importar la nota actual.
- **Marcar pedido como enviado**: después de mandar la nota. El siguiente pedido cuenta desde ahí. Hazlo antes de borrar presupuestos del Historial.
  - Si en el Historial marcas para borrar presupuestos que todavía no se pidieron, el panel no los borra y te dice cuáles son (los anulados por completo sí se pueden borrar).
- Cuando llega la mercadería: sube la misma nota completa en "Importar cantidades" para sumar el stock (corregida con lo que llegó).
- La primera vez hay que ejecutar otra vez `supabase.sql` (crea la tabla de pedidos).

## Compra por cantidad fija y Plata a separar (pestaña Pedido)
- Para productos que se compran de a muchas unidades (bultos de fichas, canillas de a 100): en Productos > editar, activa **🔒 Compra por cantidad fija** y escribe de a cuántas se compra y cuándo avisar. La primera vez hay que ejecutar otra vez `supabase.sql`.
- Esos productos no entran en el pedido común. Cada venta suma a **Plata a separar** (unidades vendidas × costo actual), y la cuenta empieza en cero al activar el candado. Los pedidos web cuentan recién al pasarlos a presupuesto; los productos anulados se descuentan. Borrar el Historial no afecta la cuenta.
- Arriba de Pedido se ve cuánto se paga ahora al proveedor, cuánto se guarda para los bultos y el total a apartar.
- Cuando el stock llega al aviso, sale **Hay que pedir**. Se compra por el Excel aparte y se toca **Ya lo compré**: la cuenta vuelve a cero. El stock se suma con "Importar cantidades".

## Caja (pestaña Caja)
- La primera vez hay que ejecutar otra vez `supabase.sql`. Después se cargan el **saldo inicial** y las **deudas** que ya existen, cliente por cliente.
- **Entró plata**: se divide por 1,3 (se puede cambiar): capital para mercadería y ganancia. Si es pago de una deuda, se marca la tilde. Si el cliente queda debiendo, se escribe cuánto.
- **Compré mercadería**: sale del capital. Si no alcanza, avisa; la ganancia no se toca y, si se guarda igual, el capital queda en negativo. Las compras de bulto llevan su tilde.
- **Gasto** y **Retiro**: salen de la ganancia. Cada gasto lleva su tipo: Gastos fijos, Automotor u Otros.
- En **Movimientos**, el botón **Gastos** muestra cuánto se gastó en cada tipo (🚗 Automotor, Gastos fijos, Otros). Tocando un tipo se ven solo esos gastos. Arriba se elige el período: esta semana, este mes, el mes pasado o todo.
- **Clientes**: cada cliente con cuenta tiene su ficha (botón **Ver**) con el saldo y el historial. Ahí se carga cuánto se le llevó y cuánto pagó; lo que paga entra a la caja. Para agregar uno con lo que ya debe, **+ Cliente con deuda**. Si una deuda quedó mal, se arregla con **Corregir saldo a** en su ficha (no mueve la plata de la caja). **Eliminar cliente** borra la cuenta y su deuda; lo que ya pagó sigue en la Caja, sin el nombre.
- **Capital en caja** muestra debajo el **capital de la semana**, con las mismas fechas que "Plata que entró" (lunes a domingo, o las que elijas): la parte de capital de lo cobrado en esas fechas − las compras de esas fechas (sin el pago del pedido de la semana pasada).
- Y en negrita **Mercadería vendida a costo (a reponer)**: todos los presupuestos de esas fechas (cobrados o fiados) a costo, sin los productos que se compran por bulto. Es más o menos lo que hay que pagarle al proveedor sin lo que agregues a mano al pedido.
- **Ganancia para retirar** muestra debajo de dónde sale el número desde el último retiro: "entró $X − gastos $Y" (los gastos siempre salen de la ganancia, nunca del capital).
- **Qué hacer con el capital**: primero reponer lo vendido, después los bultos; lo demás queda de reserva. El costo de lo vendido se cuenta solo desde los presupuestos nuevos. "Mercadería vendida sin reponer" = costo de lo vendido − compras cargadas: al cargar el pago del pedido baja, y si el pedido trajo mercadería extra (más de lo vendido) queda en 0 y vuelve a contar desde ahí (lo extra es stock nuevo). El 22/11/2026 se corrigió a mano a lo vendido desde el 14/11 (cuando la caja se puso en 0): $2.492.219.
- Si algo se cargó mal, se borra con ✕ y los saldos se recalculan. La división es una estimación: el porcentaje real varía por producto.

## Clientes y cómo pagó
- Hay una sola lista de clientes para Nuevo presupuesto, Pedidos web y Caja (ejecutar otra vez `supabase.sql`; los clientes de la Caja se pasan solos).
- En el campo Cliente se busca en la lista. Si el nombre es nuevo, se agrega al cargar el pago.
- En un pedido web, si el teléfono coincide con un cliente (por los últimos 7 números), ya queda elegido; se ve el nombre que escribió la persona y se puede cambiar.
- Al generar el presupuesto, **¿Cómo pagó?** lo pasa a la Caja: pagó todo, pagó una parte o queda a deber todo. Con **No cargar en Caja** no se anota nada. Esa venta no se carga otra vez en "Entró plata".
- Si después se anula un presupuesto, el movimiento de la Caja no se borra solo: hay que borrarlo con ✕.

## Descuentos al cobrar (26/11/2026)
- Al cargar un pago (en **¿Cómo pagó?**, en **Entró plata** o en la ficha del cliente) se marca **Se le hizo descuento**.
- **Sobre (lo que debía)**: lo que debía pagar (ya viene puesto; se puede cambiar si el descuento es solo sobre un presupuesto). Se escribe el **%** y se calcula solo lo que pagó, o se escribe lo que pagó y se calcula el %.
- A la caja entra solo lo que pagó, pero al cliente se le baja la deuda completa (lo que pagó + el descuento). Así la cuenta queda al día y no figura que falta plata.
- En Movimientos cada pago muestra "Descuento 4 % − $ …" y arriba sale el total de **Descuentos** del período. En la ficha del cliente aparece al lado del pago.

## Recepción (comparar lo pedido con lo que llegó)
- Se eligen dos Excel: **1** la nota de pedido que se le mandó al proveedor y **2** la misma nota corregida con lo que llegó (la que después se sube en "Importar cantidades").
- Muestra al momento qué llegó completo, qué llegó incompleto y qué no llegó. Los productos se reconocen por la descripción.
- **Plata a separar**: lo que falta multiplicado por el precio unitario de la nota (si la nota no trae precio, usa el costo del panel). Sirve para apartar esa plata y volver a pedirlo.
- Botones para copiar la lista de faltantes o mandarla por WhatsApp. También avisa si llegó algo que no estaba en el pedido.
- **Sumar faltantes al pedido**: pasa todo lo que no llegó al pedido de esta semana (pestaña Pedido), con la cantidad que faltó. Antes muestra la lista y pide confirmar. Si el producto ya estaba en el pedido, se le suma lo que faltó ("Editado por vos"); si no, entra como "Agregado a mano". Se puede cambiar o quitar en Pedido como cualquier otro. Los faltantes que no se encuentran entre tus productos (por la descripción o el código del proveedor) se avisan y no se suman. El botón queda en "Ya se sumaron" para no sumarlos dos veces.
- No guarda nada ni toca el stock: el stock se sigue sumando con "Importar cantidades".

## Carrito del catálogo (pedidos web)
- La primera vez hay que ejecutar otra vez `supabase.sql` en Supabase (SQL Editor > Run). Crea la tabla `solicitudes` y la función `enviar_solicitud`.
- En el catálogo, cada producto con stock tiene **+ Agregar**. El botón **🛒 Carrito** (al lado del tema) muestra el pedido, el total estimado y pide nombre, teléfono y un comentario.
- Al enviarlo, el pedido queda guardado en Supabase y el stock queda **reservado**: se descuenta en ese momento y el catálogo lo muestra. El cliente puede además avisarte por WhatsApp con el detalle (número en `config.js` > `WHATSAPP`).
- En el panel, pestaña **Pedidos web**: el número rojo indica los pedidos nuevos (se revisa cada 30 s y avisa cuando llega uno).
  - **Pasar a presupuesto**: carga los productos en "Nuevo presupuesto" con el precio actual. Genera el PDF como siempre: se confirma la venta sin descontar dos veces (si cambias cantidades, se ajusta solo) y el pedido queda "Presupuestado".
  - **Editar cantidades**: en los pedidos nuevos, cada producto tiene − cantidad + y ✕ para quitarlo. Se guarda al instante y ajusta el stock reservado (si bajas, vuelve al stock; si subes, reserva lo que haya).
  - **Descartar**: devuelve al stock lo reservado y lo saca de la lista. Si lo recuperas desde "Descartados", vuelve a reservar lo que haya en stock.
  - El teléfono del cliente abre su WhatsApp para mandarle el presupuesto.

## Aviso por Telegram (pedidos web)
Cada pedido nuevo del carrito te llega como mensaje de Telegram, aunque tengas el panel cerrado: cliente, teléfono, productos (avisa los que no tenían stock), total y nota.
Una sola vez:
1. **Crear el bot**: en Telegram busca **@BotFather**, escríbele `/newbot`, elige un nombre (por ejemplo "Pedidos DEC") y un usuario que termine en `bot`. Te da una **clave** larga, del estilo `123456789:AAH...`. No se la pases a nadie.
2. **Háblale a tu bot**: ábrelo (el link que te da BotFather) y mándale cualquier mensaje, por ejemplo "hola".
3. **Tu número de chat**: abre en el navegador `https://api.telegram.org/botTU_CLAVE/getUpdates` (cambia `TU_CLAVE` por la clave, sin espacios). Busca `"chat":{"id":` y copia el número que sigue (por ejemplo `123456789`).
   - Si sale `"result":[]`, mándale otro mensaje al bot y recarga la página.
4. Ejecuta otra vez `supabase.sql` en Supabase (SQL Editor > Run).
5. En el SQL Editor, pega esto con tus datos y pulsa Run:
   ```sql
   insert into telegram(token, chat_id) values ('TU_CLAVE', 'TU_NUMERO_DE_CHAT')
   on conflict (id) do update set token = excluded.token, chat_id = excluded.chat_id;
   select probar_telegram();
   ```
   Te tiene que llegar "✅ Aviso de pedidos web activado". Si no llega, revisa la clave y el número y vuelve a ejecutarlo.

- La clave queda guardada solo en Supabase: **no la pongas en `config.js` ni en ningún archivo de GitHub**.
- Si Telegram falla, el pedido se guarda igual (solo se pierde ese aviso) y lo ves en Pedidos web como siempre.
- **Para que le llegue a varias personas**: crea un grupo de Telegram, agrega el bot, escribe algo en el grupo y repite el paso 3: el número del grupo empieza con `-`. Úsalo en el paso 5.
- **Para apagar los avisos**: `delete from telegram;` en el SQL Editor.

## Mosquiteros (pestaña Mosquiteros)
Cotizador de mosquiteros corredizos de una hoja (Módena, A30, A40, Rotonda, Herrero), con PDF para el cliente y su propio historial. No toca el stock, el Historial ni el Pedido de la ferretería.
- La primera vez: ejecuta otra vez `supabase.sql` (crea las tablas `mosq_config` y `mosq_presupuestos`) y pulsa **Precios de mosquiteros** para cargar los costos:
  barras de 6 m de perfil marco, travesaño y tope, cada una con su precio en blanco brillante, negro y bronce colonial; rollo de tejido (1,20 × 30 m); rollo de burlete (100 m); escuadra; tornillo del marco;
  tornillo del travesaño; patín superior e inferior; % de ganancia; corte de sierra y despunte (en mm).
- Arriba: **cliente, teléfono y dirección** (salen en el PDF).
- **Las medidas se cargan en milímetros** (1500 × 2000). Si escribes en metros (1,50) también lo entiende. En la lista y el PDF salen en metros.
- Cada mosquitero: ubicación, línea, **color** (el dibujo se pinta de ese color y sale en el PDF), **ancho de la ventana entera** y alto, **hojas de la ventana** (2, 3 o 4: el mosquitero cubre una hoja, o sea el ancho dividido por las hojas; los presupuestos guardados antes quedan como de 2 hojas), cantidad,
  travesaño (al marcar "Lleva travesaño" aparece debajo la cantidad de travesaños, hasta 6, y sus alturas en mm separadas por espacio; vacío = repartidos parejo) y tope (se marca solo, salvo en Herrero; debajo se elige cuántos topes, por ejemplo 2). Al costado se ve el dibujo y los materiales.
- **Suplemento de alto**: al corredizo se le suman automáticamente unos mm al alto (6 mm de fábrica; se cambia en "Precios de mosquiteros") para que entre en las guías. Se usa para cortar y cobrar el perfil, el tejido y el burlete, pero en el PDF sale el alto medido (por ejemplo 2000 mm). El fijo y el tope de repuesto no lo llevan.
- **Puerta-ventana rebatible (PVR)**: se cotiza con la medida tal cual (sin dividir, sin suplemento de alto y sin patines). Dos modelos:
  **Lateral + bisagras** (suma un lateral del alto) y **Marco en C + bisagras** (suma lateral izquierdo, parte superior y lateral derecho; abajo no lleva). Se elige la cantidad de bisagras tipo libro (4 de fábrica). Siempre lleva al menos un travesaño, al medio salvo que se escriba otra altura. No lleva tope. El **marco en C** suma 2 escuadras y 4 tornillos de marco (las dos esquinas de arriba). **Pasador** opcional (tilde "Lleva pasador"), con su precio en "Precios de mosquiteros".
  El contramarco es el mismo perfil del marco: se cobra con el precio del marco del color y se corta de las mismas barras. En "Precios de mosquiteros" se carga la **bisagra tipo libro** (c/u).
- **Fijo**: con la tilde marcada, la medida que escribes es la del mosquitero y se cotiza tal cual (no se divide) y no lleva patines. En el PDF sale "Mosquitero fijo … medida A × B".
- Lleva: perfil de marco (contorno), 4 escuadras, 8 tornillos, burlete en todo el contorno, 2 patines arriba y 2 abajo y el tejido (media hoja × alto).
  Cada travesaño suma su perfil (va entre los dos laterales), 2 tornillos; y burlete arriba y abajo (2 × su largo por cada travesaño); cada tope, un perfil del alto (el tope no lleva burlete).
- **Solo tope (repuesto)**: en "Qué se cotiza" se elige "Solo tope" para cotizar únicamente el perfil del tope (por ejemplo, para una ventana que se le rompió): línea, color, alto en mm y cantidad. En el PDF sale "Tope de mosquitero línea … — alto 2 m". Si el tejido no entra en el rollo de 1,20 m, avisa.
- **Reposición de tejido**: en "Qué se cotiza" se elige "Reposición de tejido" para cobrar solo el **tejido y el burlete** (sin perfil ni accesorios). Se escribe el ancho × alto del mosquitero tal cual (no se divide). El tejido se cobra por **todo el ancho del rollo (1,20 m) × el alto**, así se cobra también el desperdicio; si el ancho pasa 1,20 m, se gira y se corta el ancho. El burlete va por el contorno (y los dos lados de cada travesaño). Tiene su propia **Ganancia de la reposición de tejido** (120 % de fábrica) en "Precios de mosquiteros". En el PDF sale "Reposición de tejido mosquitero" con la medida, con código R1, R2…
- **Tejido de cada mosquitero**: se cobra todo el ancho del rollo (1,20 m) × el alto del mosquitero, aunque en el taller se aprovechen los recortes (por ejemplo, dos de 0,50 × 1,00 se cobran 1 m de rollo cada uno). Si el ancho pasa 1,20 m, se gira y se cobra el ancho.
- **Tejido con travesaño**: cuando el mosquitero (o la reposición) lleva travesaño, el tejido va dividido en paños. Si el paño entero no entra en el rollo de 1,20 m, se cotiza paño por paño, así se pueden cotizar mosquiteros grandes (por ejemplo 1,50 × 2,00 con travesaño al medio: dos paños de 1,50 × 1,00).
- **Si el tejido no entra en el rollo** (las dos medidas pasan 1,20 m, o algún paño aun con travesaño): **se cobra igual** y sale un aviso en rojo ⚠ (en el formulario, al agregarlo y en la lista). Se cobra como paños de 1,20 empalmados: 1,20 × el largo de cada tira (lo que gaste menos rollo). Ya no frena el presupuesto, así ningún mosquitero queda sin cobrar el tejido.
- **El perfil se cobra por metro usado**: precio de la barra ÷ 6 m × los metros que lleva cada mosquitero (no se cobra la barra entera).
  Debajo de la lista está la tabla **Perfilería del presupuesto** (solo en pantalla): por cada perfil (marco, travesaño, tope) y color, los mm que se usan en todo el presupuesto, cuántas barras de 6 m comprar (con sierra y despunte) y cuánto sobra. El contramarco del rebatible cuenta dentro del marco.
- **Abertura**: ventana, puerta-ventana o puerta-ventana rebatible. Cada renglón lleva un código: **V1, V2…** (ventanas), **PV1, PV2…** (puerta-ventanas), **PVR1…** (rebatibles) y **T1…** (topes de repuesto); se ve en la lista y en el PDF.
- **PDF**: después del cliente va un saludo y un recuadro por renglón: arriba el código y la ubicación (por ejemplo "V1 — COCINA"); a la izquierda el dibujo con su color y las medidas en mm; a la derecha línea, color, medida de la ventana y de la hoja, travesaños y topes; abajo UDS, precio unitario y total. Al pie, "Página X de Y".
- **Vista previa**: abre el PDF en otra pestaña sin guardar el presupuesto (arriba dice "Vista previa (sin guardar)"). Si algo no está bien, se corrige en el formulario y se vuelve a ver.
- **Guardar y generar PDF**: primero lo guarda (con número) y después saca el PDF. Cada mosquitero sale con la medida de la ventana (ancho total × alto), cantidad, precio y subtotal, el total y, si cargas **Colocación**, el total con colocación. Si no hay colocación, dice "Colocación: No incluida". Junto al total va el recuadro "Toma de medidas y envío incluidos", que se saca desmarcando esa tilde antes de generar el PDF. Si la toma de medidas se cobra, escribe el valor en **Toma de medidas $** (al lado de la tilde): se suma al total y en el PDF sale el renglón "Toma de medidas" con su valor (en vez del recuadro de "incluidos"). Vacío o 0 = incluida sin cargo. En "Costo total" ese valor se cuenta como ganancia, igual que la colocación. Al final van los **Términos y condiciones** (plazo de entrega y formas de pago). Tus costos y la ganancia no aparecen.
- **Ver materiales**: en la lista, la flecha ▾ de cada renglón despliega sus materiales (medida y costo por unidad y por la cantidad) sin tener que pulsar Editar. **Ver materiales de todos** los abre todos juntos.
- **Costo total**: botón arriba de la lista (presupuesto abierto) y en cada presupuesto guardado. Muestra todo lo que se gasta en materiales: tejido (mm y rollos), burlete, perfil por los metros que se usan (por ejemplo 1,5 barras; lo que sobra queda en el taller) con las barras enteras a comprar como dato, escuadras, tornillos, patines, bisagras, pasadores, el total de materiales, la venta y la ganancia. Se calcula con los precios de hoy.
- **Presupuestos de mosquiteros guardados** (abajo): lista con número, fecha, cliente, teléfono, dirección y total, con buscador. **Abrir** lo carga para verlo, cambiarlo o volver a sacar el PDF (al guardarlo otra vez se actualiza el mismo número). Si los precios cambiaron desde que se guardó, avisa cuánto daba antes y cuánto da ahora. ✕ lo borra.
- **Nuevo presupuesto** empieza uno en blanco (si el actual tiene cambios sin guardar, pregunta antes). Arriba se ve si el presupuesto está guardado o tiene cambios sin guardar.

## Copia de seguridad
- Botón **Copia de seguridad** (pestaña Productos): descarga un Excel `copia-Distribuidor-DEC-AAAA-MM-DD.xlsx` con una hoja por tema:
  **Productos** (código, descripción, costo, ganancia, precio, stock, sector, compra mínima, si está oculto o en la papelera),
  **Historial** (cada presupuesto con sus productos, lo que faltó y lo anulado), **Pedidos web**, **Pedidos al proveedor** y **Sectores**.
- Supabase gratis no deja descargar copias de la base: este archivo es tu respaldo. Hazla una vez por semana (por ejemplo el lunes, antes de limpiar el Historial) y guárdala también fuera de la computadora (Google Drive, pendrive).
- La copia guarda los datos, pero no los restaura con un clic. Si hiciera falta recuperar algo: los productos, costos y stock se pueden volver a cargar con "Importar Excel" e "Importar cantidades"; el resto se recupera desde el archivo.

## Recuperar la contraseña del panel
- Configuración (una sola vez): en Supabase > Authentication > URL Configuration
  - **Site URL**: la dirección de tu panel, por ejemplo `https://hector-ariel.github.io/TU-REPO/admin.html`
  - **Redirect URLs** > Add URL: `https://hector-ariel.github.io/**`
- Si te olvidas la contraseña: en el inicio de sesión escribe tu email y toca **¿Olvidaste tu contraseña?**. Te llega un link por email (revisa Spam); al tocarlo, el panel te pide la contraseña nueva.
- El link vence en 1 hora y sirve una sola vez. Supabase gratis permite pocos emails por hora: si dice "espera unos minutos", espera.
- Plan B: en supabase.com > Authentication > Users, en tu usuario puedes enviarte el link ("Send password recovery") o cambiar la contraseña.

## Enviar presupuesto por WhatsApp
- Al generar un presupuesto y en **Historial** (al abrir uno) está el botón **Enviar por WhatsApp**: en el teléfono abre el menú de compartir con **el PDF adjunto** y el mensaje escrito ("Hola X, te paso el presupuesto Nº … por $…"); se elige WhatsApp Business y el cliente. WhatsApp no permite adjuntar un archivo abriendo el chat directo (solo con su API paga), por eso el contacto se elige en el menú.
- En la computadora descarga el PDF y abre el chat del cliente (teléfono de **Clientes** o del pedido web) para adjuntarlo a mano.
- **Compartir…** sigue abriendo el menú del teléfono con el PDF adjunto.
- **Mosquiteros:** en la lista de presupuestos guardados, cada uno tiene el botón **WhatsApp** (entre "Costo total" y ✕): manda el PDF de ese presupuesto adjunto, con el mensaje escrito, sin abrirlo. Si los precios cambiaron desde que se guardó, avisa que hay que abrirlo y generar el PDF de nuevo.

## Compra mínima (catálogo)
- En el catálogo ya no se ve la leyenda del proveedor "(MINIMO 12 UNIDADES)", "MIN 10", "(CAJA CERRADA 50 UNID)"…: el cliente ve el nombre limpio. En el panel y en el pedido al proveedor la descripción sigue completa.
- Cada producto tiene **Compra mínima** en su ficha: vacío = se vende por unidad; con número, el catálogo muestra "Compra mínima: X" y el carrito no deja pedir menos (al tocar "Agregar" pone directamente ese mínimo). Además se vende **de a esa cantidad**: "+" y "−" suman o restan de a 10, de a 6…, y si el cliente escribe un número que no es múltiplo (por ejemplo 15 con mínimo 10) se sube al siguiente (20). La base de datos hace lo mismo al recibir el pedido.
  - El botón **Usar el de la descripción (X)** copia el número que dice "MINIMO" o "CAJA CERRADA" en la descripción.
- Para muchos a la vez: marca los productos y en la barra de abajo elige **Compra mínima… > Según la descripción** o **Por unidad**.
- Filtro (junto a sectores): **Con compra mínima**, **Por unidad** o **Dicen MINIMO pero van por unidad** (para revisarlos).
- La primera vez hay que ejecutar otra vez `supabase.sql` en Supabase (crea la columna `minimo`). Hasta entonces, todos se venden por unidad.

## Colores del catálogo
- **Rojo:** el precio subió respecto al Excel anterior. **Verde:** bajó. Duran hasta que importás el próximo Excel (cambios de menos del 0,5 % no cuentan).
- **Amarillo:** producto nuevo en el catálogo. Los 7 días empiezan cuando el producto tiene código **y** está visible en el catálogo (si le ponés el código y lo dejás oculto, todavía no cuenta). Cuenta una sola vez: si después lo ocultás y lo volvés a mostrar, no vuelve a ser nuevo. Si después le cambia el precio, pasa a rojo o verde.
- **✨ NUEVOS PRODUCTOS:** cuando hay productos nuevos (de los últimos 7 días), el catálogo muestra al lado de OFERTAS un botón negro con amarillo, y cada producto nuevo tiene el neón amarillo y el cartel "NUEVO" sobre la foto. Si no hay productos nuevos, no aparece.
- **Orden al entrar** (sin buscar ni elegir sector): Ofertas → Nuevos productos → Volvió a entrar → Todos los productos → Sin stock, cada grupo con su título. Ya no hay franjas de texto arriba. Colores: naranja (ofertas), neón amarillo con botón negro y amarillo (nuevos), blanco con rojo (volvió a entrar). Los neones rojo/verde de precio subido/bajado siguen igual.
- **🚚 VOLVIÓ A ENTRAR:** cuando entra mercadería de un producto (le sube el stock al cargar la recepción o el stock a mano, tuviera o no stock antes), durante 7 días aparece con borde rojo punteado y el cartel blanco y rojo "Volvió a entrar" sobre la foto, más un botón blanco y rojo para verlos. No cuenta el stock que vuelve al anular un presupuesto o rechazar un pedido web. Si el producto es nuevo, se muestra como nuevo.
- **Ofertas:** cartel rojo con el % de descuento sobre la foto y "Ahorrás $X" debajo del precio.
- **Stock a la vista:** cada producto con stock muestra "✔ X disponibles" en verde. Con 1 a 3 unidades (y si alcanza para la compra mínima) muestra el cartel naranja "¡Quedan N!" y "Últimas unidades".
- **Cambiar el precio a mano** (en Productos > editar) también pinta: rojo si el precio de venta subió, verde si bajó (cambios de menos del 0,5 % no cuentan). Vale cambiando el costo, la ganancia o escribiendo directamente el precio de venta (el porcentaje se recalcula solo y el costo no se toca). Dura hasta el próximo Excel.

## Caja: "Plata que entró esta semana"
- "Después de compras y gastos" **no resta el pago del pedido de la semana pasada**, porque es por lo vendido la semana anterior; se muestra aparte como "Pedido pagado (de lo vendido antes) · no se resta". Al cargar **Compré mercadería** con **Proveedor del Excel** aparece la tilde **"Es el pago del pedido de la semana pasada"** (viene marcada; se desmarca si es otra compra a ese proveedor). Sí resta las compras a Exult, Mi madre u Otro y los gastos. En Movimientos esa compra dice "· pedido de la semana pasada".
- Suma toda la plata que entró de lunes a domingo (antes era de sábado a viernes; desde el 26/11/2026 la semana arranca el lunes, también en Movimientos "Esta semana") (los "Entró plata", también cuando un cliente paga una deuda). Lo fiado no suma hasta que lo pagan.
- Tocando la casilla podés elegir las fechas a mano (desde / hasta). Se guarda y se ve igual en la PC y en el teléfono. Con "Volver a la semana normal" vuelve a contar sola cada sábado.

## Ofertas
- En **Productos**, abrí el producto y poné la tilde **🔥 En oferta**. Escribí la **ganancia en oferta** (por ejemplo 25 si normalmente le ganás 30). El panel te muestra el precio nuevo y cuánto te queda de ganancia, y te avisa si lo vendés al costo o a pérdida.
- La oferta queda hasta que le saques la tilde. Si importás un Excel nuevo, la oferta sigue y se calcula con el costo nuevo.
- En el **catálogo** aparece el botón **🔥 OFERTAS**, siempre primero, y una franja que invita a entrar. **Solo se muestran si hay algún producto en oferta.** El producto en oferta también sigue en su sector, con la cinta OFERTA y el precio de antes tachado (la oferta gana sobre los colores rojo/verde/amarillo).
- En el **carrito**, los **pedidos web** y el **presupuesto** se cobra el precio de oferta. El presupuesto y su PDF muestran "PRECIO DE OFERTA" con el precio de antes tachado, y cuánto ahorra el cliente.
- En la **Caja** entra lo que cobraste (el precio de oferta). La Caja separa capital y ganancia con el divisor, así que en las ofertas la ganancia se ve un poco más alta de lo real; se compensa con los productos a los que les marcás más del 30 %.
- En Productos, el filtro **🔥 En oferta** muestra todos los que tienen la tilde.

## Datos del negocio en el catálogo
- Al final del catálogo hay una franja negra con el horario, la dirección (con "Ver en el mapa"), las formas de pago, los días de entrega y el botón de WhatsApp.
- El botón **Info** de arriba muestra lo mismo sin tener que bajar todo el catálogo.
- Para cambiar esos datos, se editan en `index.html`, en la parte `<footer class="pie" id="info">`.

## Cambios del 18/11/2026
- **Productos siempre al día en la PC y en el teléfono:** el panel mira cada 30 segundos (y cada vez que volvés a la app) si cambió algo en la base: un Excel importado, precios, stock o productos borrados. Si cambió, vuelve a leer los productos solo, sin recargar la página. Al entrar a Pedido siempre se leen todos los productos de nuevo antes de calcular, y abajo dice qué nota se usa (con fecha y hora) y a qué hora se leyeron los precios.
- **Renombrados por el proveedor:** al importar el Excel, si el nombre nuevo contiene entero al viejo (ej. "ACOPLE RAPIDO 1/2 HEMBRA" → "ACOPLE RAPIDO 1/2 HEMBRA PARA MANGUERA RIEGO"), se muestra en la lista de renombrados con la etiqueta "contiene el nombre anterior", ya marcado si los números coinciden. Así se reemplaza la descripción del mismo producto (conserva stock, ventas y pedido) en vez de crear uno nuevo.
- **Mosquiteros (PDF):** el recuadro gris con el tilde "TOMA DE MEDIDAS Y ENVÍO INCLUIDOS" vuelve a salir también cuando la toma de medidas se cobra; el precio sigue apareciendo en los totales de al lado.

## Mi pedido (control del cliente) — 02/12/2026
- En el catálogo, botón **📋 Mi pedido** (`control.html`): el cliente pone su teléfono y ve **solo los pedidos de la semana** (hechos o entregados en los últimos 7 días, y los que todavía no se entregaron, hasta 30 días). Hasta que el pedido no se marca como entregado, solo puede mirarlo.
- Entregado: tilda lo que llegó o toca "No llegó todo" y pone cuántos llegaron. Si algo falta, aparece el botón verde **Avisar por WhatsApp lo que no llegó**, que manda a Héctor: "ya controlé mi pedido Nº …, no me llegó: • producto: pedí X, llegaron Y (faltan Z)".
- En el panel, **Historial > Controlados**: cada pedido que un cliente controló, con lo que llegó, lo que no y lo que llegó de menos (primero los que tienen faltantes). Se busca con el mismo buscador por cliente o Nº.

## Día de entrega de cada cliente — 10/12/2026
- Cada cliente tiene un **día de entrega** (martes Villa Carlos Paz, miércoles Tanti, jueves Córdoba, viernes Cosquín y alrededores; también lunes y sábado por si hace falta).
- **Nuevo presupuesto**: al lado del teléfono está "Día de entrega". Se completa solo con el día del cliente; si lo cambias (también al pasar un pedido web a presupuesto), queda guardado en el cliente cuando generas el presupuesto.
- **Historial**: debajo de Todos / Sin entregar / Entregados hay otra barra: **Todos los días · Mar · Mié · Jue · Vie · Sin día**. Se combina con las otras (ej. "Sin entregar" + "Jue" = lo que falta entregar el jueves). Cada presupuesto muestra 🚚 y el día del cliente; tocándolo se cambia. Los que no tienen día muestran "+ día".
- **Caja > Ver cliente**: también se puede cambiar el día ahí.
- En la base: columna `dia_entrega` en la tabla `clientes` (ya cargada en Supabase).

## Buscar por código de barras y por foto — 15/12/2026
En el buscador del catálogo hay dos botones nuevos. Los dos son gratis y funcionan en el mismo teléfono o computadora.
- **Código de barras** (botón con rayitas): abre la cámara y lee el código. Si la cámara no se puede usar, se puede escribir el número. También encuentra tu código propio (A147).
  - El código de barras de cada producto se carga en **Administración > ficha del producto > Código de barras**, escribiéndolo o con **📷 Escanear**. Si tiene más de uno (por ejemplo, de dos proveedores), van separados por un espacio.
- **Foto** (📷): el cliente saca una foto o elige una de la galería, y el catálogo muestra los 12 productos más parecidos según las fotos del catálogo. **Ver todo** vuelve a la lista normal.
  - Usa una inteligencia artificial gratuita (CLIP) que corre en el navegador. La primera vez se descarga (unos 55 MB) y queda guardada.
  - Antes hay que tocar **Productos > 📷 Preparar búsqueda por foto**, que prepara cada foto. Hay que tocarlo de nuevo cuando agregues o cambies fotos (solo prepara las nuevas).
  - Archivos: `escaner.js` (lector de códigos) y `buscar-foto.js` (búsqueda por foto). En la base: columna `barras` en `productos` y tabla `img_vec` (ejecutar otra vez `supabase.sql`).

## Nombre del bot de ayuda — 15/12/2026
- El botón del catálogo ahora dice **💬 ¿Cómo puedo ayudarte?**.
- Cada cliente le puede cambiar el nombre al bot con el lápiz ✏️ que está al lado del nombre; queda guardado en su teléfono. El círculo violeta muestra las letras del nombre (DEC, TFFY, PEPE, "Don Pepe" → DP). Si lo deja vacío, vuelve al nombre de siempre.
- Nombre de siempre: **DEC** para los clientes y **TFFY** en el teléfono o la computadora donde está abierta la sesión de Administración (vos también lo podés cambiar con el lápiz). Los dos se cambian en `bot-nombre.js`.

## Pestaña "Bot" en Administración — 15/12/2026
Arriba se elige qué bot editar:
- **🔒 Bot administrativo** (solo para vos): nombre, imagen del globo, color, **fondos** (varios; cada vez que abrís el bot sale uno al azar) y **tus frases** (el bot te las muestra todas al abrirlo, cada una con la fecha y la hora en que la cargaste; las cargadas antes del 16/12/2026 dicen "Sin fecha"). Se guardan en Supabase (tablas `bot_admin` y `bot_admin_fondos`, que solo se leen con la sesión abierta), así se ven igual en la compu y en el teléfono. Los clientes no los ven nunca.
- **👥 Bot de los clientes**: nombre, imagen y color que ven todos (cada cliente igual puede cambiarle el nombre con el lápiz ✏️ en su teléfono), las **preguntas** de los clientes, las que el bot no supo contestar y la **frase del día**.
- **Frase del día**: se muestra arriba en el catálogo (debajo de "Catálogo") y también arriba en Administración, grande, con colores que cambian, brillo y movimiento (estilo en `estilos.css`). En Administración, tocándola te lleva a editarla. Debajo del cuadro de la frase hay iconos (🔥 🔑 🔧 🚚 …) para agregar con un toque, y una vista previa de cómo la ven los clientes. Los iconos saltan; si la frase no tiene ninguno, se le pone 🔥 adelante. Los colores del fondo se eligen ahí mismo (combinaciones listas o 3 colores a mano; "Arcoíris" es el de siempre) y se guardan con "Guardar frase" (columna `frase_colores`). Si la dejás vacía no aparece nada.
- "Ver cómo queda" abre el bot; para ver el de los clientes desde tu teléfono se abre `tffy.html?cliente`.
- En Administración, el botón de arriba **💬 ¿Cómo puedo ayudarte?** lleva directo a Bot > Bot administrativo.
- En tu bot: todas tus fotos aparecen en un collage (**🖼️ Mis fotos**); tocando una se ve grande y se pasa a la siguiente deslizando o con las flechas. Arriba, **← Administración** vuelve a la pestaña Bot.


### Temporizador (solo Administración)
En Administración > Bot > 🔒 Bot administrativo, al lado de "Ver cómo queda", el botón **⏱️ Temporizador**: qué es (opcional), día y hora en que termina (o los botones +5 min … +1 semana) y color. Se ve arriba en Administración como un reloj digital (días, horas, min, seg; fuente DSEG7 en `fuentes/`, licencia OFL) contando hacia atrás; al llegar a cero titila, vibra y suena (si la página está abierta). Tocarlo lleva a editarlo. Se guarda en `bot_admin.timer` (solo con la sesión abierta; los clientes no lo ven).

## Tilde verde de pedido listo — 29/12/2026

- En el **Historial** (ferretería), cuando en **Ver** tildás toda la mercadería de un presupuesto, aparece una tilde verde debajo de su casilla. Los productos sin stock o anulados no cuentan.
- Las tildes se guardan en el aparato donde preparás el pedido: en otro celular o en la compu no se ven.
