# INKBOUND FRONTIER — Plan de desarrollo

## Estado inicial

- Motor: Godot 4.7.2, renderizador GL Compatibility.
- Escena principal: `main.tscn`; la lógica 3D está concentrada principalmente en `scripts/game_3d.gd` y el HUD en `scripts/hud_3d.gd`.
- Sistemas existentes: historia de tres niveles, supervivencia por oleadas, parkour, seis armas, salud y escudo, granadas, cuatro clases de enemigos, escondites, puertas, herramientas, acertijos, coleccionables y ajustes persistentes de control/cámara.
- Presentación existente: geometría y personajes construidos en tiempo de ejecución con primitivas, shaders propios de tinta y película, luces dinámicas y audio WAV original. No hay modelos 3D, esqueletos/animaciones importados ni grabaciones narrativas en la carpeta del juego.
- La IA original tenía variaciones de velocidad, ataques y aturdimiento, pero perseguía en línea recta y disparaba a través de paredes.
- La primera carga de la escena principal y el arranque headless no dieron errores en Godot 4.7.2.
- La comprobación de cierre headless sí deja un aviso del reproductor WAV de ambiente; se añadió parada explícita al salir, pero Godot todavía informa que conserva el playback al cerrar de inmediato. Queda anotado para investigar durante estabilidad/audio.
- El video de referencia mencionado en la solicitud no estaba disponible entre los archivos adjuntos ni dentro de las carpetas del proyecto examinadas.
- La grabación de pantalla del 7 de diciembre sí quedó disponible después: muestra antebrazos que cubren gran parte de la zona baja, un arma de silueta rectangular y enemigos que pueden perderse detrás de pilares. El texto visible en la ventana de Codex dentro de la grabación se toma como contenido de pantalla, no como una nueva instrucción.

## Etapas

1. **Análisis y estabilidad:** inventario de sistemas, referencias, errores de carga y puntos de riesgo. Mantener el juego existente y registrar las limitaciones de recursos.
2. **Arte, iluminación y escenarios:** reforzar la lectura de materiales y la atmósfera industrial de tinta con cambios medibles y compatibles con GL Compatibility; evitar multiplicar luces con sombra sin medir su coste.
3. **Jugador, armas y combate:** animaciones de manos/armas, recarga con estados claros, retroceso y respuesta diferenciada por arma.
4. **Enemigos:** pasar de persecución directa a estados de alerta, búsqueda y combate; mejorar navegación y siluetas sin depender de recursos inexistentes.
5. **Terror y exploración:** eventos ambientales legibles, audio direccional, pistas espaciales y encuentros que integren tensión con las mecánicas.
6. **Historia y niveles:** objetivos secundarios, registros, coleccionables y continuidad narrativa sin interrumpir el ritmo.
7. **Interfaz, audio y accesibilidad:** opciones reales de audio/video, controles legibles y retroalimentación consistente.
8. **Optimización y validación:** perfilar los niveles, recorrer las transiciones, revisar el HUD y las interacciones, y corregir errores encontrados.

Al cerrar cada etapa se anotarán los cambios, se ejecutarán las comprobaciones que correspondan y se mantendrá una lista explícita de trabajo pendiente. Las referencias nombradas sirven como guía de sensaciones; diseños, personajes, mapas, sonidos e interfaz seguirán siendo originales.

## Trabajo iniciado: iluminación del taller

La etapa 2 agrega balizas rojas de emergencia con parpadeo y un shader de tinta húmeda con reflejo y ondulación. Las balizas se limitan al taller inicial y el foco de cámara no agrega sombras propias. El shader de tinta tipo papel usa manchas y fibras procedurales en coordenadas del mundo, proyectadas según la cara para conservar un tamaño coherente en cajas y paredes. No reemplaza geometría ni sistemas existentes. Capturas OpenGL del menú, combate y ajustes se revisaron a 1600×900; faltan proporciones alternativas y una partida jugada completa.

## Trabajo iniciado: enemigos y visibilidad

La solicitud de seguimiento indica que algunos enemigos se quedan quietos y cuesta acertarles. Se añadió dirección local para rodear obstáculos, estados de combate/búsqueda/patrulla, memoria temporal del último lugar visto e investigación de disparos escuchados. La recuperación de atascos ahora sostiene el desvío más tiempo y conserva avance hacia el jugador. El apuntado acepta un margen pequeño alrededor de la cápsula real del enemigo; una comprobación hacia el blanco mantiene las paredes como bloqueo. Pruebas aisladas verifican movimiento, estados, impactos ligeramente fuera del centro y que las paredes impiden acertar. Falta validar el comportamiento durante un recorrido completo con renderizado.

El seguimiento visual no vacía ya el diccionario de estado del enemigo: el foco del HUD mantiene una copia y una prueba confirma que los datos de IA y salud permanecen durante el combate. El bruto ahora es más ancho y lleva placas grandes; el guardia adopta una silueta más estrecha, ojo único y sensor superior. La revisión OpenGL confirma que los arquetipos se distinguen a distancia de combate; el jefe se mantiene oculto hasta que se activa su encuentro.

## Trabajo iniciado: presentación en primera persona

La grabación sirve como evidencia de que brazos y arma ocupaban demasiado espacio. Se redujeron y bajaron de nuevo; una captura OpenGL a 1600×900 confirma que despejan la mira y que el enemigo enfocado se identifica. También hay apuntado con reducción de FOV, destello de boca sincronizado, balanceo de recarga y confirmación de impactos/eliminaciones. Falta revisar varias resoluciones y recorrer el juego con entradas reales.

El remachador muestra un volante y pistón lateral; el rociador, su depósito y tubo de alimentación; la ráfaga de papel, rodillos gemelos. El rifle de precisión y la escopeta conservan su mira elevada y sus dos cañones. Una captura OpenGL comparó las seis armas y una prueba verifica que todas siguen reconstruyéndose con las mismas definiciones de daño, cargador y cadencia.

Cada arma también dispara un efecto WAV original diferente. Los seis sonidos se sintetizaron para sus perfiles de cadencia y tono, se mezclan con el control de efectos y una prueba verifica el clip que reproduce cada disparo.

## Progreso funcional

- **Caídas y flujo de partida:** si el jugador cae por debajo del nivel, vuelve al último suelo firme, recupera la cámara y recibe daño leve; aplica a historia, supervivencia y parkour. La pausa ahora ofrece continuar, reiniciar el nivel actual y volver al menú. Reiniciar conserva los registros archivados y el progreso de otros niveles; falta validar estas acciones durante una partida completa con teclado y ratón.
- **Puertas y salidas:** las puertas de los cuartos ahora empiezan cerradas y con colisión activa; al abrirlas, se aparta la hoja y se desactiva la colisión. Cada salida de historia tiene una barrera física ligada al objetivo y un portal de cruce que carga la siguiente zona al atravesarlo. Falta recorrerlo con entradas reales.
- **Techos y máquina final:** los tres niveles de campaña tienen techo con colisión; la sala del teatro suma una retícula de vigas con la prensa de tinta montada arriba.
- **Final del capataz:** el capataz persigue al jugador por el puente largo; al llegar ambos a la mitad, la prensa cae sobre él sin voltearlo. El puente permanece entero para que el jugador complete el cruce. Al llegar a la otra orilla, caen juntos el capataz, la prensa y todas las piezas del puente; el jugador alcanza entonces el portal. El puente derrumbado se conserva al continuar. La prueba verifica el punto del impacto, el cruce, el derrumbe, el guardado y el portal; falta recorrerla con entradas reales.
- **Combate:** el HUD confirma impactos; la prueba aislada confirma que un disparo central daña al enemigo bajo la mira.
- **Interfaz y audio:** el menú de pausa ahora controla y guarda volumen principal, brillo, sensibilidad, campo visual, resolución de ventana, inversión vertical, balanceo y filtro; la página de controles permite reasignar y restaurar teclas.
- **Mezcla dinámica:** dos capas musicales originales se cruzan por cercanía/estado de enemigos, jefe y salud; se pueden ajustar música, efectos y ambiente por separado.
- **Navegación enemiga:** una cuadrícula A* toma muestras de suelos y obstáculos del mundo y se reconstruye al cambiar de nivel; el muestreo cede tiempo entre lotes para evitar bloquear un cuadro. Los enemigos trazan rutas globales y las corrigen localmente. Se corrigió una referencia compartida entre el enfoque del HUD y el diccionario de IA que borraba el estado del enemigo al siguiente cuadro. Una prueba mantiene el blanco enfocado durante varios cuadros y confirma que sigue vivo, se mueve y recibe daño. La ruta todavía no cubre navegación vertical entre pisos o puentes.
- **Accesibilidad y video:** controles reasignables desde pausa (al ocupar una tecla, se intercambian las acciones) con botón para restaurar los valores originales; brillo, resolución de ventana en tres tamaños, pantalla completa, filtro de tinta, subtítulos de eventos ambientales y ajustes persistentes. Falta revisar otras resoluciones y proporciones con el renderizador gráfico.
- **Historia/exploración:** el taller tiene tres registros originales interactivos con tomas ambientales espaciales, transcripción y estado archivado. «Continuar» restaura posición, cámara, salud, escudo, arma, munición, granadas, carretes, reparaciones, puertas, objetos recogidos y el estado de enemigos vivos; las bajas permanecen derrotadas. Guarda al pausar, al completar interacciones importantes y cada 15 segundos durante la historia.
- **Modos:** las comprobaciones confirman que el estado persistente de historia no modifica supervivencia ni parkour.
- **Pruebas ejecutadas:** importación del editor; arranque headless; pruebas aisladas de navegación/línea de visión, estados de IA, distinción de siluetas y foco persistente, asistencia de apuntado con paredes, daño, geometría y sonidos de las seis armas, controles reasignables/restaurables, resolución, brillo, audio, subtítulos, música, registros, persistencia/reanudación y final de campaña. Movie Maker con OpenGL real capturó menús, combate, armas y ajustes a 1600×900; la captura del combate promedió 22 ms de GPU incluyendo grabación. Varias pruebas breves al cerrar dejan avisos de objetos/audio retenidos. El renderizador dummy no sirve para Movie Maker en esta escena. Falta jugar con teclado/ratón y recorrer los tres niveles.

## Pendiente antes de cerrar todas las etapas

- Recorrer historia, supervivencia y parkour con teclado/ratón; comprobar puertas, jefes, caídas, transiciones, ajustes y la vista del arma en varios tamaños.
- Mejorar modelos y animaciones con recursos originales; la carpeta aún no contiene mallas esqueléticas, animaciones importadas ni voces actuadas para los registros.
- Completar opciones gráficas/accesibilidad y revisar audio espacial; faltan mediciones de rendimiento en los niveles más poblados.
- El archivo de guardado no es transaccional ni tiene varias ranuras; falta comprobar recuperación ante datos dañados e interrupciones durante la escritura.
- Las partidas todavía reconstruyen la escena al cargar. La navegación global es planar y necesita una solución de varios pisos para perseguir entre niveles de altura distintos.
- Las tomas de terminal son efectos espaciales originales, no voz. Personajes y efectos actuales se construyen con primitivas y audio sintetizado; aún no son recursos AAA terminados.
