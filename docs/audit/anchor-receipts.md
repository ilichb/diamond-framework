# Recibos de anclaje — sellado externo de `anchor_root.sha256`

Fecha: 2026-10-08. Sello en `2026-10-08T21:34:05Z` → `21:34:07Z` (UTC).
Promoción del recibo completado al repo (`ots upgrade`, la prueba de Bitcoin
dentro del `.ots`): `2026-10-09T16:07Z` (local `12:07 -04`) — §R-1.6.
HEAD cuyo árbol se selló: `ae94232` (root de D1, digest `83001ca2…`); el árbol
en el momento del sello es `3f8718a`, hijo suyo, donde D14 sólo tocó documentos,
así que el root es idéntico en ambos. HEAD anclado *dentro* del root:
`d4336ca` (el `audit_manifest.sha256` que sella G10).

Alcance: testigos **externos** del root de anclaje. Este fichero vive a
propósito **fuera** del root: incluirlo sería circular (el root no puede
comprometerse a su propio recibo). Consecuencia directa: **todo cambio en
cualquiera de los diez ficheros que el root compromete invalida este sello** y
exige re-anclar y, si se quiere testigo del estado nuevo, un sello nuevo.

Método: cada valor de aquí sale de un comando y el comando va al lado. Donde el
texto y la derivación en vivo difieren, gana la derivación.

## R-1 — Recibo OpenTimestamps del root de D1

| campo | valor |
|---|---|
| Artefacto sellado | `verification/anchor_root.sha256` (10 pares) |
| SHA-256 del artefacto | `83001ca2e047ff17cb02d14dcf6777d51af008b516ae816e5a463fb409d69092` |
| Recibo | `verification/anchor_root.sha256.ots` (**2949 bytes**; el pendiente eran 945) |
| SHA-256 del recibo | `6b28be97603ce2b2a2f1879ef5393aaf26c1bf3a0d3338222e9c9551b903141c` (promovido, §R-1.6). El **pendiente**, el que viajó por correo, era `e78cab51c6075e03b8c8ac69ddc442005d71b57d79d13d357e8a4814f05998b9` |
| Cliente | `ots` v0.7.2 (`opentimestamps-client` 0.7.2, `opentimestamps` 0.4.5, Python 3.10.12) |
| Envío a calendarios | 4 *(4 líneas `Submitting to remote calendar` en la salida del cliente)* |
| Atestaciones | **6 dentro del `.ots`**: 4 `PendingAttestation` (los cuatro calendarios) + **2 `BitcoinBlockHeaderAttestation`** (`970536`, `970537`); derivado de `ots info`, no de la salida del cliente |
| Verificación | `ots verify verification/anchor_root.sha256.ots` → `exit 1`: resuelve el objetivo (`Assuming target filename…`) y **no** dice `File does not match`; falla sólo porque **no hay nodo Bitcoin local** (`Could not connect to Bitcoin node: Cookie file unusable … /home/ilich/.bitcoin/.cookie`). El recibo ya trae la prueba; cerrarla exige el nodo o un explorador |
| Agregación en Bitcoin | **dentro del recibo** desde 2026-10-09: bloques `970536` y `970537` — ver §R-1.5 y §R-1.6 |
| Copia out-of-band | **enviada** el `2026-10-08T22:50:12Z`, `Message-ID <3e1b76af-7944-45a0-8688-290e7eb41a29@gmail.com>` — ver §R-1.3 |

### R-1.1 Los cuatro calendarios

Los pools que se sondean y los calendarios que finalmente responden no son los
mismos nombres, y el recibo debe citar los que quedan **dentro** del `.ots`
(`strings verification/anchor_root.sha256.ots | grep -oE 'https://[a-z0-9._/-]+' | sort -u`):

- `https://alice.btc.calendar.opentimestamps.org`
- `https://bob.btc.calendar.opentimestamps.org`
- `https://btc.calendar.catallaxy.com`
- `https://finney.calendar.eternitywall.com`

El conteo se obtuvo por dos vías independientes y coinciden: la salida del
cliente (4 líneas de envío) y el propio binario del recibo
(`strings … | grep -c 'https://'` = 4). Un recibo que citara el número sin la
segunda vía sería una afirmación, no una medición.

### R-1.2 Qué prueba este recibo y qué no

- Promovido (§R-1.6), el `.ots` **ya no es sólo un recibo de envío**: contiene
  dos `BitcoinBlockHeaderAttestation`, es decir el compromiso está agregado a un
  bloque y dos calendarios lo firmaron. Lo que prueba es que `83001ca2…` existía
  **antes** de `2026-10-08T21:48:49Z` (altura `970536`), con la salvedad de la
  regla de *median-time-past*: la hora la declara el minero.
- Lo que sigue sin ser verificación criptográfica **completa** es local: cerrar
  la prueba exige el encabezado del bloque `970536`/`970537` —un nodo Bitcoin
  Core (podado basta) o un explorador—. `ots verify` sin nodo sale `1` con
  `Could not connect to Bitcoin node`: el recibo pasa su parte (resuelve el
  objetivo y **no** dice `File does not match`) y el cliente se detiene al no
  tener de dónde leer la cadena de encabezados.
- En el estado **pendiente** —el que viajó por correo, §R-1.3— `ots verify`
  también salía `1`, pero por otra razón: los calendarios aún no habían
  agregado. Las dos formas del recibo están en el historial (§R-1.6).
- El compromiso dentro del `.ots` es el sha256 del fichero, que es exactamente
  el valor que este recibo cita. Lo comprueba el propio `ots verify`: resuelve
  el objetivo (`Assuming target filename is 'verification/anchor_root.sha256'`) y
  pasa a leer los calendarios. Si el compromiso no fuera el de este fichero,
  habría dicho `File does not match`.
- El root compromete **diez ficheros** (el ancla, el verificador y tres entradas
  estables de auditoría). Lo que el sello atestigua es **qué guarda corre y
  sobre qué ancla e insumos**, no **el resultado** de esas guardas. El límite está
  declarado en `bloque-b-report.md` §6.2, entradas **D13** (los insumos crudos de
  G2/G3 —`fase1_determinism_evidence.txt`, `baseline_verified/manifest.txt`— se
  leen pero no se hashean dentro del root) y **D14** (en el runner G9 degrada a
  SKIP: el CI no compila LaTeX, así que la corrección a nivel LaTeX la cubre la
  máquina de referencia, no el runner).

### R-1.3 Copia out-of-band

Estado: **enviada**. Un solo mensaje: la carpeta `Enviados` de la cuenta Gmail
contiene exactamente un registro con este asunto, y los otros registros con ese
texto están en `Borradores`/`Todos` y no en `Enviados`, es decir son borradores
nunca enviados. Todo lo que sigue sale de las **copias recibidas** —las que
cruzaron el transporte y volvieron—, no de la copia local del enviado.

| campo | valor |
|---|---|
| Fecha (`Date`) | `Thu, 8 Oct 2026 18:50:12 -0400` = **2026-10-08T22:50:12Z** |
| `Message-ID` | `<3e1b76af-7944-45a0-8688-290e7eb41a29@gmail.com>` |
| `From` | `Gmail <andromedacomputerca@gmail.com>` |
| `To` | `ilichblanco@andromedacomputer.net` (entregado: `Delivery-date` 22:50:57Z) |
| `Cc` | `marketing@andromedacomputer.net` (entregado: `Delivery-date` 22:50:57Z) |
| Adjunto | `anchor_root.sha256.ots`, 945 B, sha256 `e78cab51…` — **idéntico byte a byte** al del repo |
| Cuerpo | 2201 B, sha256 `b47eb5dc2696f0a05b20c138fd4c98a3cd37337a156fc8d6ae87c58fb912d304` |
| Registro completo | copia del `Cc`: 10440 B, `eb42c463…`; copia del `To`: 10444 B, `e17bfa5b…` |
| Recepción | 4 saltos: cliente → `smtp.gmail.com` (22:50:14Z) → `mail-vk1-f180.google.com` (22:50:36Z; la copia del `To` entra por `mail-ua1-f52.google.com`) → `dfw-s05.nixihost.com` (esmtps, TLS1.3, Exim 4.100.1) → entrega local LMTP (22:50:57Z) |
| Firmas DKIM | `DKIM-Signature` y `X-Google-DKIM-Signature`, ambas `v=1; a=rsa-sha256; d=gmail.com; s=20251104`; `t=1791499815` (22:50:15Z), `x=1792104615` (2026-10-15T22:50:15Z) |

Cadena de custodia, sin adornos:

- **El adjunto recibido sella el compromiso.** Guardado desde la copia recibida:
  945 B, sha256 `e78cab51…`, `cmp` idéntico al del repo, y `ots verify` sobre esa
  copia (con el objetivo al lado) dice `Assuming target filename is
  'anchor_root.sha256'` y **no** dice `File does not match`: el compromiso dentro
  del `.ots` es exactamente `83001ca2…`.
- **Cinturón y tirantes.** El cuerpo lleva además el `.ots` en base64 entre
  marcadores, en 20 líneas; decodificado da 945 B y `e78cab51…`, el mismo valor.
  Si un proveedor descartase adjuntos, el testigo viaja igual.
- **Firmas de Google, verificadas aquí.** Con `dkimpy`, aislando cada cabecera (se
  borra la otra y se repite la verificación): `DKIM-Signature` → `True` y
  `X-Google-DKIM-Signature` → `True`. DKIM firma el **cuerpo entero**, adjunto
  incluido. El instrumento se probó antes de creerle: cambiar un carácter del
  digest o del asunto en la copia recibida devuelve `False`.
- **Estabilidad entre buzones.** Los dos registros recibidos difieren en 38 líneas
  (envolvente, `Received`, entrega) y por eso sus hashes completos difieren; el
  **cuerpo** y el **adjunto** son idénticos en ambos. El valor estable es el
  `Message-ID` más los dos hashes de parte, no el hash del registro entero.
- **Dos proveedores, un dominio y un titular.** La cadena cruza Google (firma y
  almacén) y `nixihost`/`andromedacomputer.net` (recepción y almacén); ninguno de
  los dos es GitHub. Pero la `Cc` **no cumple** lo que esta sección pedía antes:
  `marketing@andromedacomputer.net` está en el **mismo dominio** que el `To`, así
  que los dos destinos comparten dominio, DNS y servidor de correo — **un solo
  fallo de dominio, no dos**. Y los tres buzones son de la misma persona: la
  independencia es **a nivel de proveedor, no a nivel de tercero**. Se declara la
  desviación en vez de dar por cumplido un requisito que no se cumplió.
- **La firma caduca.** `x=1792104615` = 2026-10-15T22:50:15Z: pasada esa fecha un
  verificador *puede* rechazar la firma por expirada. Las copias del mensaje
  siguen existiendo; lo que caduca es la atestación criptográfica de Google, y
  rehacerla exige que la clave de `20251104._domainkey.gmail.com` siga publicada.
- No hay cabeceras `ARC-*` ni `Authentication-Results` en la copia recibida: el MX
  de destino **no** añadió veredicto propio. La única atestación de tercero es la
  de Google.

Lo que esto **no** prueba: que el `.ots` esté confirmado. El enviado es el
**pendiente** (`e78cab51…`); lo que el correo fija es que ese recibo pendiente
existía el 2026-10-08T22:50:12Z, en dos buzones y con la firma de Google. Quien
tenga el adjunto puede completarlo por su cuenta con `ots upgrade`, porque los
calendarios ya agregaron (§R-1.5). El `.ots` completado vive en el repo desde el
2026-10-09 (`6b28be97…`, §R-1.6) y se deriva de ese mismo compromiso: el hash
del fichero —el root— no cambia, sólo el recibo que lo acompaña.

### R-1.4 Reproducción

    python3 -m venv ~/.local/venvs/ots && ~/.local/venvs/ots/bin/pip install opentimestamps-client==0.7.2
    ots stamp verification/anchor_root.sha256                    # 4 envíos; escribe el .ots
    strings verification/anchor_root.sha256.ots | grep -c 'https://'   # 4 (2ª vía del conteo)
    sha256sum verification/anchor_root.sha256.ots                # e78cab51… antes de promover; 6b28be97… desde §R-1.6
    ots verify verification/anchor_root.sha256.ots               # exit 1 sin nodo: «Could not connect to Bitcoin node»
    ots upgrade verification/anchor_root.sha256.ots              # tras la confirmación en Bitcoin; idempotente

Evidencia del envío (§R-1.3), leída del propio almacén de Thunderbird
(`~/.thunderbird/<perfil>/ImapMail/…`) y no de la pantalla: se localiza el
registro por su `Message-ID`, se compara el adjunto y se validan las firmas.

    python3 -m pip install --user dkimpy
    python3 -c 'import dkim,sys;print(dkim.verify(open(sys.argv[1],"rb").read()))' recibido.eml
    # aislando cada firma (se borra la otra cabecera y se repite): True en las dos
    # guardado desde la copia recibida: 945 B, sha256 e78cab51…, cmp con el del repo
    # ots verify sobre esa copia: «Assuming target filename…», sin «File does not match»

### R-1.5 Agregación en Bitcoin (medido después del sellado)

El sellado fue a las `21:34:07Z` y las cuatro atestaciones quedaron pendientes.
Medido después, **sobre una copia en `/tmp`** (así se hizo en su momento; §R-1.6
promueve luego el resultado al repo).

    cp verification/anchor_root.sha256 verification/anchor_root.sha256.ots /tmp/probe/ && cd /tmp/probe
    ots upgrade anchor_root.sha256.ots   # exit 0: «Got 2 attestation(s) from cache» + «Success! Timestamp complete»
    ots info anchor_root.sha256.ots      # sigue habiendo 4 PendingAttestation, y dos BitcoinBlockHeaderAttestation
    sha256sum anchor_root.sha256.ots     # 6b28be97…  (medido antes de promover; desde §R-1.6 el commitado es éste)

Dos calendarios agregaron el compromiso a un bloque:

- `BitcoinBlockHeaderAttestation(970536)`, merkle root `e2376ba95d40…`, bloque de
  `2026-10-08T21:48:49Z`
- `BitcoinBlockHeaderAttestation(970537)`, merkle root `a87a055e88c2…`, bloque de
  `2026-10-08T22:00:55Z`

Las dos raíces coinciden con las que imprime `ots info` y con las que devuelve un
explorador público para esas alturas. Eso **no** es verificación criptográfica
completa (haría falta el encabezado del bloque, es decir un nodo) y el explorador
es un tercero: se cita como medición, no como prueba. El cliente resolvió las
atestaciones desde su caché `~/.cache/ots`, poblada en una verificación previa.

Nota de cronología: el correo salió a las `22:50:12Z`, **después** de los dos
bloques. El testigo externo cubre por tanto el `.ots` pendiente, cuyo compromiso
es anterior a `21:48:49Z` según la cadena de Bitcoin (la hora de un bloque la
declara el minero, acotada por la regla de *median-time-past*).

Promover el estado completado —`ots upgrade` en el repo y reescritura de R-1,
R-1.2 y R-1.4 con el hash nuevo y el número de bloque— es un cambio aparte,
ejecutado el 2026-10-09: **§R-1.6**.

### R-1.6 Promoción del estado completado (Turn B, 2026-10-09)

El estado completado vivía sólo en `/tmp` (§R-1.5). Promoverlo es repetir el
`upgrade` sobre una copia y, **sólo si el resultado coincide** con lo ya medido,
sustituir el recibo del repo. Sustituir es seguro porque el `.ots` **no** está
entre los diez ficheros que el root compromete —el root sella el ancla y sus
insumos; el recibo es el sobre externo—, así que el digest del ancla sigue
siendo `83001ca2…` y la guarda G11 sigue verde:

    grep -c 'ots' verification/anchor_root.sha256      # 0: el recibo no está en el root

Medido (`2026-10-09T16:07Z`, local `12:07 -04`):

    rm -rf /tmp/upg && mkdir -p /tmp/upg
    cp verification/anchor_root.sha256 verification/anchor_root.sha256.ots /tmp/upg/ && cd /tmp/upg
    ots upgrade anchor_root.sha256.ots
    #   Got 2 attestation(s) from cache
    #   Success! Timestamp complete                       -> exit 0
    ots info anchor_root.sha256.ots
    #   File sha256 hash: 83001ca2…   (el compromiso; = sha256 del root)
    #   4 PendingAttestation + 2 BitcoinBlockHeaderAttestation
    #     BitcoinBlockHeaderAttestation(970536)  merkle e2376ba95d40…95da
    #     BitcoinBlockHeaderAttestation(970537)  merkle a87a055e88c2…ec05
    sha256sum anchor_root.sha256.ots
    #   6b28be97603ce2b2a2f1879ef5393aaf26c1bf3a0d3338222e9c9551b903141c   (2949 B)
    #   = exactamente el hash que §R-1.5 había medido en /tmp
    ots verify anchor_root.sha256.ots
    #   Assuming target filename is 'anchor_root.sha256'
    #   Could not connect to Bitcoin node: Cookie file unusable …/.bitcoin/.cookie
    #   -> exit 1 por falta de nodo; el compromiso del recibo no se discute
    #      (no hay «File does not match»)
    cp /tmp/upg/anchor_root.sha256.ots verification/anchor_root.sha256.ots

Trazabilidad: el recibo **pendiente** (`e78cab51…`, 945 B) no se pierde; sigue en
el historial, comprobado en el commit padre de la promoción:

    git show 4ddb5f4:verification/anchor_root.sha256.ots | sha256sum
    #   e78cab51c6075e03b8c8ac69ddc442005d71b57d79d13d357e8a4814f05998b9

Un mismo compromiso, dos formas del recibo: el pendiente (lo que viajó por
correo, §R-1.3) y el completado (lo que vive en el repo). Ninguna de las dos
altera el ancla ni el sello: lo sellado fue el root, y el root no cambió.

## R-2 — Recibo OpenTimestamps del root de P6a

Fecha: 2026-10-11, re-anclaje `2026-10-11T21:48:40Z`; el `.ots` sellado a las `21:49Z` (UTC; local `17:49 -04`). HEAD cuyo
árbol se selló: `094c41b`; el `.ots` vive en su propio commit, `ccc7e55`. HEAD anclado
*dentro* del root (el que sella G10): `aaaf460`.

Este sello **sustituye** al de §R-1, y por la razón que el propio §Alcance declara:
`docs/paper/main.tex` cambió (P6a), y todo cambio en cualquiera de los diez ficheros
que el root compromete invalida el sello anterior. El recibo de D1 no se destruye —se
apartó del árbol sólo para poder sellar— y su valor no sale de ese archivo temporal
sino de un comando.

| campo | valor |
|---|---|
| Artefacto sellado | `verification/anchor_root.sha256` (10 pares) |
| SHA-256 del artefacto | `217d6d51384b051e82d74b6d82e09bb111fd779deff280c0383851ba941cf6d5` |
| Recibo | `verification/anchor_root.sha256.ots` (**735 bytes**, **pendiente**) |
| SHA-256 del recibo | `c0ca6425c5af24bd945c2acd433b30e826d47d4f39f50e658ae4a6542fa5ab71` |
| Cliente | `ots` v0.7.2 |
| Envío a calendarios | 4 *(4 líneas `Submitting to remote calendar`)* |
| Atestaciones | **4 `PendingAttestation`** (alice, finney, bob, catallaxy) y **ninguna** `BitcoinBlockHeaderAttestation` todavía; derivado de `ots info`, no de la salida del cliente |
| Verificación | `ots info` → `File sha256 hash: 217d6d51…`: el compromiso del recibo es el del artefacto. `ots verify` → exit 1 con las cuatro líneas `Pending confirmation in Bitcoin blockchain` y **sin** `File does not match`: el recibo resuelve su objetivo y sólo le falta la confirmación en un bloque |
| Sustituye a | `6b28be97603ce2b2a2f1879ef5393aaf26c1bf3a0d3338222e9c9551b903141c` (2949 B; con Bitcoin en los bloques `970536`/`970537`), el recibo de D1 sobre `83001ca2…` |
| Recuperación del anterior | `git show aaaf460:verification/anchor_root.sha256.ots \| sha256sum` → `6b28be97…`: sigue en el historial y no depende de ningún archivo fuera del repo |

Promoción, para cuando toque: el recibo de §R-1 llegó a prueba Bitcoin porque se
volvió a ejecutar `ots upgrade` cuando un calendario ya había agregado el compromiso
en un bloque (§R-1.5–§R-1.6). El de aquí está recién enviado; `ots upgrade
verification/anchor_root.sha256.ots` y el `.ots` se reemplaza otra vez. Promover no
exige re-anclar: el recibo vive fuera del root, que es lo que evita la circularidad.

### R-2.1 Por qué este recibo no invalida las referencias selladas

El root compromete `docs/paper/main.tex` **y** los tres ficheros de `docs/audit/` que
lo citan por número de línea (`claim-registry.csv`, `numerical-verification.md`,
`content-audit-pending.md`). Por eso P6a se hizo **1:1** —doce líneas reemplazadas,
1410 → 1410— y por eso este sello no deja obsoleta ninguna de esas tres citas: las que
ya eran inexactas en `aaaf460` siguen siéndolo (P6b las lleva), y ninguna pasó a serlo
por P6a.

`verification/output_manifest.sha256` no cambió (35 pares idénticos byte a byte), así
que los 35 outputs no se regeneraron: este root sella un árbol en el que lo único que
se movió es el paper y los dos manifiestos que lo sellan.


## R-3 — Recibo OpenTimestamps del root de P6b

Fecha: 2026-10-12, re-anclaje `2026-10-12T00:54:19Z`; el `.ots` sellado a las
`00:55:26Z` y **promovido a prueba Bitcoin** a las `02:46:10Z` (UTC; local
`20:54`/`20:55` del día 11 y `22:46` del 11 `-04`). HEAD al re-anclar:
`d8d2e55` (sobre ese árbol se aplicó el lote P6b, todavía sin commitear); HEAD
anclado *dentro* del root (el que sella G10): `d8d2e55`.

Este sello **sustituye** al de §R-2, y por la razón que el propio §Alcance
declara: P6b tocó `docs/paper/main.tex` y, con él, los tres inputs sellados que
lo citan por número de línea. §R-2.1 dejó escrito que las citas de esos tres
ficheros "las que ya eran inexactas en `aaaf460` siguen siéndolo (P6b las
lleva)". P6b no se limitó a llevarlas: las **re-derivó** (§R-3.1), y el sello de
§R-2 quedó obsoleto en cuanto el root cambió de digest.

| campo | valor |
|---|---|
| Artefacto sellado | `verification/anchor_root.sha256` (10 pares) |
| SHA-256 del artefacto | `79ac6783523cf2c656795ac146107122cafc101d8fa4c27bcfebb5d91d0b4fdd` |
| Recibo | `verification/anchor_root.sha256.ots` (**2774 bytes**, **promovido**: con atestación Bitcoin) |
| SHA-256 del recibo | `46755224943988d0d4353c5e82f11960920220a9df696bb679141f655904d8c5`; el pendiente de 805 B era `1e5e5cb69748872a34060d668a6bde2d5ec5fe35be0f04588edc5dc376dbd2f8` |
| Cliente | `ots` v0.7.2 |
| Envío a calendarios | 4 *(4 líneas `Submitting to remote calendar`)* |
| Atestaciones | **2 `BitcoinBlockHeaderAttestation` en los bloques `971017` y `971018`** (llegadas por `alice` y `bob`), más 4 `PendingAttestation` que quedan como ramas ya innecesarias; derivado de `ots info`, no de la salida del cliente |
| Verificación | `ots info` → `File sha256 hash: 79ac6783…`: el compromiso del recibo es el del artefacto. `ots verify` → exit 1 con `Could not connect to Bitcoin node: Cookie file unusable ([Errno 2] No such file or directory: '/home/ilich/.bitcoin/.cookie')`, es decir, este entorno no tiene nodo Bitcoin: la prueba está **en el recibo** y se comprueba con un nodo. Los dos bloques existen en la cadena: `curl -s https://blockstream.info/api/block-height/971017` → `00000000000000000000f418a6953e467b4ae6e63ab99060c1ffc735dc1763b3` y `…/971018` → `0000000000000000000144f8b6d6f77d0ea60cac10fe025b4130773b6b4abf70` |
| Sustituye a | `c0ca6425c5af24bd945c2acd433b30e826d47d4f39f50e658ae4a6542fa5ab71` (735 B; pendiente), el recibo de P6a sobre `217d6d51…` |
| Recuperación del anterior | `git show HEAD:verification/anchor_root.sha256.ots \| sha256sum` → `c0ca6425…`: sigue en el historial y no depende de ningún archivo fuera del repo |
| Commits del lote | `3955d91` (el aparato C1–C4, las citas re-derivadas y el root), `874188c` (este recibo), `14dcee0` (§R-3 y §R-3.1) |

Promoción — y aquí llegó: `ots upgrade verification/anchor_root.sha256.ots` →
`Got 1 attestation(s) from https://bob.btc.calendar.opentimestamps.org`,
`Got 1 attestation(s) from https://alice.btc.calendar.opentimestamps.org`,
`Success! Timestamp complete` (bloques `971017` y `971018`). El recibo pasó de
805 a **2774 bytes** y de pendiente a prueba Bitcoin en la misma sesión, sin
re-sellar y **sin re-anclar**: el `--check` posterior devuelve exit 0 con
`anchor_root.sha256` idéntico byte a byte (10 pares), que es la demostración de la
regla — el recibo vive fuera del root, y eso es lo que evita la circularidad.

Una trampa del cliente que este sello encontró: `ots stamp` **no sobrescribe** un
`.ots` existente (`Failed to create timestamp 'verification/anchor_root.sha256.ots':
[Errno 17] File exists`) y, aun así, **ya ha enviado** el compromiso a los cuatro
calendarios. El envío no se pierde, pero el `.ots` hay que generarlo apartando el
anterior (es lo que hacen §R-1 y §R-2). El primer intento de aquí fue exactamente
eso: 4 envíos, `.ots` intacto (`c0ca6425…`); el `.ots` de 805 bytes salió del
segundo, y `ots info` confirma que su compromiso es el root de P6b. Sobre ese
mismo compromiso —y sin un tercer envío— `ots upgrade` construyó después el
promovido de 2774 bytes.

### R-3.1 Por qué este recibo sí invalida las referencias selladas — y qué se hizo

§R-2.1 pudo escribir "este sello no deja obsoleta ninguna de esas tres citas"
porque P6a se hizo **1:1** (1410 → 1410 líneas). P6b no: el aparato C1–C4 llevó el
paper de **1410 a 1566 líneas** (`wc -l docs/paper/main.tex`; 1410 en `d8d2e55`),
al convertir bloques `center` en `table[H]` con `\caption` y añadir texto. Toda
cita `main.tex:NNNN` de los tres inputs sellados quedaba, por tanto, desplazada, y
el root de §R-2 sellaba el desfase.

La re-derivación se hizo con un mapa de líneas `difflib` HEAD → árbol de trabajo
(`/tmp/p6b_pointers.py`, herramienta desechable, no versionada) sobre las formas de
cita que el repo usa: `` `main.tex` LNNN ``, `main.tex:NNN`, `:NNN` y `LNNN` de
continuación —con ancla al fichero nombrado más cercano, para no tocar las
`L20`/`L40` de `threshold_quantization.py`— y la columna `line` de
`claim-registry.csv`. Resultado derivado:

- **316** tokens citados: **313** re-derivados, **1** histórico (marcado
  `antigua`/`forma parte de una`), y **3** irresolubles por diseño: los
  `main.tex:35` de `content-audit-pending.md` y `eje-vi-style-report.md`, ya
  muertos antes de P6a (pre-C-44).
- **23** ficheros reescritos, `claim-registry.csv` incluido (27 filas).
- Validación estructural: **396** citas mapeadas, **0** cambios de sección LaTeX
  (una cita desviada habría cambiado de sección) y el mapa estrictamente
  monótono.
- Los dos `.py` cuyo *stdout* imprime citas (`zk/threshold_quantization.py`,
  `rmt/clique_spectra_seeds.py`) se regeneraron, y sus cuatro copias
  (`baseline_verified/` más los `results/`) coinciden byte a byte:
  `output_manifest.sha256` cambia en **2 pares** y los otros **33** son
  idénticos.

Una precisión de método: el remap **mueve números, no adjudica significados**. Donde
una cita ya era imprecisa en `d8d2e55`, esta re-derivación la deja imprecisa en el
mismo sentido. El caso quedó medido: la frase que `content-audit-pending.md` cita
como "nearby values give similar results" vive en `main.tex:1183` de `d8d2e55` y en
`:1268` del árbol actual; las citas que la invocan —`content-audit-pending.md` con
`:1133` y `F-019` en `numerical-verification.md` con `:1215`— se remapearon a
`:1215` y `:1304`, así que siguen sin apuntar a la frase, exactamente como en
`aaaf460`. La validación estructural confirma que cada cita conserva su sección
padre (`\subsection{Reproducibility}` para `:1133`→`:1215`, `Stability of
Conclusions` para `:1183`→`:1268`, `Summary of the Section` para `:1215`→`:1304`).
Decidir *qué* debe citar cada número es una edición de contenido, no una
re-derivación, y no forma parte de este lote.

Nota de disciplina: el commit de P6b debe preservar los diez ficheros que el root
compromete tal como quedaron aquí. Cualquier retoque posterior exige re-anclar;
`bash verification/fase0_anchor.sh --check` (G11) lo dice en un comando.

## R-4 — Recibo OpenTimestamps del root de P7

Fecha: 2026-10-12, re-anclaje `2026-10-12T03:28:48Z`; el `.ots` sellado a las
`03:29Z` y **promovido a prueba Bitcoin** a las `19:54Z` (UTC; local `23:28`/`23:29`
del día 11 y `15:54` del día 12, `-04`). HEAD al re-anclar:
`bfe329d` (sobre ese árbol se aplicó el lote P7a, todavía sin commitear); HEAD
anclado *dentro* del root (el que sella G10): `bfe329d`. El lote se commiteó como
`6440ac5`, padre del commit que añade este recibo; la promoción vive en un commit
posterior (§R-4.2).

Este sello **sustituye** al de §R-3, por la razón que el propio §Alcance declara:
P7a tocó `docs/paper/main.tex` (los metadatos del PDF). El recibo de P6b no se
destruye —se apartó del árbol sólo para poder sellar— y su valor sale de un
comando, no de ese archivo temporal.

| campo | valor |
|---|---|
| Artefacto sellado | `verification/anchor_root.sha256` (10 pares) |
| SHA-256 del artefacto | `5d6002ba02234120106fa272586f657d0d07649d58ca0f5368fadaf30890f22e` |
| Recibo | `verification/anchor_root.sha256.ots` (**5058 bytes**, **promovido**: ya con atestación Bitcoin) |
| SHA-256 del recibo | `38910c8d61292fb77b3390a9f38d12b946a1774c6b1c369f43fe5dc8cab04910`; el **pendiente**, el que se selló a las `03:29Z`, era `f6209374b6e33d601c1eb138005fd8c0788312629ce1684c3feec702c14a16fa` (910 B) y sigue recuperable (§R-4.2) |
| Cliente | `ots` v0.7.2 |
| Envío a calendarios | 4 *(4 líneas `Submitting to remote calendar`)* |
| Atestaciones | **4 `BitcoinBlockHeaderAttestation`**, una por calendario, en los bloques `971035`, `971036`, `971047` y `971090`, más las 4 `PendingAttestation` que quedan como ramas ya innecesarias; derivado de `ots info`, no de la salida del cliente |
| Verificación | `ots info` → `File sha256 hash: 5d6002ba…`: el compromiso del recibo es el del artefacto. `ots verify` → exit 1 con `Could not connect to Bitcoin node: Cookie file unusable ([Errno 2] No such file or directory: '/home/ilich/.bitcoin/.cookie')`, es decir, este entorno no tiene nodo Bitcoin: la prueba está **en el recibo** y se comprueba con un nodo. Los cuatro bloques existen en la cadena y sus raíces merkle coinciden con las del recibo: `curl -s https://blockstream.info/api/block-height/971090` → `00000000000000000001c16f3f5772150f617a42a50a4379b18edd634d131ed3`, y las otras tres en §R-4.2 |
| Agregación en Bitcoin | **dentro del recibo desde 2026-10-12**, 16 h después del sello: los bloques `971035`–`971090`, el primero a las `03:46:29Z` (17 min después del sello) y el último a las `12:06:00Z` — ver §R-4.2 |
| Sustituye a | `46755224943988d0d4353c5e82f11960920220a9df696bb679141f655904d8c5` (2774 B; con Bitcoin en los bloques `971017`/`971018`), el recibo de P6b sobre `79ac6783…` |
| Recuperación del anterior | `git show 874188c:verification/anchor_root.sha256.ots \| sha256sum` → `46755224…`; en la misma sesión se copió a `/tmp/root_79ac6783_r3.ots` |

Promoción — y aquí llegó, 16 h después del sello: `ots upgrade
verification/anchor_root.sha256.ots` sobre el fichero del repo →

    Got 1 attestation(s) from https://btc.calendar.catallaxy.com
    Got 1 attestation(s) from https://bob.btc.calendar.opentimestamps.org
    Got 1 attestation(s) from https://finney.calendar.eternitywall.com
    Got 1 attestation(s) from https://alice.btc.calendar.opentimestamps.org
    Success! Timestamp complete                                        -> exit 0

Respondieron **los cuatro** calendarios, así que el recibo pasó de 910 a **5058
bytes** y de pendiente a prueba Bitcoin, sin re-sellar y **sin re-anclar**: el
`--check` posterior devuelve exit 0 con `anchor_root.sha256` idéntico byte a byte
(10 pares), que es la demostración de la regla — el recibo vive fuera del root, y
eso es lo que evita la circularidad. El transcript y el cruce contra un explorador
están en §R-4.2.

### R-4.1 Por qué este recibo no invalidó ninguna referencia sellada

§R-3.1 tuvo que re-derivar 316 tokens porque P6b llevó el paper de 1410 a 1566
líneas. P7a hizo lo contrario: los metadatos del PDF entraron **en la línea 19 ya
existente** (`\hypersetup{…}`), así que `main.tex` sigue con **1566 líneas** y el
root se movió en **un solo par** —el del paper— de sus diez. Medido:

    wc -l docs/paper/main.tex                                # 1566 antes y después
    git diff --stat -- verification/anchor_root.sha256       # 1 línea (el par del paper)
    git diff --stat -- verification/audit_manifest.sha256    # 3 líneas (sello, HEAD, main.tex)
    git diff --exit-code -- verification/output_manifest.sha256   # sin cambio: 35 pares idénticos

Consecuencia: las citas `main.tex:NNNN` de los tres inputs sellados siguen siendo
válidas por construcción, sin remap — **120** de esa forma sola
(`grep -oh 'main\.tex:[0-9]\+' docs/audit/claim-registry.csv
docs/audit/numerical-verification.md docs/audit/content-audit-pending.md | wc -l`)
más las formas continuadas `:NNN`, que son posicionales. Y como lo único que
cambió es el contenido de la línea 19, ninguna cita puede apuntar a una línea
distinta: la más baja de las selladas es la **35**, que da el mismo comando con
`| grep -oE '[0-9]+$' | sort -n | head -1`. La regla que esto deja está en §4 del
`traspaso local.md`: una edición en el sitio cuesta una línea; una que cambia el recuento
de líneas cuesta el mapa entero.

    sha256sum verification/anchor_root.sha256             # 5d6002ba… (artefacto sellado)
    sha256sum verification/anchor_root.sha256.ots         # 38910c8d… (5058 B, promovido en §R-4.2; el pendiente era f6209374…, 910 B)
    strings verification/anchor_root.sha256.ots | grep -oE 'https://[a-z0-9._/-]+' | sort -u   # 4 calendarios (2ª vía)
    ots info verification/anchor_root.sha256.ots          # 4 BitcoinBlockHeaderAttestation + 4 PendingAttestation
    ots verify verification/anchor_root.sha256.ots        # exit 1 sin nodo; sin «File does not match»
    ots upgrade verification/anchor_root.sha256.ots       # idempotente tras la promoción de §R-4.2

### R-4.2 Promoción del estado completado (misma sesión, 2026-10-12)

§R-1.6 promovió copiando a `/tmp`; §R-3 promovió sobre el fichero del repo, en la
misma sesión. Aquí, lo segundo. Antes de sustituir nada se comprobó que el resultado
fuera el esperado: §R-4.1 dejó el sello ejecutado a las `03:29Z`, y a las `03:37Z`
—cuando corrió la guarda— `ots info` seguía **sin** ninguna atestación Bitcoin. No
era un fallo: el primer bloque que agregó el compromiso no llegó hasta las
`03:46:29Z`.

Efecto de la promoción, medido y no recordado:

    ls -l verification/anchor_root.sha256.ots       # 5058 B (el pendiente: 910)
    sha256sum verification/anchor_root.sha256.ots   # 38910c8d61292fb77b3390a9f38d12b946a1774c6b1c369f43fe5dc8cab04910
    ots info verification/anchor_root.sha256.ots | grep -c BitcoinBlockHeaderAttestation   # 4
    ots info verification/anchor_root.sha256.ots | grep -c PendingAttestation              # 4 (ramas ya innecesarias)
    strings verification/anchor_root.sha256.ots | grep -oE 'https://[a-z0-9._/-]+' | sort -u   # los 4 calendarios (2ª vía)
    ots upgrade verification/anchor_root.sha256.ots  # idempotente: otra vez «Success! Timestamp complete», sha256 sin cambio
    ots info verification/anchor_root.sha256.ots | head -1   # File sha256 hash: 5d6002ba… (el compromiso no cambió)

Las cuatro atestaciones, cada una con la raíz merkle que imprime `ots info`
(`… | grep -E 'BitcoinBlockHeaderAttestation|merkle root'`), y el cruce contra un
explorador público — bloque por altura, raíz por hash de bloque:

| calendario | bloque | merkle root (del recibo) | hora del bloque (explorador) |
|---|---|---|---|
| `alice` | `971035` | `ec1a44c248ff78885896762904ab57fb13e4f482c4a6504458f24d5198674cf9` | `2026-10-12T03:46:29Z` |
| `bob` | `971036` | `e8b74a39dd7403576085d41c459e347c6e829a1c6c2c5b339400e732a8d852fc` | `2026-10-12T03:53:14Z` |
| `finney` | `971047` | `33918556ce05fd459bbee9a5d80dc4e6affb6cdf24b6e4eb0d3be39305cf1d64` | `2026-10-12T05:02:23Z` |
| `catallaxy` | `971090` | `6f0e51f1479f48f8af74ba2a0fe130a14c91470dd9aaca1386624b88687d713e` | `2026-10-12T12:06:00Z` |

    for h in 971035 971036 971047 971090; do
      bh=$(curl -s https://blockstream.info/api/block-height/$h)                       # 0000000000000000000…: los cuatro hashes existen
      curl -s https://blockstream.info/api/block/$bh | python3 -c 'import sys,json;print(json.load(sys.stdin)["merkle_root"])'
    done        # cuatro líneas, idénticas a la columna «merkle root (del recibo)»

Las cuatro coinciden y las cuatro alturas existen en la cadena: eso **no** es
verificación criptográfica completa —haría falta el encabezado del bloque, es decir
un nodo— y el explorador es un tercero: se cita como medición, no como prueba. Lo
que sí trae el recibo desde la promoción es la prueba: cuatro
`BitcoinBlockHeaderAttestation` dentro del `.ots`, que es justo lo que §R-1.2
distingue del simple recibo de envío.

Trazabilidad del pendiente: el `.ots` sellado a las `03:29Z` (`f6209374…`, 910 B)
no se pierde; sigue en el historial, comprobado en el commit que lo añadió, y
también en la copia fuera del repo:

    git show 37e69cf:verification/anchor_root.sha256.ots | sha256sum
    #   f6209374b6e33d601c1eb138005fd8c0788312629ce1684c3feec702c14a16fa
    sha256sum /tmp/r4_pending_f6209374.ots               # el mismo valor
    sha256sum verification/anchor_root.sha256.ots.bak    # f6209374… otra vez: el cliente
    #   movió el pendiente a FILE.bak en el propio `upgrade` (`otsclient/cmds.py`),
    #   así que hay una tercera copia en disco; está ignorada por `.gitignore`
    #   (*.ots.bak) porque su valor es el del historial

Copia out-of-band: §R-1.3 mandó por correo el `.ots` **pendiente** del root de D1
(945 B) —lo que se puede enviar en el momento del sellado—. Para R-4 **no hay envío
registrado**: la copia del pendiente vivió en `/tmp/r4_pending_f6209374.ots` y en el
historial de git (`37e69cf`), que no son testigos externos; el testigo externo de
R-4 es su cadena de Bitcoin, no un correo. Lo que conviene copiar fuera del repo es
ahora el `.ots` **promovido** (`38910c8d…`, 5058 B), y eso sigue **pendiente**.

Nota de cronología: el compromiso es **anterior** al primer bloque que lo agregó
(`03:46:29Z`) — el sello es de las `03:29Z`, y la hora de un bloque la declara el
minero, acotada por la regla de *median-time-past*. Promover no exige re-anclar: lo
sellado fue el root, que no cambió, y este fichero no está entre los diez —lo
demuestra el `git diff --stat` de §R-4.1, que ve **una** sola línea, la del paper.

## R-5 — Recibo de la re-derivación de punteros de P9.4

P9.4 repite el trabajo de §R-3.1 sobre el árbol que dejan P9.1, P9.2 y F-022.
`main.tex` pasa de **1566 a 1578 líneas** (`git diff --numstat`: 21 inserciones y 9
borrados) en diez hunks, de modo que toda cita `main.tex:NNN` sellada queda
desplazada. La re-derivación se hizo con `~/p9/p9_pointers.py` (herramienta
desechable, no versionada) y **no** con `difflib`: el mapa se deriva de los hunks del
diff —que son exactos— y resulta una función a trozos estrictamente monótona:

| rango en HEAD (`607f9b9`) | rango en el árbol de trabajo | causa |
|---|---|---|
| 1–1029 | 1–1029 (identidad) | hunks 1:1 en 41, 58–59, 76, 976 y 1028 |
| 1030 | 1030 | reemplazo 1→8; la frase de reducción de reputación sigue aquí |
| 1031–1032 | 1038–1039 | cola del reemplazo anterior |
| 1033–1322 | +8 | inserción en 1040 (`\label{subsec:freshness}`) |
| 1323–1566 | +12 | cuatro líneas insertadas en 1331 (publisher y ventana de detección) |

Cifras derivadas (tabla puente completa en `~/p9/p9_table.tsv`, 422 filas):

- **411 tokens** de texto inventariados en 25 ficheros: `main.tex:NNN` 263,
  `` `main.tex` LNNN `` 32, `` `:NNN` `` 101 y `:NNN` desnudo 15; más las **27** filas
  del registro con columna `line`.
- **120 punteros reescritos** (71 + 9 + 29 + 6 de texto, más 5 en el registro) en
  **9 ficheros** del alcance; los otros cuatro no tenían ningún puntero desplazado.
- **11 overrides** verificados a mano donde el párrafo cita el paper sin nombrar
  `main.tex` (P8.2/P8.4 del plan y seis líneas de `content-audit-pending.md`).
- **0 cambios de sección LaTeX**: al ser el mapa monótono, ninguna cita puede
  cruzar un `\section`/`\subsection`.
- Segunda pasada **byte-idéntica**: la transformación toma siempre el blob de `HEAD`
  como base, así que es una función pura y no acumula desplazamiento.

**Alcance y exclusiones.** Se reescriben solo los documentos que forman parte del
ancla auditada y siguen vivos: los siete informes de auditoría, `claim-registry.csv`
y el plan. Quedan **sin remapear**, por decisión registrada aquí:

- `docs/audit/triage-external-review-2026-10.md` (hoja de trabajo sin sellar): 24
  punteros que habrían entrado.
- `anchor-receipts.md` (este fichero): sus §R-3.1 y §R-4 citan lo que se hizo a
  líneas concretas; remapearlas falsificaría el recibo.
- `verification/eip_cost_check.py` y `data-layer/attacker_profit_analytical.py`: su
  comentario de línea **se imprime** en el output sellado, de modo que remapear el
  fuente rompería el baseline sin beneficio (mismo criterio que P6b).
- Cuatro scripts más (`src/zk/.../range_proof.rs`, `rmt/calibration_heavy_tail.py`,
  `rmt/clique_spectra_seeds.py`, `zk/threshold_quantization.py`) y cuatro outputs
  sellados: fuera del alcance de P9.4.
- Las diez líneas de **crónica** del plan (1725, 1735, 1743, 2170, 2224, 2232, 2234,
  2238, 2241, 2640), que citan lo que P6a/P6b hicieron: esos números son hechos
  históricos, no punteros vivos.

**Citas ya muertas.** La columna `muertos` de la tabla puente marca **98** punteros
cuya línea destino no existe o está en blanco: 71 en ficheros del alcance
(`content-audit-pending.md` 38, plan 8, `eje-v` 6, `eje-iii` 6, `informe local de metodología` 4,
`contexto local` 3, `eje-vi-style` 2, `eje-ii` 2, `eje-iv` 1, registro 1) y
27 en ficheros solo informados. El remap **mueve el número, no adjudica el
significado**: una cita muerta sigue muerta, desplazada igual que las vivas, para que
una futura corrección parta de la misma base. El caso medido es el de §R-3.1 otra
vez: `content-audit-pending.md` dice que `R_{\mathrm{std}}` aparece en
`main.tex:1063`, `:1126` y `:1133`, pero en HEAD esas líneas son una blanca,
`\subsection{Results}` y `\begin{tabular}` —las ocurrencias reales están en
1106/1174/1268—; tras P9.4 la cita es `:1071`, `:1134`, `:1141` y sigue sin apuntar
a la frase. Decidir *qué* debe citar cada número es edición de contenido.

**Verificación.** `bash verification/audit-gate.sh` da **8 PASS / 3 FAIL** tanto
antes como después de remapear: G4, G5 y G6 —las tres guardas que leen el registro y
los dos documentos— pasan con los ficheros reescritos, y G9 (`pdflatex` limpio,
errors=0, Undefined=0) confirma que el paper sigue compilando. Los tres FAIL
(G2 `EXIT 0 = 35/36`, G10 manifiesto de 35 outputs, G11 `fase0_anchor`:
`output_manifest.sha256` discrepa) son **pre-existentes** del lote de `M-05`, no de
este remap: se reproducen idénticos con los documentos revertidos a HEAD
(`git stash push -- docs/audit docs/architecture/implementation-plan.md`).

**Nota de disciplina.** Este recibo no se remapea (§R-4.1) y P9.4 no toca `main.tex`:
los números de §R-3.1 y §R-4 siguen siendo los que fijó cada sello. El commit de P9.4
debe preservar los nueve documentos tal como quedaron, y el re-anclaje de P9.5 es el
que sella el conjunto.

**Anexo — inventario nominal de las 98 citas muertas.** Formato `L<línea del
documento>:<número citado>`; todos los números citan `main.tex`, y la lista se
re-deriva con `awk -F'\t' '$6!="ok"' ~/p9/p9_table_final.tsv`. Un muerto no es
necesariamente un error: el propio plan documenta en P9.1 que `:837` y `:805` están
en blanco hoy. **Casi todos son ≤1029, o sea identidad pura: ya estaban muertos en
HEAD**; los únicos desplazados son `L1726:1305`, `L684:1090`, `L774:1066` y
`L126:1305`.

- `content-audit-pending.md` (38): L45:837, L69:805, L77:469, L96:469, L150:469,
  L183:176-188, L245:286, L246:1071, L279:286, L281:1071, L355:231-233,
  L391:231-233, L555:665, L651:325, L651:445, L651:456, L661:463-464, L681:325,
  L681:445, L684:1090, L694:803, L702:469, L708:469, L716:279-286, L717:1071,
  L751:286, L753:1071, L765:1063, L772:1063, L774:1066, L1165:81, L1187:42,
  L1346:727, L1385:116, L1409:42, L1410:75, L1537:460, L1537:535.
- `implementation-plan.md` (8): L539:526, L1726:1305, L1739:70, L2688:974-980,
  L2689:114-116, L2691:229, L2839:837, L2839:805.
- `threshold_quantization.py` (10): L8:445, L10:805, L19:325, L21:463-464, L25:526,
  L41:463-464, L47:526, L48:526, L67:805, L97:325.
- `eje-iii-counters-report.md` (6): L42:42, L43:42, L44:72, L45:75, L46:81, L47:116.
- `eje-v-integrated-read-report.md` (6): L43:42, L43:75, L89:77, L104:206,
  L126:1305, L142:176.
- `informe local de metodología.md` (4): L94:803, L146:803, L171:619, L182:621.
- `contexto local.md` (3): L38:768, L158:768, L255:768.
- `eje-ii-consistency-report.md` (2): L103:641, L137:564.
- `eje-vi-style-report.md` (2): L168:768, L171:768.
- `eje-iv-reproduction-report.md` (1): L661:727. `claim-registry.csv` (1): L10:286.
- **Solo informados, no reescritos** (17; los 10 de `threshold_quantization.py` van
  arriba): `triage-external-review` 13 (L156:764, L462:953-1000, L995:166-169,
  L997:187-190, L999:837, L999:837, L999:805, L999:805, L1070:879-901,
  L1070:1231-1258, L1165:837, L1165:805, L1259:187-190);
  `attacker_profit_analytical.py` 2 (L7:975-979, L80:975-979); los dos outputs
  sellados de `threshold_quantization` 2 (`baseline_verified/…output.txt` L7:325 y
  `zk/results/…output.txt` L7:325). `bloque-b-report.md` no tiene ninguna.

Suma: 81 + 17 = 98.

### R-5.1 — Cierre del re-anclaje (P9.5, 2026-10-17)

El cuerpo de §R-5 selló la **re-derivación de punteros** de P9.4; este cierre sella el
**árbol** en el que esos punteros viven. El ancla vigente describía el `main.tex` de
`fb5cae97` (1566 líneas); P9.1, P9.2 y F-022 lo llevaron a `b2085341` (1578 líneas,
21 inserciones y 9 borrados) sin re-anclar, de modo que `fase0_anchor.sh --check` y las
guardas G2, G10 y G11 llevaban en **FAIL** desde el lote `M-05` (8 PASS / 3 FAIL).
P9.5 regenera la evidencia con el pipeline completo —36 scripts, `m05_attack_model.py`
incluido— y re-sella.

| artefacto | antes (HEAD `607f9b9`) | después (árbol sellado) |
|---|---|---|
| `docs/paper/main.tex` | `fb5cae97…` (1566 líneas) | `b2085341…` (1578 líneas) |
| `output_manifest.sha256` | 35 pares | **36 pares** |
| `fase1_determinism_evidence.txt` | 35 líneas `EXIT 0` | **36 líneas** |
| `baseline_verified/manifest.txt` | 36 filas | 36 filas (regeneradas) |
| `anchor_root.sha256` | `5d6002ba…` | `459be332…` |
| `anchor_root.sha256.ots` | sellaba `5d6002ba…` | sella `459be332…` |

**Corrida.** `bash verification/run_all.sh`: 36 scripts, 36 códigos de salida cero, 0
`MISSING`, 5 340 s de cómputo acumulado. Los 35 outputs preexistentes salen
**byte-idénticos** a los de HEAD —`git status` no marca ninguno; el único fichero nuevo
es `m05_attack_model_output.txt`—, lo que confirma el determinismo que §R-3.1 declaró
con `cmp -s`. La máquina estaba cargada (load ~12 sobre 6 núcleos): los scripts con BLAS
multihilo tardaron hasta 13× más (`calibration_heavy_tail` 873 s frente a 66,4;
`recalibrate_top` 820 s frente a 62,9) sin que cambiara un byte del resultado, mientras
que los monohilo conservaron su tiempo base (`heavy_tail_n5000` 945,7 s frente a 920;
`heavy_tail_scaled_clique` 500,5 s frente a 499). La corrida se partió en dos tramos por
un corte de suministro y se retomó con `--resume`: las 27 filas ya cerradas se
conservaron y solo se re-ejecutaron las 9 restantes; el `heavy_tail_n5000` interrumpido
se rehízo entero, sin heredar su salida parcial.

**Gate.** `bash verification/audit-gate.sh`: **PASS=11 FAIL=0 SKIP=0**. Las tres guardas
cierran por su causa, no por relajación: G2 `EXIT 0 = 36/36`, G10 `manifiesto verifica
(36 outputs; HEAD anclado 607f9b9 -> actual 607f9b9)` y G11 `ancla re-derivada byte a
byte (fase0_anchor.sh --check, exit 0)`. G5 sigue en **21** por diseño: F-022 (21→22) se
difiere a P9.6 junto con P9.3 —el manifiesto de conteos—, porque los literales 21/50
viven dentro de `audit-gate.sh` y subirlos en este mismo commit habría roto G5 mientras
se re-anclaba.

**OTS.** `ots stamp verification/anchor_root.sha256` sella `459be332…` con cuatro
atestaciones **pendientes**: `alice.btc.calendar.opentimestamps.org`,
`bob.btc.calendar.opentimestamps.org`, `btc.calendar.catallaxy.com` y
`finney.calendar.eternitywall.com`. Pendiente significa aún sin confirmación en bloque
Bitcoin: `ots upgrade` la resolverá en unas horas y, hasta entonces, el sello prueba
*cuándo se envió*, no que esté en la cadena. El `.ots` anterior —que sellaba
`5d6002ba…`, el `anchor_root.sha256` de HEAD— queda reemplazado; su copia se conserva
fuera del repo en `~/p9/anchor_root.sha256.ots.antiguo_12oct`. El `.ots` no figura entre
los diez pares de `anchor_root.sha256`, de modo que instalarlo no invalida el ancla.

**Alcance.** P9.5 no edita `main.tex` ni los nueve documentos de P9.4: sus trece sha256
son los mismos antes y después (el `main.tex` del árbol sigue siendo el de ayer, mtime
2026-10-16 12:29). Lo que cambia en `verification/` es exactamente el resultado de
re-ejecutar el pipeline y re-sellar: `manifest.txt`, `output_manifest.txt` (las dos
copias), `output_manifest.sha256`, `audit_manifest.sha256`, `anchor_root.sha256` y su
`.ots`. `fase0_anchor.sh --check` sale con **exit 0**.

### R-6 — Manifiesto de conteos y registro de `M-05` (P9.6a, 2026-10-17)

R-5.1 cerró el re-anclaje de P9.5 dejando una deuda explícita: los conteos que el
gate verifica seguían siendo literales dentro de los ficheros sellados. `audit-gate.sh`
fijaba 21 entradas `F-` y 50 worksheets `C-`; `fase0_anchor.sh:196` imprimía «35
pares» con 36 reales. El triage externo había declarado ambos cambios inseparables
(«La entrada `F-022` y el manifiesto de conteos van juntos, o no van»): añadir `F-022`
sin desacoplar G5 del literal habría dejado el gate en FAIL por diseño. R-6 los
entrega en un solo acto.

| artefacto | antes (`690a151`) | después (este lote) |
|---|---|---|
| entradas `### F-` | 21 | **22** (`F-022`) |
| pares de `anchor_root.sha256` | 10 | **11** (`count_manifest.txt`) |
| G5 / G6 | literales `21` / `50` | claves `F-log` / `C-log` selladas |
| G2 (esperado) | filas del manifiesto de la corrida | clave `scripts` + contraste con el README |
| `fase0_anchor.sh --check` | «(35 pares)» tecleado | «(36 pares)» derivado |
| `anchor_root.sha256` | `459be332…` | `559af48c…` |
| `anchor_root.sha256.ots` | sella `459be332…` | sella `559af48c…` |

**`F-022` registra `M-05`, no una corrección de conteos.** La entrada documenta la
medición que el triage declaró necesaria (A-18/A-21): la deterción
`q > G/(G+L)` evaluada sobre la latencia de detección `k` en épocas, con
`G(k, ω) = k·ω·ΔS` y `L = S_f*(r_fraud) + n·κ`, en lugar de los escalares de la
hoja de cálculo (`V_fraud = 1.0`, `S_slash = 10.0`), que no son cantidades del
protocolo. `m05_attack_model.py` (semilla 42, 10 000 réplicas) da, para el tipo de
peor caso (`ω = 0.10`), `q > 0.0625` a una época, `0.25` a cinco y `0.375` a las
nueve que admite la frescura (`γ·k < 1`), con un punto de ruptura
`k_be(q = 0.10, ω = 0.01) = 16.67` más allá de esa ventana: para el tipo de bajo
capital con detección lenta la cota es vacua. El paper ya cita el script en §7.5 y
§7.8 (ventana declarada, no impuesta on-chain, DEC-3); lo que faltaba era su
registro en `numerical-verification.md`. La entrada ocupa el hueco 22 que el propio
`--check` reclamaba.

**El manifiesto.** `verification/count_manifest.txt` declara tres pares
clave-valor —`F-log 22`, `C-log 50`, `scripts 36`— con el formato documentado en
cabecera y sin fecha, de modo que es determinista byte a byte. `fase0_anchor.sh` lo
hashea como **11.º par** del root (orden fijo: 3 del ancla + 4 del verificador +
3 inputs estables + el manifiesto). `audit-gate.sh` lo lee con `cman()` y compara
contra la re-derivación: G5 y G6 contra `grep -c '^### [FC]-'`, G2 contra las líneas
`EXIT 0` de la evidencia **y** contra el número de comandos `python3` del README, de
forma que manifiesto y catálogo no pueden separarse. Una clave ausente o un valor
desfasado es FAIL explícito con ambos números; el manifiesto de la corrida conserva
su comprobación de 0 `MISSING`. Cambiar un conteo exige ahora editar un fichero
sellado, que mueve el root y obliga a re-anclar: la misma disciplina que el resto.

Las tres rutas de fallo se probaron por mutación temporal y se restauró el fichero
byte-idéntico: `F-log 22→21` → `G5 FAIL F- entries = 22 (manifiesto: 21)`; clave
`scripts` borrada → `G2 FAIL count_manifest sin clave 'scripts'`; `scripts 36→37` →
`G2 FAIL scripts en README = 36 != manifiesto = 37`.

**La línea 196.** `fase0_anchor.sh` deriva el número de pares del fichero regenerado
(`wc -l` sobre el `output_manifest.sha256` del directorio temporal que acaba de
compararse), así que el mensaje no puede volver a desfasarse. Sus comentarios y los
del gate se actualizan a 11 pares; el texto «10 ficheros» desaparece de los ficheros
sellados.

**Gate y determinismo.** `bash verification/audit-gate.sh` → **PASS=11 FAIL=0
SKIP=0**, con `G2 EXIT 0 = 36/36 scripts (manifiesto)`, `G5 F- entries = 22
(manifiesto: 22)`, `G6 C- worksheets = 50 (manifiesto: 50)` y `G10 ... HEAD anclado
690a151 -> actual 690a151`; `bash verification/fase0_anchor.sh --check` → exit 0,
`36 pares` y `11 pares` derivados.

**OTS.** `ots stamp` sella `559af48c…` con cuatro atestaciones pendientes (alice,
bob, catallaxy, finney). El `.ots` que sellaba `459be332…` —con dos transacciones
Bitcoin en curso, `16489786…` (alice) y `43aa805c…` (catallaxy)— queda reemplazado
en el árbol pero se conserva en el commit `690a151` y fuera del repo en
`~/p9/anchor_root.sha256.ots.459be332_pre_R6`. Ningún `.ots` figura entre los 11
pares: instalarlo no invalida el ancla. `ots upgrade` se repetirá en P9.6b hasta
obtener atestación de bloque.

**Alcance.** Sellados tocados: `audit-gate.sh` (par 4), `fase0_anchor.sh` (par 5),
`numerical-verification.md` (par 9) y `count_manifest.txt` (par 11, nuevo), más
`anchor_root.sha256` y su `.ots`. No sellados: este recibo y
`implementation-plan.md`. `main.tex` (`b2085341…`, 1578 líneas),
`content-audit-pending.md` y `claim-registry.csv` quedan intactos.

**Rojo esperado antes de R-7.** Fase 4 (texto de `main.tex`) y `M9a/b/c`
(`integrations/`) tocan ficheros sellados sin regenerar los manifiestos, de modo
que `G10` y `G11` —y con ellos el resumen del gate— estarán en **FAIL** durante
todo ese tramo. Es el estado previsto por la decisión O1 (una sola re-ancla para
Fase 4 + M9, en lugar de tres intermedias), no una regresión: no se corrige, no se
regeneran manifiestos y no se commitea un ancla parcial. El único criterio de
salida es **R-7** con `PASS=11 FAIL=0 SKIP=0` y `fase0_anchor.sh --check` exit 0
sobre el lote cerrado.


### R-7 — Cierre de Fase 4 (texto del paper) y M9a/b/c: re-anclaje único (2026-10-17)

**Qué cierra.** El tramo que el recibo de R-6 declaró en rojo esperado: el texto de Fase 4
en `main.tex` y la verificación de `M9a/b/c` en `integrations/`. Una sola re-ancla para
ambos, conforme a la decisión O1. `M9a/b/c` no aporta cambios de fichero —sus contratos ya
estaban commiteados y `git status` no los lista—, así que el lote sellado que se mueve es el
texto del paper.

**El pre-compromiso.** `ab8f268` (`docs/audit/fase4-decisions.md`) firmó DEC-1…DEC-5 antes
de tocar una línea. La verificación DEC↔código se hizo contra `AVIPRegistry.sol`,
`AVIPStakeVault.sol` y `AVIPValidatorManager.sol`: las cinco decisiones describen el código
entregado. DEC-4 se resolvió como falsa alarma: `slash(address,bytes32)` no lleva importe
porque el importe *es* el stake completo (`amount = _stakes[validator]`, `_stakes = 0`).

**Los siete cambios (ocho líneas), todos de redacción.** (i) `:76` — cae «financial stake and
reputation are partial substitutes in the cost of admission»; la regla ahora dice que la
reputación *rebaja el stake que la admisión exige*, que es lo que DEC-5 firma (un crédito,
no colateral apropiable). (ii) `:280` — `$C_R(r)$` deja de llamarse «reputational collateral»
y pasa a «reputation-weighted access cost». (iii) `:769` y (iv) `:774` — «reputational
collateral destruction» → «the decay of reputation». (v) `:817` — la definición de `$C_R$` en
la ecuación de admisión, mismo término. (vi) `:1037` — `$L = S_f^*$` → `at least $S_f^*$`,
porque `slash` toma el stake entero que el registro nombra. (vii) `:1076` — `$C_R(0)$` en
génesis, mismo término.

**El cambio delicado, `:1333`.** La limitación de DEC-3 estaba infravalorada: v1 no tiene
*ninguna* salida voluntaria, de modo que `$L \to 0$` no es un riesgo lento sino inalcanzable.
Se comprobó antes de escribir: `grep -nE 'exit|unstake|withdraw|release'` sobre
`AVIPValidatorManager.sol` devuelve **cero** coincidencias, y en `AVIPStakeVault.sol` solo
aparece `withdraw`, capado por `withdrawable = escrowed - ceil(stakeOf)` mientras el validador
está admitido (el propio contrato lo documenta: «no cooldown and no exit queue: leaving the
set is the manager's business»). El texto nuevo afirma exactamente eso: la premisa del modelo
se cumple *por construcción* —no hay salida y el único camino fuera del conjunto admitido es
el slash—, y lo que falta no es el escrow sino la ordenación: un unbonding delay y una
challenge window on-chain son trabajo posterior, y una salida futura tendría que secuenciarse
contra la adjudicación antes de poder leer~\eqref{eq:deterrence} como cobertura.

**Evidencia de texto.** `grep -c 'partial substitutes'` = 0 y `grep -c 'reputational
collateral'` = 0. `main.tex` sigue en 1578 líneas, el resumen conserva «twenty-two claims»
(G5) y no entra ninguna tabla, figura ni ecuación nuevos (G8 = 0 mezclas Estimate/Verified).
`pdflatex` ×2: `errors=0`, `Undefined=0`, PDF de 554 688 bytes.

**Evidencia de código.** `forge test --offline` en `integrations/avalanche`: 9 suites,
**262 tests passed, 0 failed, 0 skipped**.

**Evidencia de ancla.** `run_all.sh`: 36/36 scripts con `EXIT 0`; los 36 outputs son
byte-idénticos a los del ancla anterior (`git diff` de `baseline_verified/` vacío salvo
`manifest.txt`, que solo cambia la columna `runtime_s` y no figura en la lista cerrada).
`fase0_anchor.sh`: 36 outputs, sello UTC `2026-10-18T00:04:17Z`, HEAD anclado `ab8f268`;
root nuevo `943dc96a…` (el anterior era `559af48c…`), con los 11 pares y `main.tex` movido de
`b2085341…` a `24132371…` como único par distinto. `fase0_anchor.sh --check` → exit 0
(`36 pares` y `11 pares` idénticos byte a byte). `audit-gate.sh` → **PASS=11 FAIL=0 SKIP=0**,
con `G10 ... HEAD anclado ab8f268 -> actual ab8f268` y `G11 ... exit 0`: los dos rojos
declarados en R-6 quedan cerrados.

**OTS.** `ots stamp` sella `943dc96a…` con tres atestaciones pendientes (alice, bob,
catallaxy); el cuarto calendario enviado (Eternity Wall) aún no había devuelto atestación en
esta corrida. El `.ots` que sellaba `559af48c…` se conserva en `727fc1a` y fuera del
repo en `~/p9/anchor_root.sha256.ots.559af48c_pre_R7`. Ningún `.ots` figura entre los 11
pares. `ots upgrade` se repetirá hasta obtener atestación de bloque.

**Alcance.** Sellados tocados: `main.tex` (par 1), `anchor_root.sha256` (derivado) y su
`.ots`. `output_manifest.sha256` no cambia; `audit_manifest.sha256` cambia solo en el sello
UTC y el HEAD. No sellados: este recibo, `baseline_verified/manifest.txt` (registro de la
corrida) e `implementation-plan.md`.

### R-8 — Gas del deploy de Fuji en el paper (P10): re-anclaje (2026-10-18)

**Qué cierra.** LOT 1 / P10: el gas de las cinco creaciones del deploy de Fuji
(chain 43113) entra en el paper como medición reproducible offline. No toca
contratos, ni F-022, ni el registro de claims.

**La medición.** `verification/fuji/read_fuji_gas.py` lee los tres broadcast JSON
pineados (`token.json`, `sink.json`, `phase1.json`), empareja transacción y
recibo por `transactionHash`, exige `chain == 43113` y `status == 0x1`, y deriva
gas y coste con `Decimal`; no consulta ningún RPC. La salida son las cinco filas,
el `TOTAL`, `chain_id=43113` y `block_range=59670678-59670735`. El total es
7.787.000 gas y 1.24592e-9 AVAX a 160 nAVAX; el `1.2459552e-09` del ejemplo del
encargo no sale de esa aritmética y no se usó. La tabla `tab:fuji-gas` de
`main.tex` redondea esas cifras y se insertó antes de `\subsection{Estimates and
Their Provenance}` (la numeración actual es §4.6; el encargo la llamaba §6).
§9.4 *Deferred Benchmarks* remite a la tabla.

**Evidencia de determinismo.** `run_all.sh` → 37/37 `EXIT 0`, 0 `MISSING`; los
36 outputs anteriores son byte-idénticos (solo cambia `manifest.txt` por los
runtimes y la fila nueva, y `output_manifest.txt` +1). `read_fuji_gas_output.txt`
(anclado) y `baseline_verified/fuji_gas_output.txt` (copia de conveniencia, no
anclada) son byte-idénticos. `pdflatex` ×2: `errors=0`, `Undefined=0`, PDF de
38 páginas.

**El ancla.** `fase0_anchor.sh`: 37 outputs, sello UTC `2026-10-19T02:47:07Z`,
HEAD `d46349c`; root nuevo `6715786f…` (el anterior era `943dc96a…`), con los
11 pares; `main.tex` pasa de `24132371…` a `32fc7738…`, y también cambian
`count_manifest.txt` (36→37) y `run_all.sh`.
`audit-gate.sh` → **PASS=11 FAIL=0 SKIP=0**, con `G2 EXIT 0 = 37/37 scripts
(manifiesto)`, `G10 ... HEAD anclado d46349c -> actual d46349c` y `G11 ... exit
0`; `fase0_anchor.sh --check` → exit 0 (37 pares y 11 pares idénticos).

**OTS.** `ots stamp` sella `6715786f…` con cuatro atestaciones pendientes
(alice, bob, catallaxy, finney). La versión instalada (0.7.2) no acepta `-o`:
escribe `verification/anchor_root.sha256.ots` por defecto, que es la ruta
requerida. El `.ots` anterior (que sellaba `943dc96a…`) se conserva fuera del
repo en `~/p9/anchor_root.sha256.ots.943dc96a_pre_R8`. Ningún `.ots` figura entre
los 11 pares.

**Alcance.** Sellados tocados: `main.tex` (par 1), `count_manifest.txt` (par 11),
`run_all.sh` (par 6), `anchor_root.sha256` (derivado) y su `.ots`; además
`output_manifest.sha256`/`audit_manifest.sha256` (derivados),
`verification/output_manifest.txt` y `baseline_verified/` (registro de corrida).
No sellados: este recibo, `README.md`, `verification/README.md`,
`fase1_determinism_evidence.txt` y `fuji_gas_output.txt`. F-022 no tocado.

### R-9 — Block time de Fuji C-Chain en el paper y F-022 (P10b): re-anclaje (2026-10-18)

**Qué cierra.** LOT 2 / P10b: el block time de Fuji C-Chain entra en el paper
como medición reproducible offline y se reescribe F-022
(`docs/audit/numerical-verification.md`) para que su conversión de épocas a
tiempo de pared use esa medición. No toca contratos; sí toca el registro de
claims (fila F-022) y la sección §9.4 de `main.tex`.

**La medición.** `verification/fuji/measure_block_time.py` lee el fixture
pineado `verification/fuji/fixtures/block_times_59670000_59670099.json` (100
bloques consecutivos, `59670000`–`59670099`, obtenidos una vez vía Alchemy) y
valida `chain == 43113`, números consecutivos, timestamps no decrecientes y
hashes no vacíos. No consulta ningún RPC en la corrida normal: el fixture es la
fuente canónica offline. Una comprobación puntual de 40 bloques emparejados
contra el RPC público `api.avax-test.network` coincidió en número, timestamp y
hash; no forma parte del pipeline. La corrida mide 99 deltas: mediana 1.0 s,
p95 11.0 s (rango más cercano, *nearest-rank*), mínimo 0.0 s, máximo 28.0 s,
media 2.545 s; distribución `{0:3, 1:53, 2:28, 3:2, 4:6, 5:1, 8:1, 11:1, 13:1,
23:1, 25:1, 28:1}`. El p84 es 2.0 s: el «2.0 s» del encargo no es la mediana.
El p95 de 11.0 s no es el valor interpolado (8.3 s); se usa el rango más
cercano porque es el criterio declarado en el script y en F-022.

**F-022.** Se reescribió con la estructura Claim under test / Test / Verdict /
Empirical anchor / Conclusion / Sample. La fórmula de disuasión es
`q > G/(G+L)` con `G = k·ω·ΔS` (la versión anterior usaba una forma
incorrecta). La medición fija el block time, no la duración de la época: el
mapeo época↔bloque es un parámetro de diseño no fijado on-chain. F-022 declara
`N_b` (bloques por época) y `B` (block time), de modo que `k` épocas abarcan
`k·N_b·B`; con la mediana `B = 1.0 s` y con el p95 `B = 11.0 s` (máximo
observado 28.0 s). La condición de disuasión se evalúa contra los percentiles
altos, no contra la mediana; el ancla fija `B` y su cola, pero no fija `N_b`,
así que por sí sola no convierte `k` épocas a segundos. Los valores de `q_min`
no cambian: el block time sólo pone escala temporal a `k`. La latencia de
Teleporter queda diferida a §9.4 y no se mezcla con esta medición. §9.4 de
`main.tex` incorpora las mismas cifras (mediana 1.0 s, p95 11.0 s, mínimo
0.0 s, máximo 28.0 s), declara el mapeo época↔bloque como parámetro de diseño y
usa la cola alta (p95/máximo) como escala conservadora, no la mediana; no
presenta la medición como benchmark del protocolo.

**Evidencia de determinismo.** La corrida ejecutó los 38 scripts:
`38/38 EXIT 0`, 0 `MISSING`; la finalización de la lista de salida se completó
con `run_all.sh --resume` (38/38 ya completos, exit 0) y
`verification/output_manifest.txt` quedó con 38 rutas. Los 37 outputs
anteriores son byte-idénticos a `384008a` (sólo cambian `manifest.txt` por los
runtimes y la fila nueva, `output_manifest.txt` +1 y aparece el output 38).
`measure_block_time_output.txt` (anclado) y
`baseline_verified/fuji_block_time_output.txt` (copia de conveniencia, no
anclada) son byte-idénticos. `pdflatex` ×2: `errors=0`, `Undefined=0`.

**El ancla.** `fase0_anchor.sh`: 38 outputs, sello UTC
`2026-10-19T03:53:22Z`, HEAD `384008a`; root nuevo `e5c3333c…` (el anterior
era `6715786f…`; el intermedio de la corrección P2/P3 fue `b01899db…`), con
los 11 pares. `main.tex` pasa de `32fc7738…` a `e451bd1e…`;
`numerical-verification.md` pasa de `4d484691…` a `3d35456e…`,
`count_manifest.txt` en `460f2f69…` y `run_all.sh` en `0e6b5117…`. `audit-gate.sh` → **PASS=11
FAIL=0 SKIP=0**, con `G2 EXIT 0 = 38/38 scripts (manifiesto)`, `G10 ... HEAD
anclado 384008a -> actual 384008a` y `G11 ... exit 0`; `fase0_anchor.sh
--check` → exit 0 (38 pares y 11 pares idénticos).

**OTS.** `ots stamp` sella `e5c3333c…` con cuatro atestaciones pendientes
(alice, bob, catallaxy, finney). La versión instalada (0.7.2) no acepta `-o`:
escribe `verification/anchor_root.sha256.ots` por defecto, que es la ruta
requerida. El `.ots` anterior (que sellaba `6715786f…`) se conserva fuera del
repo en `~/p9/anchor_root.sha256.ots.6715786f_pre_R9`; los intermedios
`8b5d8dd7…` (ordinal del *Sample* de F-022) y `b01899db…` (corrección P2/P3)
en `~/p9/anchor_root.sha256.ots.8b5d8dd7_pre_R9_fix` y
`~/p9/anchor_root.sha256.ots.b01899db_pre_P3_fix`, respectivamente. El root
intermedio se conserva en `~/p9/anchor_root.sha256.b01899db_pre_P3_fix`.
Ningún `.ots` figura entre los 11 pares.

**Alcance.** Sellados tocados: `main.tex` (par 1), `output_manifest.txt`
(par 2), `output_manifest.sha256` (par 3), `run_all.sh` (par 6),
`numerical-verification.md` (par 9) y `count_manifest.txt` (par 11); además
`anchor_root.sha256` (derivado) y su `.ots`, y `audit_manifest.sha256`
(derivado). `baseline_verified/` cambia como registro de corrida (manifiesto,
lista de salida y output 38). No sellados: este recibo,
`verification/README.md`, `fase1_determinism_evidence.txt`,
`fuji_block_time_output.txt`, el script nuevo y el fixture.

### R-10 — Once puntos del reviewer externo (N-3, N-7…N-15, M9): re-anclaje (2026-10-18)

**Qué cierra.** El lote de once puntos de revisión externa: `N-3`, `N-7`,
`N-8`, `N-9`, `N-10`, `N-11`, `N-12`, `N-13`, `N-14`, `N-15` y `M9`. No toca
contratos ni el registro de claims. Los cambios viven en `docs/paper/main.tex`
(diez puntos), en `docs/audit/content-audit-pending.md` (`N-7`, fichero sellado)
y en `docs/audit/numerical-verification.md` (`N-3`, fila F-022, fichero sellado).

**Disposición por punto.**

- **`N-3` — eje temporal.** §9.2 declara que `N_b` (bloques por época) es un
  parámetro de despliegue y no está fijado on-chain; la conversión es
  `k·N_b·B_blk`, con `B_blk` el block time (distinto del bounty `B`). §10.2
  repite la declaración como limitación. La fila nueva de `tab:sec9-summary`
  («Epoch block count `N_b` is a deployment parameter», *Declared*) apunta a
  §9.2. F-022 de `numerical-verification.md` deja de decir «epoch-to-block
  mapping remains a design parameter» y declara `N_b` como parámetro de
  despliegue, con la fórmula y las cotas medidas (mediana `1.0 s`, p95
  `11.0 s`, máximo `28.0 s`); la entrada es el anclaje numérico de la fórmula,
  no una duración de época.
- **`N-7` — referencias colgantes en fichero sellado.** En
  `content-audit-pending.md`, C-01 apunta ahora a `main.tex:896-900`
  (`eq:f0-value`); C-11 apunta a `main.tex:465` (`Theta_r`) y
  `main.tex:866` (`S_{\min}`). C-01 usa `S_f^*(T) = max{S_min, Theta - C_R(T)}`
  y el «Next step» de C-01 usa `S_min`; la historia del nombre queda en
  C-11/C-19/C-21, donde se documenta el renombrado. La ubicación de C-11 se corrigió
  también (`main.tex:449/815` → `465/866`), que era otra referencia actual
  obsoleta. `grep -n 'VaR_tech' docs/paper/main.tex` = 0.
- **`N-8` — posicionamiento.** §1.3 añade un párrafo *Positioning*: EigenTrust
  agrega feedback de pares pero no usa la reputación para precio de admisión
  (`kamvar2003`); DPoS y delegación mueven peso de voto transferible, no un
  estado de reputación derivado de eventos de consenso (`larimer2014`,
  `goodman2014`). El párrafo declara además que las capas de identidad y
  delegación que el posicionamiento asume son limitaciones (§10.2).
- **`N-9` — mercado secundario de identidades.** §1.2 declara que
  «non-transferable» califica al estado de reputación, no a la identidad: sin
  una capa de identidad persistente y costosa de recrear, vender la clave de
  firma transferiría el flujo de ingresos. §10.2 registra la limitación y
  excluye del modelo un mercado secundario de identidades o claves.
- **`N-10` — break-even criptográfico.** §9.3 añade la ecuación
  `g^* = (ΔS_med / G)·10^18` wei por gas, con `ΔS_med = 0.2236` unidades de
  stake (`Θ = 1.0` → `S_f^* = 0.7764` en la mediana). A `G = 206.000` gas,
  `g^* = 1.085×10^12` wei (1,085 gwei); a `G = 250.000`, `8.944×10^11` wei
  (894 gwei). A los 160 wei de los recibos de Fuji, la verificación cuesta
  `3.30×10^-11` AVAX (206k) y `4.00×10^-11` AVAX (250k), casi diez órdenes de
  magnitud por debajo del break-even. La fila «Break-even gas price at median
  stake reduction» entra en `tab:sec9-summary` como *Analytical*.
- **`N-11` — umbral 0.05.** §8.2 declara la correlación actividad–reputación
  (0.76 frente a 0.08–0.11) como criterio de selección del modelo, y §8.7
  elimina el umbral `R_std ≥ 0.05`: el barrido fija el punto de operación
  `δ/g = 1.5`, no selecciona el modelo, y `R_std` se reporta como sensibilidad,
  no como pass/fail. §10.2 usa la misma redacción. Se retira `cong2021` de la
  bibliografía al quedar sin cita.
- **`N-12` — espacio de tipos.** §6.7 acota la tautología de IC al reporte de
  `T`: no cubre información privada sobre *timing* de entrada, rotación de
  claves o agresión de canales. La fila de `tab:sec6-summary` pasa a «IC is
  tautological in `T`; not in entry timing» y §6.2 recibe el label
  `subsec:verified` para que la remisión resuelva.
- **`N-13` — estimador de rango.** §3.3 declara que no se fija estimador para
  el caso ruidoso: `(4,3,3)` es un parámetro de diseño y el barrido de
  `tab:tensor-rank` es una comprobación de sensibilidad, no una regla de
  selección; no se aplica criterio de energía, scree ni análisis paralelo.
- **`N-14` — recursión SNARK.** §4.4 fija el framework de la configuración de
  referencia: recursión Groth16 sobre BN254, con Groth16 como prueba interna.
  Halo (`bowe2019`), ciclos de curvas (`bensasson2014cycles`) y folding
  (`kothapalli2022`) quedan citados como alternativas no medidas. Se elimina la
  frase que decía que el framework «is not fixed in this paper», que era el
  defecto señalado; el coste de ~250k gas y el rango de proving time quedan
  condicionados a esa elección y siguen sin verificar.
- **`N-15` — tabla del equilibrio vs free-riding.** §7.4 explica que la columna
  de verifier profit reparte el pool entre los `n^*` auditores y supone que
  todos auditan; el free-riding no está modelado, de modo que la columna es
  condicional a participación plena, no una predicción de equilibrio. La
  cabecera pasa a «Verifier profit (per auditor)», el caption y §10.2 repiten
  la salvedad, y el `+0.20` queda explicado como residuo Monte Carlo
  (`(D_obs - D_theory)·B/n^*`), no como ausencia de dilución.
- **`M9` — lote de contratos.** §10.2 declara que M9a–M9c (autoridad del
  registry, slash del stake completo y recargo de eyección) están implementados
  y pasan la suite offline, pero el deploy de Fuji se hizo con
  `verifier = address(0)`, de modo que `verifyThreshold` revierte
  `VerifierNotSet` hasta instalar un verificador real. El ejercicio on-chain
  completo de admisión, slash y eyección queda declarado como trabajo de
  Fase 2; la evidencia de la lógica contractual en este paper es la suite
  offline.

**Evidencia textual.** `main.tex` pasa de 1.599 a 1.626 líneas (+27) y de 38
a 40 páginas. `grep -c 'twenty-two' main.tex` = 1 (G5); no hay ninguna mezcla
`Estimate…Verified` (G8); `pdflatex` termina con `errors=0`, `Undefined=0` y
cero warnings. Las remisiones nuevas resuelven: `subsec:verified`,
`subsec:stability` y `eq:gas-breakeven`. `\fref` se usa igual que en el resto
del paper y `\spath` sigue definido.

**Pruebas.** `verification/run_all.sh --resume` → **38/38 scripts, exit 0**,
`DRIFT=0` (G2/G3). `verification/audit-gate.sh` → **PASS=11 FAIL=0 SKIP=0**,
con `G4 claims Orphan/sin clase = 0 (27 filas)`, `G5 F-entries = 22`,
`G6 C-worksheets = 50`, `G7 eip_cost_check exit 0`, `G9 pdflatex limpio`,
`G10 HEAD anclado f00cad2 -> actual f00cad2` y `G11 ancla re-derivada byte a
byte (exit 0)`.

**Anclaje.** `fase0_anchor.sh` re-deriva los 38 outputs y los 11 pares;
sello UTC `2026-10-19T05:07:58Z`, HEAD
`f00cad206e8a37e59aec6a334b3a6e492a2b98ce` (el commit de R-9). Raíz anterior
`e5c3333c095532c1c8a90b9abd3481b66f63e46221ad8b4d833d39b98a15a139`; raíz
nueva `a6a9ef327c533948312715cc10bf212400348343e0acfbb132c3806caf578185`.
La primera pasada de este lote (05:04:44Z) dio `2190713d…`, pero una corrección
de notación en `numerical-verification.md` (`k·N_b·B` → `k·N_b·B_blk`, para no
confundir el block time con el bounty `B`) obligó a re-anclar; `2190713d…` es
un root intermedio, no el ancla del lote.

Pares que cambian (tres de once):

- `docs/paper/main.tex`: `e451bd1e…` → `02ba24ad50ada07745c01dc83ba450db1fba3ca6ab976040ddf4b46d5b83bdb0`.
- `docs/audit/numerical-verification.md`: `3d35456e…` → `bfd686df9f27f331904616bb80ae429b6114cf77ceefd308c44fcc55dcdb1f9d`.
- `docs/audit/content-audit-pending.md`: `1d601d8f…` → `3be8701c3b86d3067526ec1166e117cf154b28c18419e73a6df99c965865c970`.

No cambian: `output_manifest.txt` (`492f3e4e…`), `output_manifest.sha256`
(`c97f1344…`), `audit-gate.sh` (`612a4c5f…`), `fase0_anchor.sh` (`205130ab…`),
`run_all.sh` (`0e6b5117…`), el workflow (`8c904a15…`), `claim-registry.csv`
(`7ecf17d4…`) ni `count_manifest.txt` (`460f2f69…`). `audit_manifest.sha256`
pasa de `55d38753…` a `871cbc5a…` por el sello UTC y los dos pares derivados.
`fase0_anchor.sh --check` → exit 0, con `output_manifest.sha256` idéntico byte a
byte (38 pares), `audit_manifest.sha256` con pares idénticos, HEAD igual al
actual y `anchor_root.sha256` idéntico byte a byte (11 pares).

**OTS.** `ots stamp` sobre la raíz nueva (`a6a9ef32…`) devuelve cuatro
atestaciones pendientes: alice, bob, catallaxy y finney. El `.ots` no contiene
atestación Bitcoin todavía (pendiente de confirmación). La versión 0.7.2 no
acepta `-o` y falla si el `.ots` existe, así que el `.ots` anterior (que sellaba
`e5c3333c…`) se conserva en
`~/p9/anchor_root.sha256.ots.e5c3333c_pre_R10`, y el intermedio de `2190713d…`
en `~/p9/anchor_root.sha256.ots.2190713d_pre_R10b`, antes de sellar. Ningún
`.ots` figura entre los 11 pares.

**Alcance.** Sellados tocados: `main.tex` (par 1), `numerical-verification.md`
(par 9) y `content-audit-pending.md` (par 10); además `anchor_root.sha256`
(derivado) y su `.ots`, y `audit_manifest.sha256` (derivado). No sellados: este
recibo, `verification/README.md`, `fase1_determinism_evidence.txt`,
`fuji_block_time_output.txt` y cualquier fixture. `baseline_verified/` no
cambia porque los 38 outputs no cambian.

**Estado.** Lote cerrado y anclado, pendiente de commit. El commit de R-10 será
descendiente de `f00cad2`; G10 lo acepta por la regla D7-b (ancestro del HEAD
anclado). No se modifican contratos ni el registro de claims.

**Revisión R-10a (2026-10-19).** Cierra los dos bloqueos del preflight de R-10
y sustituye el ancla de R-10; el resto del recibo se conserva como historia
del lote.

- **N-10 (horizonte explícito).** `eq:gas-breakeven` pasa a
  `g^* = k·ω·ΔS_med/G × 10^18`, con `k = 10` épocas, `ω = 0.10` (extremo
  superior del soporte de coste de capital) y una sola verificación Groth16
  pagada por admisión. Los valores no cambian: 1.085 gwei a 206k gas y
  894 gwei a 250k, porque `k·ω = 1`. La frase de coste se corrige a
  «almost ten orders of magnitude»: 160 wei/gas frente a 1.085×10^12 wei/gas
  son 6,78×10^9 (9,83 órdenes), no cinco.
- **`cong2021` restaurada.** Se reinserta el `\bibitem` y se cita en §8.2 en
  la frase de correlación; el paper queda con 21 `\bibitem` y ninguna cita
  huérfana. No hay bajas no solicitadas.
- **Evidencia.** `main.tex` 1.626 → 1.627 líneas, 40 páginas, `pdflatex`
  errors=0/Undefined=0. `run_all.sh` 38/38 exit 0; `audit-gate.sh`
  PASS=11 FAIL=0 SKIP=0; `fase0_anchor.sh --check` exit 0.
- **Pares.** `main.tex` `02ba24ad…` →
  `94e42b8261c5c718035b452027cddd606f0503b9e4ee128338840bd60f8a9d45`;
  `audit_manifest.sha256` `871cbc5a…` →
  `814a73f08c63764b62b4514df41b1998a0524770b7e51ce8b59f7d89852caa42`.
  `numerical-verification.md` y `content-audit-pending.md` conservan sus
  hashes de R-10 (`bfd686df…`, `3be8701c…`); `output_manifest.*` no cambia.
  El diff sigue tocando 7 ficheros.
- **Ancla.** Sello UTC `2026-10-19T16:18:59Z`, HEAD `f00cad2`. Raíz anterior
  `a6a9ef32…`; raíz nueva
  `3138d321bdc048614651b3aa4187d106262a8a8c0055bfa7ed4792b1d088e815`.
  El `.ots` anterior se conserva en
  `~/p9/anchor_root.sha256.ots.a6a9ef32_pre_R10a` (y la raíz en
  `~/p9/anchor_root.sha256.a6a9ef32_pre_R10a`). El `.ots` nuevo (980 bytes)
  tiene cuatro atestaciones pendientes (alice, bob, catallaxy, finney), sin
  atestación Bitcoin todavía.
- **Nota de verificación.** El chequeo N-10 con `grep -B2` no alcanza la
  frase de `k = 10`, que está cuatro líneas antes del `\label`; la
  comprobación reproducible es `grep -B5 -A9 'eq:gas-breakeven'` y debe
  encontrar tanto `k = 10` como `\omega = 0.10`.
- **Estado.** R-10a cerrado y anclado, pendiente de commit. El commit será
  descendiente de `f00cad2` (regla D7-b). No se tocan contratos,
  `integrations/` ni el registro de claims.

## R-11 — P0 pre-v0.2.0 y bootstrap de registros locales (2026-10-19)

**Qué cierra.** El lote de consistencia previo a v0.2.0: los contadores del
paper, la tabla de outputs pineados, los overclaims de ZK y de verificación
recursiva, y el bootstrap del sistema de registros locales. No se añaden N-16+ ni se
toca `integrations/`.

**Paper.** `main.tex` queda con `F=22` en los cinco sitios que decían 21
(`:82`, `:1228`, `:1336`, `:1484`, `:1534`) y con F-022 citada explícitamente en
§7.5 y contada en §9.2. `tab:pinned-outputs` pasa de 35 a **38** filas, en el
orden exacto del manifiesto: `m05_attack_model_output.txt` en la posición 12 y
`read_fuji_gas_output.txt` + `measure_block_time_output.txt` al final; el diff
contra `verification/output_manifest.txt` queda vacío. La frase de §9.2 pasa de
«35 scripts» a «38 scripts». Los overclaims se reescriben: el abstract ya no
dice que el ZK está «verified numerically»; §5.2 dice que el proof está
especificado, no desplegado; §9.3 ya no promete «testnet deployment of the
recursive verification»; la tabla de §11 marca el ZK como «Specified (repair
estimated)», no «Verified»; y «ten files» pasa a «eleven files». Las frases
«Every quantitative claim» se sustituyen por «Every claim backed by a script»
en abstract, contribuciones, §9.2, conclusión y apéndice, para no prometer un
script para las filas `Estimate`/`Design`/`Deferred`. En `README.md` la fila de
Bulletproofs queda marcada **Estimate**, y la política de scripts excluye
explícitamente estimaciones, decisiones de diseño y conjeturas.

**Registros locales.** Se añaden `docs/audit/índice local retirado`, `docs/audit/registros locales retirados/`
(README, `_TEMPLATE.md`, commits 6440ac5 through 37e69cf) reconstruidos desde `git log` y este
recibo. La tabla propuesta en el encargo no se usó: confundía `fb5cae97…`
(hash de `main.tex` en commit 6440ac5 (root 5d6002ba…)) con el root `5d6002ba…`, y situaba M9 en commit 204f5d8 (root 5d6002ba…)
cuando M9a/b/c son commit 2eacac1 (root 5d6002ba…)/commit 607f9b9 (root 5d6002ba…). Los ficheros que el encargo daba por existentes
(`verification/anchor-receipts.md`, `docs/audit/session-log.md`) no existen; el
recibo real es este fichero y no se inventa un `session-log.md`.

**Evidencia.** `bash verification/run_all.sh --resume` → 38/38 scripts saltados
por estar ya completos, 0 `MISSING`, y `git diff` vacío en
`verification/output_manifest.txt`, `verification/output_manifest.sha256` y
`verification/baseline_verified/`. No se repitió la corrida completa de ~67 min
porque ningún script cambió; la evidencia sellada sigue certificando 38/38.
`pdflatex` ×2 → 40 páginas, 0 errores, 0 referencias indefinidas, 0 overfull o
underfull; PDF de 569 259 bytes. `bash verification/audit-gate.sh` →
**PASS=11 FAIL=0 SKIP=0**; `bash verification/fase0_anchor.sh --check` →
exit 0 (38 pares y 11 pares idénticos).

**Pares.** `main.tex` `94e42b82…` →
`107217541102518f573f7f842f46f8fb30047328f5f9e3aefe8a44b76efd3a4e`;
`audit_manifest.sha256` `814a73f0…` →
`8b94c47752f2d62cfe9f10da27e423d82cbd960fa23f1edc7c4047e7aff2730f`;
`output_manifest.sha256` no cambia (`c97f1344…`). El PDF congelado es
`docs/paper/releases/diamond-framework-2026-10-19.pdf`, 40 páginas, 569 259
bytes, sha256 `1b5ac7ac844ca3dedf846356ffe2a0f1fb1e04df3c70411e3124069cfbf9e10d`;
no entra en el root (solo los PDFs bajo `releases/` se versionan).

**Ancla.** Sello UTC `2026-10-19T18:12:55Z`, HEAD `b16f561`. Raíz anterior
`3138d321…`; raíz nueva
`d8b63d299568db92c408e1b21c9302de3fb6c02dc6334129cedd7679550d7649`.
El root anterior y su `.ots` se conservan en
`~/p9/anchor_root.sha256.3138d321_pre_R11` y
`~/p9/anchor_root.sha256.ots.3138d321_pre_R11`.

**OTS.** `ots stamp verification/anchor_root.sha256` sella `d8b63d29…` con
cuatro atestaciones **pendientes** (`a.pool.opentimestamps.org`,
`b.pool.opentimestamps.org`, `a.pool.eternitywall.com`,
`ots.btc.catallaxy.com`). El `.ots` nuevo tiene 805 bytes y sha256
`5af120dbdc5ccafa07b40b8a8cbc5a3ef0b138aafa21980f577891c3453c038f`;
no contiene atestación Bitcoin todavía. No se ejecutó `ots upgrade`: la regla
del encargo exige esperar a que las cuatro atestaciones confirmen.

**Alcance.** Sellados tocados: `main.tex` (par 1), `anchor_root.sha256`
(derivado) y su `.ots`; `audit_manifest.sha256` (derivado). No cambian
`output_manifest.*`, `run_all.sh`, `audit-gate.sh`, `fase0_anchor.sh`, el
workflow, el registro de claims, `numerical-verification.md`,
`content-audit-pending.md` ni `count_manifest.txt`. No sellados: `README.md`,
`docs/paper/README.md`, `docs/paper/releases/README.md`,
`docs/architecture/implementation-plan.md`, `docs/audit/traspaso local.md`,
`índice local retirado`, `registros locales retirados/` y este recibo.

**Actas históricas.** No se reescriben los documentos fechados que aún dicen
«21 entries» (`content-audit-pending.md`, `bloque-b-report.md`,
`eje-iii-counters-report.md`, etc.): son actas de su fecha, con cifras caducas
por diseño. La corrección vive en el paper, el README, el traspaso local y este recibo.

**Estado.** R-11 cerrado y anclado, pendiente de commit. El commit será
descendiente de `b16f561` (regla D7-b); no se enmienda `b16f561`. No se tocan
contratos ni `integrations/`.
## R-12 — v0.2.1: correcciones P0/P1 de la revisión externa (2026-10-20)

**Qué cierra.** El release v0.2.0 se detuvo antes de GitHub Release y
Zenodo. La revisión externa de la ronda 3 dejó cinco P0 (ZK paper↔código,
Cost of Attack, equilibrio de auditoría, publicador/slashed y binding
Pedersen/Merkle) y varios P1 numéricos. v0.2.1 aplica el lote descrito en
`docs/audit/triage-external-review-2026-10b.md` y en
`docs/audit/registros locales retirados/commit a785770 (root adfd08d2…).md`.

**Paper.** §4 se alinea con el circuito entregado: V3 Poseidon + norma,
Groth16 directo, 94.438 constraints, 3,9 s, 128 B (256 B on-chain); la
recursión queda como opción diferida. §1/§6 retiran el claim de Cost of
Attack y lo declaran abierto. §7 etiqueta la tabla como statics
comparativos con `p_fraud` exógeno; declara que el publicador es el
sequencer en v1 y que la atribución al validador no está implementada;
añade el peor caso `r_fraud → ∞` (`q > 0,2857` a `k=1`, `q > 0,7826` a
`k=9`) y la cota de norma que la freshness no cubre. §3 corrige el dominio
del tensor y la explicación blocky. §8/§9/§11 pasan mean/median a medias
(0,7764/0,3936; medianas 0,7714/0,4000; 22,86% mediana) y corrigen
573 → 3.621, EIP-1108 y el PDF a 41 páginas.

**Evidencia.** `pdflatex` ×3 → 41 páginas, 579260 bytes, 0 errores,
0 `Undefined`, 0 overfull/underfull. `bash verification/run_all.sh
--resume` → 38/38, con `soundness_zk_check.py` y
`simulate_bootstrap_net_gain.py` re-ejecutados. `bash
verification/audit-gate.sh` → **PASS=11 FAIL=0 SKIP=0**. PDF congelado:
`docs/paper/releases/diamond-framework-2026-10-20.pdf`, 41 páginas,
579260 bytes, sha256
`1aa1cb6c52593203116a600eec11f980ab92a64945f480efd8e6cb856b864da5`.

**Pares.** `main.tex` `10721754…` → `37ebdc73…`; `output_manifest.sha256`
`c97f1344…` → `79da1f64…`; `audit_manifest.sha256` `8b94c477…` →
`774c8851…`; `anchor_root.sha256` `d8b63d29…` → `adfd08d2…`.

**Ancla.** Sello UTC `2026-10-20T00:07:58Z`, HEAD `d99c73a`. Raíz nueva
`adfd08d28a8b53ce3c217b64658dd754ec0d0b9d4c7de71588ddcf2bfce6c55b`.
`fase0_anchor.sh --check` → exit 0 (38 pares y 11 pares idénticos).

**OTS.** `ots stamp verification/anchor_root.sha256` → 4 atestaciones
pendientes; `.ots` de 739 bytes, sha256
`1bdfcbbfe42b062095a78ed6b09fd1be8b6bd818849ad0e8107c0e33b3ab5e81`.
`ots upgrade` queda pendiente de confirmación Bitcoin.

**Estado.** R-12 aplicado y anclado en `a785770`; tag `v0.2.1`
(`20735b2c…`) y GitHub Release publicados:
<https://github.com/ilichb/diamond-framework/releases/tag/v0.2.1>.
El asset descargado conserva 579260 bytes y sha256 `1aa1cb6c…4da5`.
Zenodo New version y DOI de versión siguen pendientes. No se toca
`integrations/` ni los contratos.

## R-13 — T-5: el ancla vuelve a verificar contra su árbol (2026-10-22)

**Qué cierra.** T-5 (§4 de `triage-mapa-2026-10-22.md`) y K-5 (§5 del acta
`checklist-matriz-evidencia-2026-10-22.md`). `ea75594` («fix(P-03): r = T(i),
per validator, and the floor that follows») cambió `docs/paper/main.tex` para
pasar de la norma global del tensor a la entrada por validador y **no re-selló**
el ancla: desde ese commit `bash verification/audit-gate.sh` daba 9 PASS / 2
FAIL (G10, G11), reproducible en un worktree detachado en `ea75594` sin cambios
locales. No era deuda de commit 84e6837 (root adfd08d2…).

**Diagnóstico.** Sólo el par 1 del root difería: `main.tex` `37ebdc73…` en el
sello frente a `2a3605ee…` en el árbol. Los otros diez pares —los dos
`output_manifest.*`, `audit-gate.sh`, `fase0_anchor.sh`, `run_all.sh`, el
workflow, `claim-registry.csv`, `numerical-verification.md`,
`content-audit-pending.md` y `count_manifest.txt`— coincidían byte a byte, y
`output_manifest.sha256` se re-derivó **idéntico** con sus 38 pares: el harness
no cambió, sólo el paper.

**Decisión: re-sellar, no revertir el paper.** El diff `fa78fff..ea75594` no es
cosmético: sustituye `‖T‖_F ≥ Θ_r` por `T(i) ≥ Θ_r`, describe el circuito M4d
(hoja `Poseidon(i, T(i))`, `certifiedNorm` en WAD, `0 ≤ T(i) < 1`) y declara la
V3 como bearer token que el manager ya no admite. Revertir `main.tex` a
`37ebdc73…` reintroduciría en el paper la afirmación que P-01/M4d retiraron y
que el contrato desplegado contradice. El sello era lo caduco, no el paper.

**Pares.** `main.tex` `37ebdc73…` → `2a3605ee…`; `audit_manifest.sha256`
`774c8851…` → `ee99d631…`; `output_manifest.sha256` `79da1f64…` sin cambios;
`anchor_root.sha256` `adfd08d2…` → `5ff84501…`.

**Ancla.** Sello UTC `2026-10-22T23:24:52Z`, HEAD `84e6837`. Raíz nueva
`5ff845019af46f31f55bc6869e3bde61cccfbe046b8b4776c4e7c05e25018aae`.
`bash verification/fase0_anchor.sh --check` → exit 0 (38 pares, 11 pares y HEAD
idénticos); `bash verification/audit-gate.sh` → **PASS=11 FAIL=0 SKIP=0**.

**Preservación.** El root y el `.ots` anteriores quedan fuera del repositorio y
fuera del root nuevo: `~/p9/anchor_root.sha256.adfd08d2_pre_R13` (sha256
`adfd08d2…`) y `~/p9/anchor_root.sha256.ots.adfd08d2_pre_R13` (sha256
`1bdfcbbf…`, el recibo promovido de R-12).

**OTS.** `ots stamp verification/anchor_root.sha256` → 4 envíos
(`a.pool.opentimestamps.org`, `b.pool.opentimestamps.org`,
`a.pool.eternitywall.com`, `ots.btc.catallaxy.com`), 4 `PendingAttestation` y 0
`BitcoinBlockHeaderAttestation`. `.ots` de **840 bytes**, sha256
`0696e024…`. `ots verify` → exit 0 con las cuatro en «Pending confirmation in
Bitcoin blockchain». `ots upgrade` queda pendiente de confirmación.

**OTS — promoción (2026-10-24).** `ots upgrade` sobre ese `.ots` de 840 bytes
devolvió `Success! Timestamp complete`: el recibo pasa a **4 056 bytes**, sha256
`278e4596…`, y contiene **3 `BitcoinBlockHeaderAttestation`** —bloques
**972674**, **972682** y **972749**— además de las 4 `PendingAttestation` de los
calendarios que aún no han agregado. El bloque 972674 tiene timestamp
`2026-10-22T23:52:22Z` (merkle root `7a7fea70…`), así que el root `5ff84501…`
existía antes de esa hora, con la misma salvedad de *median-time-past* que
§R-1.2. La comprobación es cruzada: el merkle root que el propio `.ots` cita para
esa altura y el que devuelve el explorador para `972674` son el mismo valor.
`ots verify` sale **1** por la misma razón que en R-1 —no hay nodo Bitcoin local,
`Cookie file unusable`— y **no** dice `File does not match`: el compromiso dentro
del recibo es el del fichero. El primer intento abortó porque `ots` no
sobreescribe un `.bak` existente; el que había era una copia del 11 de octubre y
se apartó fuera del repositorio. El `.ots` no está entre los once pares del root,
así que la promoción no mueve el ancla: `--check` sigue en 0.

**PDF.** El artefacto de registro sigue siendo
`docs/paper/releases/diamond-framework-2026-10-20.pdf` (579 260 bytes, sha256
`1aa1cb6c…`), generado de `main.tex 37ebdc73…`: **no** contiene la corrección
`T(i)` ni M4d. No se re-exporta aquí, porque el PDF es un snapshot fechado y el
release decide cuándo se emite el siguiente; queda como T-6.

**Alcance.** Sellados tocados: `main.tex` (contenido, ya en `ea75594`),
`audit_manifest.sha256` y `anchor_root.sha256` (derivados) y el `.ots`.
`output_manifest.txt` y `output_manifest.sha256` no cambian. No sellados:
`índice local retirado`, `triage-mapa-2026-10-22.md`,
`checklist-matriz-evidencia-2026-10-22.md` y este recibo.

**Estado.** R-13 se commitea como descendiente de `84e6837` (regla D7-b); no se
enmienda `84e6837`. No se toca `integrations/` ni los contratos.
## R-14 — v0.2.2: el texto dice lo que el código hace (2026-10-24)

**Qué cierra.** `P-25` (gas y las cuatro erratas del paper), `P-27`,
`P-28` y `P-29`, más la frase de §6 que la errata de v0.2.1 sólo podía
retirar en prosa. `índice local retirado` registra este lote como root 38ee9e57… (commit not recorded in the archived index).

**Por qué este recibo es del paper y no del código.** M4d cerró el binding
(enunciado de cuatro palabras con `validator` público) y `ea75594` lo
describió, pero el PDF de v0.2.1 seguía conteniendo la frase que la errata
retiraba, `~206k` en seis lugares y el piso `0.2Θ` presentado como garantía.
El artefacto publicable no podía citarse. Este lote sustituye las
afirmaciones en el texto: no es una lista de erratas.

**Gas.** La cifra canónica es la ruta fría de `AVIPRegistry.verifyThreshold`,
**286.144** (223.403 en caliente; `manager.admit` completo 376.588). De ahí
`g* = 781` gwei en frío (594 en admisión completa), 31× a 25 gwei y 2,4× en la
comparación con la transmisión del tensor. `~206k` queda etiquetado como lo que
es —composición con la clave del verificador inline— y sólo se usa para comparar
opciones de circuito entre sí. No se mezclan alcances y el 1,59× sigue sin
citarse.

**Pares.** `main.tex` `2a3605ee…` → `ee6f416c…`; `claim-registry.csv`
`7ecf17d4…` → `df8bca68…` (fila 165 `684064/206000 = 3.32` →
`684064/286144 = 2.39`, y dos filas medidas nuevas); `audit_manifest.sha256`
`84e6837b…`/`2026-10-22T23:24:52Z` → `c3be11f6…`/`2026-10-24T16:14:55Z`;
`output_manifest.sha256` `79da1f64…` **sin cambios**, porque la evidencia no se
tocó; `anchor_root.sha256` `5ff84501…` → `38ee9e57…`.

**Ancla.** Sello UTC `2026-10-24T16:14:55Z`, HEAD `c3be11f`.
`bash verification/fase0_anchor.sh --check` → exit 0 (38 pares, 11 pares y HEAD
idénticos); `bash verification/audit-gate.sh` → **PASS=11 FAIL=0 SKIP=0**.

**PDF.** `docs/paper/releases/diamond-framework-2026-10-24.pdf`, 43 páginas,
589.458 bytes, sha256 `91f5486f…`. `pdflatex` ×3 → 0 errores, 0 undefined,
0 overfull/underfull. Las notas del release están en `v0.2.2-notes.md`.

**OTS.** `ots stamp verification/anchor_root.sha256` → 4 envíos, 4
`PendingAttestation`, 0 `BitcoinBlockHeaderAttestation`. `.ots` de **910 bytes**,
sha256 `86939565…`. Es el estado normal de un sello del mismo día: se promueve
con `ots upgrade` cuando los calendarios agreguen.

**Preservación.** Fuera del repositorio: `~/p9/anchor_root.sha256.5ff84501_pre_R14`
(sha256 `5ff84501…`), `~/p9/anchor_root.sha256.ots.5ff84501_R13_final`
(sha256 `278e4596…`, el recibo promovido con 3 atestaciones Bitcoin) y
`~/p9/anchor_root.sha256.ots.840B_2026-10-22` (el `.ots` pendiente original).

**Alcance.** Sellados tocados: `main.tex` y `claim-registry.csv` (contenido),
`audit_manifest.sha256` y `anchor_root.sha256` (derivados) y el `.ots`.
`output_manifest.txt` y `output_manifest.sha256` no cambian. No sellados:
`README.md` (P-29), `v0.2.2-notes.md`, `índice local retirado` y este recibo.

**Estado.** R-14 se commitea como descendiente de `c3be11f`; no se enmienda.
No se toca `integrations/` ni los contratos: el NatSpec de `S_f*`
(`0.2 + 0.2/(1+r)` por `0.2 + 0.8/(1+r)`) queda para el lote de código.

## R-15 — v0.2.2: el verificador deja `address(0)` y el texto lo sigue (2026-10-24)

Fecha: `2026-10-24T17:53:06Z` (sello de `fase0_anchor.sh`), tras R-14 del mismo
día. Motivo: R-14 exportó el PDF afirmando en cuatro sitios que el verificador
on-chain no está desplegado; el mismo día se desplegó uno (clave de desarrollo,
Fuji) y se anunció al registro. La afirmación pasó a ser falsa en la cadena, así
que se corrigió el texto y se re-exportó el snapshot **antes** de que existiera
etiqueta o DOI: `diamond-framework-2026-10-24.pdf` es todavía la única cadena de
bytes publicable de v0.2.2, y la exportación que sustituye queda en el historial de
git sin citarse.

**Cadena de custodia.** `bash verification/fase0_anchor.sh` →
`output_manifest.sha256` (38 pares, idéntico byte a byte) y `audit_manifest.sha256`
nuevos; `--check` → exit 0 (38 pares, 11 pares y HEAD `f2d3993` idénticos).
`bash verification/audit-gate.sh` → **PASS=11 FAIL=0 SKIP=0**. El par que cambia es
`main.tex`; los otros diez del root no se tocan, así que la diferencia entre el root
anterior y el nuevo es exactamente la del documento.

| campo | valor |
|---|---|
| Artefacto sellado | `verification/anchor_root.sha256` (11 pares) |
| SHA-256 del artefacto | `ca83694715739ac2ce8eb24874f3c33c1df69bbb4852b802e85dac899b23b020` (el de R-14 era `38ee9e57…`) |
| Recibo | `verification/anchor_root.sha256.ots`, **840 bytes** |
| SHA-256 del recibo | `be59309eacdbca8dd9e1257a1e51efb85b77303e5fcde95d32a2d819e21f24c8` |
| Atestaciones | **4 `PendingAttestation`** (`finney.calendar.eternitywall.com`, `alice` y `bob` de `btc.calendar.opentimestamps.org`, `btc.calendar.catallaxy.com`), **0 `BitcoinBlockHeaderAttestation`** — derivado de `ots info` |

**PDF.** `docs/paper/releases/diamond-framework-2026-10-24.pdf`, 43 páginas,
591.880 bytes, sha256 `5651a2f3…`. `pdflatex` ×3 → 0 errores, 0 undefined,
0 overfull/underfull. Las notas del release llevan la sección *The verifier leaves
`address(0)`*, que nombra los cuatro pasajes corregidos.

**Preservación.** El `.ots` pendiente de R-14 (`86939565…`, 910 bytes) sellaba el
root `38ee9e57…`, que ya no existe: se conserva en
`verification/ots-history/anchor_root-38ee9e57.sha256.ots` y **no se cita como
evidencia** —un sello pendiente sobre un artefacto que ya no es el artefacto no
prueba nada—. Fuera del repositorio sigue `~/p9/anchor_root.sha256.5ff84501_pre_R14`
y el recibo promovido de R-13 (`278e4596…`, 3 atestaciones Bitcoin), que cubren un
root anterior y tampoco se citan para este.

**Alcance.** Tocados y sellados: `main.tex` (contenido), `audit_manifest.sha256` y
`anchor_root.sha256` (derivados), el `.ots`. No sellados: `releases/README.md`,
`v0.2.2-notes.md`, `.zenodo.json`, `CITATION.cff`, este recibo, y el lote de código
—`AVIPValidatorManager.sol` (NatSpec de `S_f*`), `DeployVerifier.s.sol`,
`ProposeVerifier.s.sol`, `DeployScripts.t.sol` y `scripts/fuji_20261024/`—, que no
forma parte de la cadena de custodia del paper.

**Estado.** R-15 se commitea como descendiente de `f2d3993`; no se enmienda. La
promoción del recibo (`ots upgrade`) queda pendiente de que los calendarios agreguen
en Bitcoin, como en R-14.

## R-16 — v0.2.2: el ratio de §9 vuelve a su base desplegada (2026-10-25)

Fecha: `2026-10-25T16:03:56Z` (sello de `fase0_anchor.sh`), tras R-15 del día
anterior. Motivo: una lectura externa del PDF del 24 encontró un ratio calculado
sobre la base que el mismo párrafo acababa de retirar. §9 decía que la alternativa
Bulletproofs para `n = 500` cuesta `31×` la verificación Groth16; ese 31 es
`6.5M / 206k`, y el párrafo abre afirmando que la composición de 206k con clave
inline «is not the deployed cost» (286.144 gas en frío). Sobre la base desplegada el
ratio es `6.5M / 286.144 = 22,7`, que se escribe `23×`. El `31×` de §4.3 se queda:
allí el párrafo declara `~206k` como base una frase antes y los dos operandos
concuerdan. El otro 31 de §9 —el margen `781 / 25` gwei a 25 gwei— es otra cantidad
y no cambia. La conclusión tampoco: Option B sigue descartada a 23× igual que a 31×.

**Cadena de custodia.** `bash verification/fase0_anchor.sh` →
`output_manifest.sha256` (38 pares, idéntico byte a byte) y `audit_manifest.sha256`
nuevos; `--check` → exit 0 (38 pares, 11 pares y HEAD `f642b8a` idénticos).
`bash verification/audit-gate.sh` → **PASS=11 FAIL=0 SKIP=0**. El único par que
cambia es `main.tex` (`7058d6e6…` → `2a6384d2…`); los otros diez del root no se
tocan, así que la diferencia entre un root y el siguiente es exactamente la del
documento.

| campo | valor |
|---|---|
| Artefacto sellado | `verification/anchor_root.sha256` (11 pares) |
| SHA-256 del artefacto | `abe9c5535eb1dd7e462b49f19b52b828a9cfe235ccbcd32819f5daa37fe56bf7` (el de R-15 era `ca836947…`) |
| Recibo | `verification/anchor_root.sha256.ots`, **910 bytes** |
| SHA-256 del recibo | `76578eb747cfef47f74fc25cea85638b5857b20ceee5b87145cb327664953af3` |
| Atestaciones | **4 `PendingAttestation`**, **0 `BitcoinBlockHeaderAttestation`** — derivado de `ots info` |

**PDF.** `docs/paper/releases/diamond-framework-2026-10-25.pdf`, 43 páginas,
591.875 bytes, sha256 `89e71837…`. `pdflatex` ×3 → 0 errores, 0 undefined,
0 overfull/underfull. El PDF del 24 (`5651a2f3…`) queda en el árbol como export
superado y no se cita como artefacto; no llegó a taggearse ni a depositarse.

**Promoción del recibo de R-15.** El `.ots` de R-15 se promovió el mismo 25:
`ots upgrade` devolvió **3 `BitcoinBlockHeaderAttestation`** en los bloques
**972956, 972959 y 973014** (el cuarto calendario, `bob`, sigue pendiente). Cada
bloque se comprobó contra su cabecera real —merkle root, proof of work y hash del
bloque—, no solo contra la salida del CLI. Se conserva en
`verification/ots-history/anchor_root-ca836947.sha256.ots`, **3.950 bytes**, sha256
`12ba5f1c…`: prueba que los bytes del 24 existían, no que sean el artefacto, y no se
cita como evidencia de esta versión.

**Alcance.** Tocados y sellados: `main.tex` (contenido), `audit_manifest.sha256` y
`anchor_root.sha256` (derivados), el `.ots` nuevo, y el recibo de R-15 archivado en
`ots-history/` (fuera del root). No sellados: `releases/README.md`,
`v0.2.2-notes.md`, `.zenodo.json`, `CITATION.cff`, `README.md`,
`docs/paper/README.md`, `docs/grants/`, este recibo.

**Estado.** R-16 se commitea como descendiente de `f642b8a`; no se enmienda. El
depósito Zenodo debe hacerse antes de `2026-10-26T17:22:54Z`: a partir de esa hora
`executeVerifierChange()` es permissionless y deja de ser cierto que `verifier()`
sea cero.

## R-17 — v0.2.3: la cifra «desplegada» pasa a ser la de la clave instalada (2026-10-29)

Fecha: `2026-10-29T17:11:47Z` (sello de `fase0_anchor.sh`), tras R-16 del 25.
Motivo: `E-01` (`releases/v0.2.3-errata.md`). El paper imprimía `286,144` como
coste desplegado de `AVIPRegistry.verifyThreshold`; esa cifra es la clave de tres
entradas de V3, y la clave que el registro instala tiene cuatro
(`PublicInputsMismatch(3, 4)`: una clave de tres entradas no se puede instalar
hoy). v0.2.3 imprime la clave instalada, **306,253 en frío / 247,211 en caliente**
(`M4dRealKey.t.sol`, test commiteado), y conserva `286,144` sólo donde el texto
dice que es de V3.

**Qué se edita, y con qué se calcula.** Las seis ediciones que la errata proponía
se aplican en `main.tex:469`, `537`, `555`, `559`, `567`, `1294`, `1303` y `1349`;
tres de ellas son consecuencia de las seis y no se podían dejar: el `23×` de
`1294` pasa a `21×` (es `6.5M / 306,253`), el `306,275` de `469` —la medición del
20 de octubre de la misma cantidad— pasa a `306,253` con el viejo entre paréntesis
para que los 22 gas no se lean como un hallazgo, y `1303` cita la admisión
completa (`manager.admit`, 395,255 en frío, primera admisión, clave instalada,
`g* ≈ 566` gwei) porque el párrafo ya la citaba con `376,588`, que la errata
declara no comparable y superado. Ninguna cifra se teclea: `recompute.py` escribe
`paper_strings.txt` con las cadenas exactas que el paper imprime, y la edición las
lee de ahí. El registro de claims cambia sólo en las filas afectadas (`165` 2.4→2.2,
`512` 781→730, `513` 286144→306253, con la línea corregida) y gana dos filas con lo
que el paper ahora imprime (`514` 395255, `515` 566): 31 filas, 0 huérfanas.

**Cadena de custodia.** `bash verification/fase0_anchor.sh` →
`output_manifest.sha256` (38 pares, idéntico byte a byte) y
`audit_manifest.sha256` nuevos; `--check` → exit 0 (38 pares, 11 pares y HEAD
`f9745a6` idénticos). `bash verification/audit-gate.sh` → **PASS=11 FAIL=0
SKIP=0**. Cambian **dos** de los once pares del root y nueve no se tocan, así que
la diferencia entre un root y el siguiente es exactamente el documento y el
registro: `main.tex` (`2a6384d2…` → `80a7034f…`) y `claim-registry.csv`
(`df8bca68…` → `a5bd6f23…`).

| campo | valor |
|---|---|
| Artefacto sellado | `verification/anchor_root.sha256` (11 pares) |
| SHA-256 del artefacto | `76e95f6dbc58d4341d5a7c5b24a8445241a536bdca06631197b43bae21744dbb` (el de R-16 era `abe9c553…`) |
| `audit_manifest.sha256` | `b836cd3f7448b6f6e726333650cbe083546409d70a65f629df9e6bff9f26b41d` |
| Recibo OpenTimestamps | **sellado el 2026-10-29 22:33 −04** (`2026-10-30T02:33:50Z`): `verification/anchor_root.sha256.ots`, 945 B, sha256 `8cf8b7a6b73a39884910664148986079b82dad929f460d42e537b1228e27fa80`. `ots info` → `File sha256 hash: 76e95f6d…`, el root nuevo, y **cuatro** `PendingAttestation`; `ots verify` → `Pending confirmation in Bitcoin blockchain` en los cuatro calendarios. Sin confirmación Bitcoin todavía |

**El sello externo, aparte del root.** El `.ots` no forma parte de lo sellado —ni
entre los 11 pares del root ni entre los 38 outputs del manifiesto—, precisamente
para no cerrar el ciclo «recibo que sella el fichero que lo contiene». Por eso sellar
**no exigió un re-sellado** y el gate no se movió: tras `ots stamp`, `--check` sigue
en exit 0 y `audit-gate.sh` en 11/11. El receipt anterior (910 B) sellaba
`abe9c553…` y se archivó con `git mv` en
`verification/ots-history/anchor_root-abe9c553.sha256.ots`, siguiendo el nombre de
los dos que ya estaban ahí; no se borra, porque sigue atestiguando el root de R-16.
Lo que falta es la confirmación de Bitcoin, que llega por horas y se recoge sin
tocar nada más: `ots upgrade verification/anchor_root.sha256.ots`.

**PDF.** `docs/paper/releases/diamond-framework-2026-10-29.pdf`, 43 páginas,
592.894 bytes, sha256 `1468b5d744ab02d6236742cf4868377b6d6aa50464d485db24c8d6270ae478fd`.
`pdflatex` ×3 → 0 errores, 0 undefined, 0 overfull/underfull. `main.tex` mide
156.922 bytes (155.945 en v0.2.2): la corrección añade 977 bytes y ninguna página.

*Nota de R-18, sin reescribir lo anterior:* el `.ots` de esta tabla (sha256
`8cf8b7a6…`) ya no ocupa esa ruta — se archivó en
`verification/ots-history/anchor_root-76e95f6d.sha256.ots` y la ruta actual la ocupa
el recibo del root `6fe5884b…`. Los bytes del PDF y de `main.tex` citados aquí son los
de R-17; R-18 los reemplaza y explica el delta (+1.141 B de `main.tex`, ninguna
página).


**Alcance.** Tocados y sellados: `main.tex` (contenido), `claim-registry.csv`
(entradas), y `audit_manifest.sha256` / `anchor_root.sha256` (derivados). No
sellados: `releases/v0.2.3-errata.md`, `releases/v0.2.3-zenodo-deposit.md`,
`releases/README.md`, el PDF, `.zenodo.json`, el directorio de evidencia
`evidence/2026-10-28-v3-vs-m4d-gas/` y este recibo. Contratos y tests no se tocan:
`git diff f9745a6 -- integrations test` está vacío.

**Estado.** R-17 se commitea como descendiente de `f9745a6` en la rama
`wip/v0.2.3`; no se enmienda, no se fusiona a `main` y no se deposita desde aquí.
El diff y los hashes van al owner, que decide.


## R-18 — v0.2.3: cada cifra de gas nombra su clave, su fecha y su commit (2026-10-30)

Fecha: `2026-10-30T14:31:28Z` (sello de `fase0_anchor.sh`), al día siguiente de R-17.
Motivo: R-17 hizo que la cifra desplegada fuera la de la clave instalada, pero las
cifras seguían sin procedencia legible: `286,144` aparecía sin fecha, sin commit y
sin decir **por qué** su clave ya no se puede instalar. Un re-medidor no podía
distinguir «medición vieja» de «medición de otro contrato», que es justo el error
que `E-01` corrigió. R-18 no mueve ninguna cifra: añade a cada mención su clave, la
fecha y el commit de la medición, y el motivo de que la clave de V3 sea ininstalable
hoy. La fuente de la fecha y el commit es una sola línea del log del 20 de octubre,
`evidence/2026-10-20-pocs/RUN-LOG.md` («verifyThreshold, frío (harness nuevo)», HEAD
`70f225c`), y el log que la acompaña, `logs/gas_break_even.txt` (filas 286144 y
223403, caliente).

**Qué se edita, línea por línea.** Ocho líneas reescritas y una añadida en
`main.tex`, todas sobre el mismo hecho:

- `469` — el `306,275` deja de competir con el `306,253`: pasa a «`$306,275$` in an
  earlier measurement» bajo la misma clave instalada, para que los 22 gas no se lean
  como un hallazgo.
- `537` — los dos pares frío/caliente, cada uno con su clave: la instalada
  (`306,253` / `247,211`, «the deployed figure»), y la de V3 (`286,144` / `223,403`)
  con fecha, commit y la no-instalabilidad dentro del paréntesis.
- `555` — `286,144` frío «under V3's own key», con fecha (`2026-10-20`), commit
  (`70f225c`) y «the key declares three public inputs against the four the registry
  passes», más el `306,253` de la clave instalada al lado.
- `559` — `286,144` frío / `223,403` caliente con fecha y commit, y «a three-input
  key the registry can no longer install, since it passes four public inputs».
- `567` — el `2.2×` conserva la pareja (`306,253` instalada; `286,144` de V3) y ahora
  fecha, commit y «not installable today» antes de la remisión a §9.
- `1292` — los dos pares con las dos claves y la regla explícita: «the figure used
  below is the installed key's cold path».
- `1294` — el párrafo completo: `286,144` frío / `223,403` caliente, fecha, commit,
  `PublicInputsMismatch(3,~4)` como motivo, el par instalado (`306,253` / `247,211`)
  y «that is the deployed figure».
- `1303` — los `781` gwei quedan bajo «V3's key», y el `376,588` de la admisión
  V3-era se declara superado «since it was taken under a key nothing installs».
- `1360` (nueva) — nota bajo la tabla de §9 que define «Under V3's» una sola vez para
  toda la tabla: clave de tres entradas, `2026-10-20`, `70f225c`, tres inputs contra
  cuatro y `PublicInputsMismatch(3,~4)`.

**Ninguna cifra se teclea.** `recompute.py` gana un mapa `WARM`
(`286,144 → 223,403`, `306,253 → 247,211`) con guarda `warm < cold`, y
`paper_strings.txt` emite además `gas.*.warm.tex` / `gas.*.warm.plain`: las cifras
calientes también salen del script, no del teclado. Las ediciones leen las cadenas
exactas de `paper_strings.txt`; las anclas se comprueban únicas antes de escribir.
El registro de claims gana dos filas con lo que el paper ya imprime —`516` (286144,
`main.tex:1294`) y `517` (223403, `main.tex:1292`)—: **34 filas, 33 clasificadas,
0 huérfanas** (G4). El diff es `9` líneas añadidas y `8` quitadas en `main.tex`; el
registro, `+2`.

**Cadena de custodia.** `bash verification/fase0_anchor.sh` → `output_manifest.sha256`
(38 pares, idéntico byte a byte: `paper_strings.txt` y `recompute.py` no son outputs
del manifiesto), `audit_manifest.sha256` y `anchor_root.sha256` nuevos; `--check` →
exit 0 (38 pares, 11 pares y HEAD `d07a658` idénticos). `bash verification/audit-gate.sh`
→ **PASS=11 FAIL=0 SKIP=0**. Cambian **dos** de los once pares: `main.tex`
(`80a7034f…` → `21efaaf0…`) y `claim-registry.csv` (`a5bd6f23…` → `69de86e0…`);
`output_manifest.sha256` sigue en `79da1f64…` y los otros nueve pares no se tocan.

| campo | valor |
|---|---|
| Artefacto sellado | `verification/anchor_root.sha256` (11 pares) |
| SHA-256 del artefacto | `6fe5884baeb214ebbee99a4ed14c6b0189bc8c6f2c73cadfafad7c772e13937b` (el de R-17 era `76e95f6d…`) |
| `audit_manifest.sha256` | `9e40930354756cfc984d4ff55a74430d7e41bc1e78bceeec8b05929712c137d7` |
| Recibo OpenTimestamps | **sellado el 2026-10-30 10:33 −04** (`2026-10-30T14:33:03Z`): `verification/anchor_root.sha256.ots`, 945 B, sha256 `1c44d68eac4ed6a6c090ca09600a4bed18152e05962a45af6baaf33ed7062224`. `ots info` → `File sha256 hash: 6fe5884b…`, el root nuevo, y **cuatro** `PendingAttestation`; `ots verify` → `Pending confirmation in Bitcoin blockchain` en los cuatro calendarios. Sin confirmación Bitcoin todavía |

**Dos sellos en esta ronda, y por qué se conservan los dos.** El primer sello de R-18
(`2026-10-30T14:06:48Z`) selló un root intermedio, `74415765…`, generado cuando las
cifras ya llevaban clave y fecha pero antes del barrido final que añadió `567` y la
nota `1360`. Ese root existió y su recibo lo atestigua, así que no se borra: queda en
`verification/ots-history/anchor_root-74415765.sha256.ots` (980 B, sha256 `0b93b500…`,
cuatro `PendingAttestation`). El `.ots` de R-17 se archivó igual, con `git mv`, en
`verification/ots-history/anchor_root-76e95f6d.sha256.ots` (945 B, sha256 `8cf8b7a6…`).
La lección queda escrita: el barrido de líneas va **antes** del sello, porque un
retoque posterior obliga a sellar dos veces.

**El sello externo, aparte del root.** El `.ots` sigue fuera de los 11 pares y de los
38 outputs, así que sellar no exigió re-sellar y el gate no se movió: tras `ots stamp`,
`--check` sigue en exit 0 y `audit-gate.sh` en 11/11. Lo que falta es la confirmación
de Bitcoin: `ots upgrade verification/anchor_root.sha256.ots`.

**PDF.** `docs/paper/releases/diamond-framework-2026-10-29.pdf`, 43 páginas,
601.340 bytes, sha256 `dd071071bf3b300d50b1355d3c094a84dcdd8ad708dfbf3d7b58a6a748d313d9`,
md5 `d1161633beb4dc244d102549a455e132`. `pdflatex` ×3 → 0 errores, 0 undefined,
0 overfull/underfull; la nota `1360` cae en la página 34, bajo la tabla, alineada a la
izquierda. `main.tex` mide 158.063 bytes (156.922 en R-17, 155.945 en v0.2.2): la
procedencia añade 1.141 bytes y ninguna página.

**Alcance.** Tocados y sellados: `main.tex` (contenido) y `claim-registry.csv`
(entradas), más `audit_manifest.sha256` / `anchor_root.sha256` (derivados). No
sellados: el PDF, `releases/*.md`, `docs/audit/open-items.md`, la evidencia
(`recompute.py`, `paper_strings.txt`) y este recibo. Contratos y tests no se tocan:
`git diff d07a658 -- integrations test src` está vacío.

**Nota de seguimiento (2026-10-31, sólo documentación).** Después del sello,
`wip/v0.2.3` recibe tres commits que no tocan el paper: `1c2371e` (reflujo de la
descripción del depósito tras el cambio de bytes), `1361dee` (los documentos de
`docs/grants` que aún citaban 311 tests y la raíz `abe9c553…` quedan marcados como
snapshot del 2026-10-25, y `figures.sh` explica su deriva en la cabecera) y esta
nota. Ninguno toca un output del manifiesto: `--check` sigue en exit 0 (38 pares,
11 pares idénticos byte a byte) y
`git diff 1361dee -- integrations test src docs/paper/main.tex verification` sale
vacío. El salto anterior, `d07a658..970af51`, sí toca `main.tex` y los artefactos
del sello, porque `970af51` **es** el re-sello de R-18 —el segundo de esta ronda,
el que añadió fecha, commit y clave a cada cifra— y no un cambio posterior a él.

**La rama se reescribió una vez (2026-10-31).** `wip/v0.2.3` se reescribió sobre
`970af51` para dejar fuera de un repositorio público material ajeno al paper.
`d07a658` y `970af51` quedan intactos y siguen siendo ancestros del HEAD; ni
`main.tex`, ni `claim-registry.csv`, ni el root `6fe5884b…`, ni el PDF cambian.
Los hashes de los commits escritos entre `6b15690` y `36f66a7` pertenecen a la
historia anterior y ya no están en la rama; los que sí se reaplicaron conservan
contenido y orden, con hash nuevo (`6b15690` → `1c2371e`, `44cf41e` →
`1361dee`), y `d1d2040` no se reaplicó. Quien los cite desde otro documento debe
leerlos como historia, no como HEAD. El `.ots` sigue sin confirmación Bitcoin a
la hora de esta nota: cuatro `PendingAttestation`, cero bloques.

**Estado.** R-18 se commitea como descendiente de `d07a658` en la rama `wip/v0.2.3`;
no se enmienda, no se fusiona a `main` y no se deposita desde aquí. Con este sello,
`main.tex` y `claim-registry.csv` quedan congelados: cualquier edición posterior pide
otro root.


## R-2 — Recibo del root de 2026-12-09 (pendiente de Bitcoin)

| campo | valor |
|---|---|
| Artefacto sellado | `verification/anchor_root.sha256` (11 pares) |
| SHA-256 del artefacto | `9ed62b811cbc389b917b903f3d917b4b49138e2551410c30e3f7f8f1ec823315` |
| Recibo | `verification/anchor_root.sha256.ots` (**910 bytes**) |
| SHA-256 del recibo | `bb810cc1b4120c97ca995bef278ee72de81c4497595bdce596683e38972a1aaf` |
| Cliente | `ots` v0.7.2 |
| Calendarios | 4 (`alice`, `bob`, `catallaxy`, `eternitywall`) |
| Atestaciones | **4 `PendingAttestation`**; sin `BitcoinBlockHeaderAttestation` todavía |
| `ots upgrade` | **exit 1**: “Pending confirmation in Bitcoin blockchain” en los cuatro calendarios |
| `ots verify` | Resuelve el objetivo; la prueba Bitcoin no está cerrada |
| Recibo anterior | Movido a `verification/ots-history/anchor_root-6fe5884b.sha256.ots` |

El sello externo se regeneró, pero **no está promovido**. Para convertirlo en prueba
Bitcoin hay que volver a ejecutar `ots upgrade verification/anchor_root.sha256.ots`
cuando los calendarios hayan agregado la transacción. No se declara como verificado
hasta entonces.

## R-19 — v0.3.0: root de 2026-12-19 (pendiente de Bitcoin)

| campo | valor |
|---|---|
| Artefacto sellado | `verification/anchor_root.sha256` (11 pares) |
| SHA-256 del artefacto | `1148877e68c19eb9a63e022b72519445a91b868f2185e26c4dfde32961a44e69` |
| `audit_manifest.sha256` | sello UTC `2026-12-19T20:34:07Z`; HEAD anclado `d699df0589d50ff14a11053069bf2cffa43c6cd7` |
| Recibo | `verification/anchor_root.sha256.ots` (4 `PendingAttestation`) |
| Recibo anterior | `verification/ots-history/anchor_root-9ed62b81.sha256.ots` |
| `ots verify` | exit 1: los cuatro calendarios reportan `Pending confirmation in Bitcoin blockchain`; no hay `BitcoinBlockHeaderAttestation` todavía |
| Límite | El recibo no está promovido en Bitcoin; no se declara confirmado. No toca los 11 pares ni los 38 outputs. |

El root se generó con `bash verification/fase0_anchor.sh` y se verificó con
`bash verification/fase0_anchor.sh --check` (38/38 outputs, 11/11 pares).
`dgate check --core` dio G1–G11 PASS después del ancla. El OTS `.ots` se selló con
`ots stamp`; `ots verify` falló únicamente por confirmación pendiente de Bitcoin.


## R-20 — v0.3.0 second review pass, intermediate root (superseded by R-21)

El root `4684e17e…` fue el primer re-anclaje del pase; se sustituyó tras corregir
dos IDs duplicados del registro (`533`, `1577`), que X5 detectó. Su recibo queda en
`verification/ots-history/anchor_root-4684e17e.sha256.ots`; R-22 es el root final.

| campo | valor |
|---|---|
| Artefacto sellado | `verification/anchor_root.sha256` (11 pares) |
| SHA-256 del artefacto | `4684e17ed8284295170e54a55c765fcf51eebf36450a479054a80b4088eeac73` |
| `audit_manifest.sha256` | sello UTC `2026-12-20T01:16:27Z`; HEAD anclado `624ed8045997c3b5e530a93d2858f284dc2cc92a`; SHA-256 `f14826762449086f8bd4bdcd90e146c9ae6bb5083f20f63da457be12d77039cc` |
| Recibo OpenTimestamps | `verification/anchor_root.sha256.ots` (875 bytes, sha256 `75d9f6f88c465a55f267a9749393459adccf0da91467899bbec86f1aa1a8dcf4`); **4 `PendingAttestation`**, 0 `BitcoinBlockHeaderAttestation` |
| Recibo anterior | `verification/ots-history/anchor_root-1148877e.sha256.ots` (910 B; root anterior `1148877e…`) |
| `ots verify` | exit 1: pendiente de confirmación Bitcoin en los cuatro calendarios; no se declara confirmado |
| PDF | `docs/paper/releases/diamond-framework-2026-12-19.pdf`, 46 páginas, 648666 bytes, sha256 `e620d8262d92877575608f6dc2af02aa6f6da360433d22ee2e9147371543bdec` |
| Fuente | `docs/paper/main.tex`, 174845 bytes, sha256 `12dfe0a054a242645189a78ce5e661b7719c38c922d35a52cd6e41ea6ad308b4` |

El root se generó con `bash verification/fase0_anchor.sh` y se verificó con
`--check`: 38/38 outputs, 11/11 pares, HEAD anclado `624ed80`. `dgate numbers`
dio cobertura OK (2 documentos, 1,315 claims; registro de 1,333 filas). El `.ots`
se selló con `ots stamp`; `ots verify` solo falla por confirmación pendiente de
Bitcoin. El ancla anterior `1148877e…` se conserva en el historial; no se reescribe.


## R-21 — v0.3.0 second review pass, intermediate root (superseded by R-22)

El root `e4357908…` se generó tras corregir los IDs duplicados; se sustituyó al
normalizar el CSV de CRLF a LF. Su recibo queda en
`verification/ots-history/anchor_root-e4357908.sha256.ots`; R-22 es el root final.

| campo | valor |
|---|---|
| Artefacto sellado | `verification/anchor_root.sha256` (11 pares) |
| SHA-256 del artefacto | `e435790800c6995b650e180a38ccdf6df567ea606b6241ea9e68a1ca7cdd59b0` |
| `audit_manifest.sha256` | sello UTC `2026-12-20T01:22:11Z`; HEAD anclado `624ed8045997c3b5e530a93d2858f284dc2cc92a`; SHA-256 `8bc9f460add2b873f3dfeb4d42cb012a073d7a9908dd5e824df497265afb75d9` |
| Recibo OpenTimestamps | `verification/anchor_root.sha256.ots` (1015 bytes, sha256 `e4c3af86e121c6d92a08d940aa3c7fb6478f638d70a754d4dc7742eb28583a31`); **4 `PendingAttestation`**, 0 `BitcoinBlockHeaderAttestation` |
| Recibo anterior | `verification/ots-history/anchor_root-4684e17e.sha256.ots` (root intermedio `4684e17e…`); antes `anchor_root-1148877e.sha256.ots` |
| `ots verify` | exit 1: pendiente de confirmación Bitcoin en los cuatro calendarios; no se declara confirmado |
| PDF | `docs/paper/releases/diamond-framework-2026-12-19.pdf`, 46 páginas, 648666 bytes, sha256 `e620d8262d92877575608f6dc2af02aa6f6da360433d22ee2e9147371543bdec` |
| Fuente | `docs/paper/main.tex`, 174845 bytes, sha256 `12dfe0a054a242645189a78ce5e661b7719c38c922d35a52cd6e41ea6ad308b4` |

El root se generó con `bash verification/fase0_anchor.sh` y se verificó con
`--check`: 38/38 outputs, 11/11 pares, HEAD anclado `624ed80`. `dgate numbers`
dio cobertura OK (2 documentos, 1,315 claims; registro de 1,333 filas). X5 pasa
sin IDs duplicados. El `.ots` se selló con `ots stamp`; `ots verify` solo falla por
confirmación pendiente de Bitcoin. El ancla anterior `1148877e…` y el intermedio
`4684e17e…` se conservan en el historial; no se reescriben.


## R-22 — v0.3.0 second review pass: final root of 2026-12-20 (pending Bitcoin)

| campo | valor |
|---|---|
| Artefacto sellado | `verification/anchor_root.sha256` (11 pares) |
| SHA-256 del artefacto | `085304e2ce1dd94d30a85273ca1df366bafff0b8338180522dd2e296ab1cd878` |
| `audit_manifest.sha256` | sello UTC `2026-12-20T01:24:18Z`; HEAD anclado `624ed8045997c3b5e530a93d2858f284dc2cc92a`; SHA-256 `b826a07b5b112adf75bff0978f63be1e86c65023885f52fafb121845666f571a` |
| Recibo OpenTimestamps | `verification/anchor_root.sha256.ots` (875 bytes, sha256 `304f1d3a1e279e498fe731b7add733172111e23f53d9efcf357bc4eda6ce1053`); **4 `PendingAttestation`**, 0 `BitcoinBlockHeaderAttestation` |
| Recibo anterior | `verification/ots-history/anchor_root-e4357908.sha256.ots` (root intermedio); antes `anchor_root-4684e17e.sha256.ots` y `anchor_root-1148877e.sha256.ots` |
| `ots verify` | exit 1: pendiente de confirmación Bitcoin en los cuatro calendarios; no se declara confirmado |
| PDF | `docs/paper/releases/diamond-framework-2026-12-19.pdf`, 46 páginas, 648666 bytes, sha256 `e620d8262d92877575608f6dc2af02aa6f6da360433d22ee2e9147371543bdec` |
| Fuente | `docs/paper/main.tex`, 174845 bytes, sha256 `12dfe0a054a242645189a78ce5e661b7719c38c922d35a52cd6e41ea6ad308b4` |

El root se generó con `bash verification/fase0_anchor.sh` y se verificó con
`--check`: 38/38 outputs, 11/11 pares, HEAD anclado `624ed80`. `dgate numbers`
dio cobertura OK (2 documentos, 1,315 claims; registro de 1,333 filas). X5 pasa
sin IDs duplicados y el CSV quedó en LF. El `.ots` se selló con `ots stamp`;
`ots verify` solo falla por confirmación pendiente de Bitcoin. Los roots anteriores
se conservan en `verification/ots-history/`; no se reescriben.

## R-23 — v0.3.1 intermediate root (superseded by R-24; pending Bitcoin)

| campo | valor |
|---|---|
| Artefacto sellado | `verification/anchor_root.sha256` (11 pares) |
| SHA-256 del artefacto | `09e032d1658ddc2774d37258c1af2b317c5b5ce313597abce2c86c8f57f5b873` |
| `audit_manifest.sha256` | sello UTC `2026-12-20T23:19:21Z`; HEAD anclado `8384ffb65f49412403a76d32f778324e58dcd99b`; SHA-256 `80247aca539a2e03cb421082e0b553076f2df3276f90eaab49286653a73a4419` |
| Recibo OpenTimestamps | `verification/anchor_root.sha256.ots` (910 bytes, sha256 `c8112ae7d209f9b570a416f559970f12f1dd62267ea4dd3e627ceab3d87edb64`); **4 `PendingAttestation`**, 0 `BitcoinBlockHeaderAttestation` |
| Recibo anterior | `verification/ots-history/anchor_root-085304e2.sha256.ots` (875 B; root v0.3.0 `085304e2…`) |
| `ots verify` | `ots upgrade` completed 2026-12-22: "Success! Timestamp complete"; `ots info` shows 3 `BitcoinBlockHeaderAttestation` (981106, 981112, 981114) and 4 pending branches |
| Bloques Bitcoin verificados | **981106**: `00000000000000000000482c81d923618fb17add703c0e8dbf3eeef760dbc992`, 2026-12-21T21:48:21Z, merkle root `1b6fc035…` (coincide con `ots info`); **981112**: `0000000000000000000166aff06e51762b25e728b1b8ec59242369b3fe782a2c`, 2026-12-21T23:57:20Z; **981114**: `000000000000000000009a966fdec74292d148521c0e654ce81fb840b336d5e4`, 2026-12-22T00:18:05Z. Consultados vía Blockstream API el 2026-12-22; `ots verify` local no pudo consultar un nodo Bitcoin (sin `.cookie`), por eso la confirmación se lee de `ots info` + headers públicos |
| PDF | `docs/paper/releases/diamond-framework-2026-12-20.pdf`, 50 páginas, 681422 bytes, sha256 `eb6d9a9146541c53c4ef7d2772ea6a6de3946a33d20c16b50130d9269b781d6e` |
| Fuente | `docs/paper/main.tex`, 199338 bytes, sha256 `d2e2b32dada8be8bd2a7463de7f4da82dedba37246fdf39e0d65150ee7af1a57` |

El root se generó con `bash verification/fase0_anchor.sh` y se verificó con
`--check`: 41/41 outputs, 11/11 pares, HEAD anclado `8384ffb`. `dgate check`:
**PASS=17 FAIL=0 SKIP=0**; `dgate numbers`: cobertura OK (2 documentos, 1,591
claims; registro de 1,591 filas). El `.ots` se selló con `ots stamp`; `ots verify`
solo falla por confirmación pendiente de Bitcoin. El ancla anterior `085304e2…`
(v0.3.0) se conserva en el historial; no se reescribe. v0.3.0 nunca se depositó
en Zenodo; su DOI 25340637 fue eliminado. Este es el primer root de v0.3.1,
antes de la publication del release.

## R-24 — v0.3.1 final root after portable Tucker output (Bitcoin-confirmed 2026-12-22)

| campo | valor |
|---|---|
| Artefacto sellado | `verification/anchor_root.sha256` (11 pares) |
| SHA-256 del artefacto | `a1d9a9a3a93da56d1737556e76762bd6eeadde76b48e880911838d343f0e4743` |
| `audit_manifest.sha256` | sello UTC `2026-12-21T19:21:50Z`; HEAD anclado `d8a9a86e19cf1c45045bfa858a6b5114f534e16a`; SHA-256 `f32f1089a0c5684753745ace7d2a56ca12e34f0a951a77aa876ea20685ebeb2d` |
| Recibo OpenTimestamps | `verification/anchor_root.sha256.ots` (3,913 bytes, sha256 `bb01854019db24162a590b63e52c933aa13c034ac4895443a22943a5ce304223`); **3 `BitcoinBlockHeaderAttestation`** at blocks **981106, 981112 and 981114**, plus 4 pending branches |
| Recibo anterior | `verification/ots-history/anchor_root-09e032d1.sha256.ots` (910 B; root interm. `09e032d1…`); antes `anchor_root-085304e2.sha256.ots` (v0.3.0) |
| `ots verify` | `ots upgrade` completed 2026-12-22: "Success! Timestamp complete"; `ots info` shows 3 `BitcoinBlockHeaderAttestation` (981106, 981112, 981114) and 4 pending branches |
| PDF | `docs/paper/releases/diamond-framework-2026-12-20.pdf`, 50 páginas, 681422 bytes, sha256 `64d38de5ef5e22889b52cfbac68587b4db87c24c4bdc3eb059e75082282d2394` |
| Fuente | `docs/paper/main.tex`, 199338 bytes, sha256 `295a06e4daea76e610410e297a1eebe3de4dc46dcbad062fd1d24ce0bce10b5e` |

El root se generó con `bash verification/fase0_anchor.sh` y se verificó con
`--check`: 41/41 outputs, 11/11 pares, HEAD anclado `d8a9a86`. `dgate check`:
**PASS=17 FAIL=0 SKIP=0**; `dgate numbers`: cobertura OK (2 documentos, 1,591
claims; registro de 1,591 filas). El `.ots` se selló con `ots stamp` y se actualizó con `ots upgrade` el 2026-12-22 (3 atestaciones Bitcoin, bloques 981106/981112/981114; recibos de bloque verificados contra API pública). R-23 (`09e032d1…`, HEAD
`8384ffb`) fue un root intermedio antes de hacer portable la salida de
`tucker_analysis.py` (`< 1e-14` en vez del dígito de máquina 9.4e-16); su OTS se
conserva en `ots-history/`. El ancla v0.3.0 `085304e2…` también se conserva.

Publicación: tag `v0.3.1` re-apuntado a `0bc56a1` (objeto anotado `fe3fe18`; antes `e47eb0b`/merge `2895c72`) para incluir el estado de depósito y el badge; GitHub Release https://github.com/ilichb/diamond-framework/releases/tag/v0.3.1 con PDF adjunto verificado (sha256 `64d38de5…`); CI del tag re-apuntado `50964241971` PASS (41/41 salidas). Zenodo: **depositado 2026-12-21** en https://zenodo.org/records/25464249 (DOI `10.5281/zenodo.25464249`; PDF md5 `3ca4d473…`, `main.tex` md5 `8e7910ee…`). Metadatos verificados (2026-12-22): References = 20 (Cong et al. 2021 eliminado), Related works = 4 (GitHub, v0.2.3, v0.2.2 y `Is version of` el concept DOI; sin `Is new version of` duplicado).

**Tag v0.3.1 re-apuntado (2026-12-21):** de `2895c72` (snapshot previo al depósito) a `dfb8eef`/siguiente commit de `main` que contiene `README`/`CITATION` con estado “deposited” y el badge de DOI de versión `25464249`. El commit `2895c72` permanece en la historia; `main.tex`, el PDF, el ancla `a1d9a9a3…` y el DOI no cambian.

**Aclaración (2026-12-23):** el commit final del tag re-apuntado es **`0bc56a1`** (objeto anotado `fe3fe18`), no `dfb8eef`; su CI es **`50964241971`** (head `0bc56a1`). El run `50890799088` corresponde al tag anterior (`2895c72`). La frase “`dfb8eef`/siguiente commit” describe el primer re-apuntado y queda superseded por la línea anterior y por `docs/audit/evidence/2026-12-23-tag-identity.md`.
