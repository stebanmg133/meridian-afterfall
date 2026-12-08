# Meridian: Afterfall

Shooter original en primera persona para navegador, ambientado en un valle montañoso al amanecer. La misión local consiste en abrirse paso hasta una estación de comunicaciones y recuperar su repetidor.

También incluye **Inkbound Frontier**, la aventura FPS de Godot. [Jugar Inkbound Frontier en el navegador](https://stebanmg133.github.io/meridian-afterfall/godot/) · el proyecto editable está en [`godot/`](godot/). La publicación de GitHub Pages genera ambas versiones automáticamente. El cooperativo Godot usa cuentas Firebase y salas con código; las salas Godot y las del juego Babylon se mantienen separadas.

## Dirección del juego

La composición toma como referencia el video de campaña compartido: aproximación a una base industrial desde un terreno natural amplio, siluetas de montaña y bosque, combate en primera persona y una interfaz compacta. La investigación sobre la campaña de Halo Infinite también orientó ideas generales como explorar un territorio abierto, recuperar puestos y usar un objetivo visible para guiar el avance.

El juego tiene identidad y recursos propios: Meridian, Lumen Ridge, la Liga del Crisol, el repetidor, sus personajes, armas, interfaz y geometría. No incluye contenido audiovisual, nombres, mapas, modelos ni marcas de Halo.

## Qué se puede jugar

- Recorrer un valle ampliado con caminos laterales, bases industriales, vegetación procedural, hierba y grava, terreno con textura y relieve, iluminación de amanecer y suavizado de bordes.
- Elegir entre tres mapas: la Cuenca Lumen, el Bosque Sombra y un glaciar con coberturas y refugios.
- Jugar campaña, supervivencia, arena, tanque M-90, la torreta V-3 visible en el escenario, cooperativo online contra robots o PvP online en el bosque sin bots. Las salas usan internet y Firebase; no son partidas LAN locales.
- Caminar, correr, saltar más alto, agacharse, deslizarse, avanzar cuerpo a tierra como francotirador y usar un impulso con enfriamiento. Las torres de vigilancia tienen escaleras y una subida animada.
- Empezar cada combate a pie sin armas: golpear con los puños y buscar el alijo visible cerca del punto de inserción. Recoger con **G** para equipar el arma y reponer munición.
- Recoger diez armas originales: rifle de asalto, subfusil, rifle de ráfaga, carabina, escopeta, lanzador, DMR y dos francotiradores distintos, además de la pistola. Cada una tiene modelo, munición, mira y comportamiento propios; también hay granadas, recargas y botín de armas de robots. En el bosque puedes elegir una recogida inicial y seguir empezando desarmado.
- Avanzar por la campaña de dos encuentros: el Warden abre el portón, entra con una caída de impacto y cambia a una fase de sobrecarga a mitad de vida. En supervivencia aparece un jefe cada cinco oleadas.
- Ver la barra de vida de cada robot de forma permanente. Los enemigos caminan y atacan con animaciones, se estremecen con los impactos y desprenden chispas. En el PvP, cada rival muestra nombre y vida. El núcleo, las luces de alarma y la cámara refuerzan la entrada y la derrota del jefe.
- Un clic derecho activa o quita el apuntado; puedes disparar con la mira activada. El campo de visión se acerca y cada arma alinea su mira; los rifles de precisión abren una mira telescópica y la rueda del ratón ajusta el zoom. Los impactos quitan salud y muestran barras, destellos y chispas de la armadura robótica.
- Usar el HUD de blindaje y salud, radar, munición, tiempo y objetivo.
- Pausar la campaña, reiniciar y ver el resultado de la misión.

Los disparos, recargas, impactos y señales usan efectos visuales propios y tonos sintetizados por el navegador. El terreno usa una textura procedural generada localmente.

## Tecnología

Babylon.js 8 aporta escena, cámara y renderizado WebGL; TypeScript y Vite gestionan el código y el servidor web. El escenario y los personajes se construyen con geometría procedural para que el proyecto funcione sin descargar recursos artísticos de terceros.

## Ejecutar localmente

Requiere Node.js compatible con Vite 7 y npm.

```bash
npm install
npm run dev
```

Abre la dirección local que muestre Vite. Para compilar y servir la versión de producción:

```bash
npm run build
npm run preview
```

## Cuentas, salas y GitHub Pages

El proyecto incluye registro e inicio de sesión con nombre de jugador y contraseña, además de salas cooperativas con código mediante Firebase Realtime Database. Firebase usa un identificador interno no entregable derivado del nombre; el jugador no necesita proporcionar correo. Como no se recopila correo, no hay recuperación de contraseña. Cada amigo crea su cuenta, el anfitrión crea una sala y comparte el código. En **Cooperativo online**, el grupo lucha contra robots; en **Bosque PvP online**, cada participante empieza sin armas, elige el arma que encontrará al aparecer y se enfrenta a otros jugadores sin bots. En ambos casos todos entran a través de internet y Firebase, no de una LAN local.

La página de GitHub Pages es estática. Firebase proporciona el servicio de cuentas y sincronización. Antes de publicar:

1. Crea un proyecto Firebase, registra una aplicación web y habilita **Authentication → Correo/contraseña** (Firebase necesita este proveedor internamente, aunque el juego solo pide nombre de jugador).
2. Crea **Realtime Database** y publica las reglas de [`database.rules.json`](database.rules.json) en la pestaña Rules.
3. En Firebase Authentication → Settings → Authorized domains, añade el dominio `USUARIO.github.io`.
4. Copia [`.env.example`](.env.example) a `.env.local` y completa los cinco valores de configuración de la aplicación web Firebase.
5. En el repositorio GitHub, abre Settings → Secrets and variables → Actions → Variables y crea las mismas cinco variables `VITE_FIREBASE_*`.
6. En Settings → Pages elige **GitHub Actions**. El flujo [`.github/workflows/deploy.yml`](.github/workflows/deploy.yml) compila y publica al subir a `main`.

Sin configuración Firebase, el proyecto solo ofrece una vista local de desarrollo y no crea cuentas ni salas. El flujo de GitHub Pages detiene la publicación si faltan variables, para evitar mostrar un formulario de acceso que no funcione. La configuración web Firebase aparece en el código del navegador; las reglas de Realtime Database son las que limitan el acceso a salas y miembros. El anfitrión del navegador coordina el estado de la partida, así que este prototipo cooperativo está pensado para partidas privadas entre amigos y no incorpora protección anti-trampas de servidor dedicado.

## Controles

- **WASD:** moverse; en el tanque, conducir
- **Ratón:** apuntar y girar la torreta
- **Clic izquierdo o F:** disparar
- **Clic derecho:** activar o quitar la mira
- **1–0:** cambiar a un arma que ya hayas recogido
- **G:** recoger arma cercana
- **R:** recargar
- **Mayús:** correr
- **C:** agacharse/deslizarse
- **X:** avanzar cuerpo a tierra
- **Q:** lanzar granada
- **T:** subir o bajar de una torre cercana
- **Rueda del ratón mientras apuntas:** acercar o alejar el zoom
- **Espacio:** saltar
- **E:** impulso cinético
- **Esc:** pausar

## Referencias consultadas

- [Video de campaña compartido](https://youtu.be/HZtc5-syeAk)
- [Halo Infinite — campaña, Halo Waypoint](https://www.halowaypoint.com/en/halo-infinite/campaign)
- [Halo Infinite — inventario oficial de armas, equipo y vehículos](https://support.halowaypoint.com/hc/en-us/articles/6882880281364-Halo-Infinite-Weapon-Equipment-and-Vehicle-Inventory)
- [Welcome to Halo Infinite, Halo Waypoint](https://www.halowaypoint.com/news/welcome-to-halo-infinite)
