# Plant Genetics Tycoon

Prototipo jugable de gestión de un vivero tropical. Corre sin conexión en Godot 4.7.2 y la interfaz está diseñada para pantalla vertical.

## Cómo jugar

1. Abrí `project.godot` en Godot y presioná **F5**.
2. En **Tienda**, comprá un esqueje de filodendro verde por 10 monedas.
3. La compra se planta en un espacio libre y abre su ficha en el vivero. Deslizá hacia arriba para recorrer las mesas de dos espacios. El vivero se amplía de 4 a 8, 16, 32 y 64 espacios al subir de nivel. Tocá la planta sobre la mesa y usá **Regar**. En cinco minutos llega a adulta.
4. Vendelo por 25 monedas, o entregá la primera planta adulta en **Mercado** por 33. Usá **Genética** para reproducir plantas adultas y **Colección** para consultar el catálogo y tus cruces.

La partida se guarda automáticamente. **Mercado** incluye una recompensa de anuncio simulada y una misión diaria de riego.

## Panel del vivero

El encuadre del vivero se ajusta con **−** y **+**. El arte de prueba del paquete V1 incluye cinco familias con cuatro etapas cada una y una mesa modular. Las variedades de una misma familia comparten ilustraciones. Los nombres y el progreso de cada ejemplar aparecen al tocarlo.

El tablero diario sigue tres espacios regados, un cruce y dos ventas. Completarlo otorga 500 monedas y 10 gemas. El regalo diario da una gema. Cada gema reduce diez minutos del tiempo de crecimiento de una planta. El festival alterna días y aumenta la probabilidad relativa de mutación rara de 0,90 % a 1,17 % en cruces de juego. La misión introductoria del Mercado conserva su recompensa de 5 monedas.

## Pruebas

Ejecutá estos comandos desde la carpeta del proyecto. La importación previa prepara los recursos gráficos.

```sh
godot --headless --editor --path . --import
godot --headless --path . --script tests/prototype.gd
godot --headless --path . --script tests/interface.gd
```

## Exportar para Android

1. Instalá las plantillas de exportación para tu versión exacta de Godot desde **Editor → Administrar plantillas de exportación**.
2. Instalá un JDK completo con `javac` (se usó JDK 17) y el SDK de Android con Platform-Tools, la plataforma API 36 y Build-Tools 36.1.0. Configurá **Java SDK Path** y **Android SDK Path** en **Editor → Ajustes del editor → Exportación → Android**.
3. Abrí **Proyecto → Exportar**, elegí **Android APK** y exportá con depuración para probar en un celular. La ruta sugerida es `build/plant-genetics-tycoon.apk`.
4. Para **Android AAB**, instalá la plantilla de compilación de Android desde el menú **Proyecto** y configurá una clave de firma de lanzamiento local. Elegí el preset **Android AAB** y exportá sin depuración. Confirmá el identificador de paquete antes de publicar. Mantené la clave y sus contraseñas fuera del repositorio.

Consultá los requisitos de instalación para tu versión de Godot. [Exportar para Android](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html)

El APK de depuración está destinado a instalación directa. El AAB requiere una firma de lanzamiento para subirlo a Google Play. Probá el juego en un dispositivo Android antes de publicarlo.

## Decisiones del prototipo

- `catalog.json` conserva las 20 variedades y sus precios y tiempos originales. Una partida nueva empieza con 100 monedas, un filodendro y un adenio en etapa de brote y dos mesas libres. La bandeja inicial y la mezcla básica son gratuitas.
- Umbrales propuestos de nivel: 0, 30, 100, 280 y 650 XP. Plantar da 2 XP, vender da 8, reproducir da 5 y descubrir un híbrido da 15. Los espacios se duplican en cada nivel. La rareza se desbloquea de común a legendaria entre los primeros cuatro niveles.
- Se permite una aplicación de fertilizante por etapa. El abono de floración aumenta del 20 % al 40 % la probabilidad de flor doble en un cruce de adenios. Los tamaños de maceta se registran y tienen el mismo precio. El sustrato usa una o dos porciones y su drenaje inicial determina el valor de nutrientes. Las macetas vuelven al inventario al vender, salvo si se elige vender la cerámica con la planta.
- Cada planta adulta permite una reproducción asexual o una participación en un cruce de adenios. La reproducción asexual conserva la variedad en esta fase y cuesta el 55 % del valor de venta, con mínimo de 4 monedas. El cruce cuesta el 45 % de la suma de ambos valores, con mínimo de 12. Los híbridos parten de 50 monedas y aplican los multiplicadores de rareza de la especificación.
- El pedido introductorio paga 8 monedas adicionales una sola vez. La misión de riego paga 5 monedas diarias. El abono simulado se puede reclamar una vez al día. El día cambia a medianoche en Costa Rica.
- La partida en formato JSON v1 usa reemplazo del archivo y respaldo recuperable. El tiempo offline se limita a ocho horas por regreso. Un reloj atrasado produce cero avance offline hasta superar la última marca guardada.
- El arte del invernadero se generó para este prototipo. `concept.png` es la referencia visual del paquete original. Las plantas usan ilustraciones por grupo botánico y cambian de tamaño conforme crecen.
- Quedan pendientes de validación el balance de reproducción y cuidado, el arte y las animaciones por variedad, la integración de anuncios de prueba y la verificación en Android. La genética y el cultivo son mecánicas ficticias de juego.

## Asset Pack V2 y expansión genética

El catálogo conserva las 20 variedades originales y agrega ocho comprables. La colección puede registrar ocho resultados nuevos, además de los cruces de adenios del prototipo. Anturios se propagan por división y coleus por esquejes. Se cultivan, trasplantan y venden con las mismas reglas del vivero existente.

| Coleus | Compra | Venta | Crecimiento |
| --- | ---: | ---: | ---: |
| Verde | 12 | 30 | 15 min |
| Lima | 26 | 65 | 40 min |
| Rojo | 56 | 140 | 90 min |
| Rosado | 100 | 250 | 180 min |

Balance provisional en `expansion_v2.json`. Los cruces nuevos cuestan el 25 % de la suma de los precios de venta de los padres, con mínimo de 12 monedas. Si hay una combinación conocida, el resultado normal tiene un 70 % de probabilidad de registrarse. Una mutación rara o extraordinaria de anturio puede dar Esmeralda. Las probabilidades de mutación para estos dos grupos son 95 % ninguna, 4 % poco común, 0,9 % rara y 0,1 % extraordinaria. Un cruce consume la oportunidad de cada progenitor adulto y puede no producir un descubrimiento. La maduración del descendiente depende de los tiempos de los padres y del rasgo de velocidad. El rango de variación de los rasgos aumenta con la mutación. El primer resultado fija el nombre, linaje y rasgos de la variedad registrada. Los cruces siguientes pueden dar más material de esa variedad. La rareza multiplica una sola vez los valores base de 100 monedas para anturio y 30 para coleus. El festival histórico del juego sigue afectando los adenios.

El fondo del paquete se mantiene nítido arriba y se difumina detrás de las mesas interactivas, porque su ilustración incluye mesas. Los iconos de anturio y coleus se recortaron para quitar los rótulos del vivero y se muestran a distinta escala según la etapa. El paquete aporta la ilustración adulta de cada nueva variedad, y quedan pendientes las ilustraciones separadas por etapa. Los cinco grupos originales usan las cuatro etapas por grupo del V2. Se conservaron los iconos de misiones, eventos, logros y ajustes que no tienen sustituto en el paquete. Las láminas originales quedan en el ZIP de referencia y fuera del APK.

Las pruebas de ampliación se ejecutan con `godot --headless --path . --script tests/expansion_v2.gd`, además de las de lógica e interfaz descritas arriba.

## Arte individual por etapas

Las láminas aportan 144 sprites de etapa, uno para cada combinación de las 28 variedades comprables y ocho variedades de anturio o coleus desbloqueables. El juego monta ese arte sobre la maceta mediante sus transparencias. Los cruces de adenio eligen su apariencia adulta según sus rasgos persistentes y reutilizan temporalmente las etapas juveniles de su primer progenitor. Los cuatro grupos originales con propagación asexual pueden descubrir un ejemplar extraordinario de su propio grupo con una probabilidad de 0,1 % por propagación de una variedad base. El precio parte de la variedad común del grupo y usa el multiplicador ×8. Se mantiene la polinización de adenios, con arte propio para su resultado extraordinario. Las propuestas especiales adicionales quedan como referencia y no se asignan a nombres que no coinciden con el catálogo.

Para verificar las rutas y la restauración de un descubrimiento: `godot --headless --path . --script tests/sheet_art.gd`.

## Producción de ilustraciones independientes

El juego busca arte revisado en `art/production/<grupo>/<id>/<etapa>.png`. Los descendientes eligen la misma identidad visual durante todo su crecimiento. Mientras falte una etapa nueva, se muestra su arte anterior. Las macetas se componen aparte. El caché de composiciones se vacía al llegar a 128 entradas.

`tools/botanical_production.py` usa Python y Pillow. Conservá la carpeta de trabajo de producción para poder reanudar.
- `--work CARPETA plan` reconstruye inventario, prompts, manifiesto, pendientes y avance.
- `--work CARPETA queue` emite entradas pendientes o que deben repetirse, sin volver a generar las revisadas.
- `--work CARPETA register ID ETAPA PNG --prompt-file PROMPT` registra el original y una copia PNG RGBA de 512 × 512. Rechaza archivos sin canal alfa, con margen insuficiente o con resolución inferior a 1024 px por lado.
- `--work CARPETA proofs` compone las vistas de revisión sobre fondo claro y oscuro. Esas vistas no se exportan al juego.
- `verify`, `reject` y `error` reciben ID, etapa y una nota. El manifiesto detecta duplicados binarios. Solo se incorporan los PNG aprobados de `android/` a `art/production/`.

La herramienta prepara y registra el trabajo sin llamar a una API externa. La generación de prueba usa una imagen individual por solicitud en ImageGen. Los nombres de diseños propuestos se incluyen en el inventario de producción de arte y no se agregan automáticamente al catálogo comercial ni a las reglas genéticas.
