# Especificación de producto
## Objetivo
Juego de gestión de viveros con plantas ornamentales reconocibles, reproducción, descubrimiento de variedades y comercio virtual. Primera plataforma Android; mercado internacional eventual, idioma inicial español. Monetización inicial únicamente con anuncios voluntarios recompensados; compras reales, multijugador, subastas y mercado entre jugadores quedan para fases posteriores.

## Experiencia inicial
100 monedas virtuales, 4 espacios de cultivo, una regadera gratuita. Filodendro verde como primera planta accesible. Ciclo comprar material vegetal → plantar → regar/fertilizar → crecer → vender o reproducir → reinvertir. Una moneda virtual. Etapas semilla/esqueje, brote, joven, adulta. Variables humedad, luz, nutrientes y salud (escala 0–100 propuesta). No usar tiempos botánicos reales: son tiempos comprimidos de juego. Permitir progreso sin gastar dinero real.

## Catálogo
20 variedades, 5 grupos; valores exactos en catalog.json. Cuatro niveles de rareza: común, poco común, rara, legendaria. Correspondencia por orden del catálogo es propuesta; validar desbloqueos. Los precios de catálogo son fijos para plantas base; multiplicadores genéticos se aplican a nuevas variedades, sin duplicar bonificación de rareza ya incluida en el catálogo. Material de compra debe corresponder al método de propagación; no todas son semillas.

## Tienda
Fertilizantes: crecimiento 10 monedas, reduce 20% del tiempo restante; revitalizante 15, recupera 25 puntos de salud; floración 25, mejora probabilidad de floración (magnitud pendiente); premium 50, reduce 40% tiempo restante y recupera 15 salud. Limitar aplicaciones por etapa, evitar acumulación abusiva; reglas exactas pendientes. Fertilizante de crecimiento disponible también por anuncio voluntario.
Macetas: plástico 5, reutilizable, retiene humedad; barro 15, mayor evaporación, útil para cactus y adenium; cerámica esmaltada 30, conserva humedad, +10% valor de venta si se vende junto con maceta; inteligente 100, riego automático. Tamaños pequeño, mediano, grande y trasplantes; precios por tamaño pendientes. Definir claramente propiedad y devolución de macetas al vender.
Sustratos por porción: tierra orgánica 5, fibra de coco 8, perlita 10, arena gruesa 5, corteza de pino 12, humus de lombriz 15. Mezclar proporciones, calcular compatibilidad 0–100 por especie; cactus/adenium necesitan drenaje rápido, monstera/filodendro aireación y humedad moderada. Recetas, tamaño de porción, consumo y fórmula pendientes. Asegurar mezcla básica asequible con 100 monedas iniciales; evitar bloqueo económico. Todos los efectos son mecánicas ficticias, no recomendaciones hortícolas exactas.

## Genética
Asexual: esquejes, hojas, división de rizomas, hijuelos según especie. Descendientes generalmente similares a progenitor; no garantizar conservación de variegación. Monstera y filodendro: esqueje con nudo; zamioculca: hoja/rizoma; Mammillaria elongata: hijuelos y semillas, formas crestadas vegetativas según corresponda; Adenium obesum: polinización y semillas como sistema sexual inicial. No cruzar grupos incompatibles. Empezar cruces sexuales con adenium; otros cruces requieren reglas y validación posterior. Rasgos: color, tamaño, forma, variegación, velocidad de crecimiento, resistencia a enfermedades, capacidad reproductiva. Implementar herencia virtual reproducible con semilla aleatoria en pruebas, sin afirmar exactitud genética real. Cruce blanco/rojo puede producir blanco, rojo, rosado o combinaciones como simplificación lúdica. Distribución de mutaciones: 95% ninguna, 4% poco común, 0.9% rara, 0.1% extraordinaria. No son probabilidades naturales. Guardar progenitores, rasgos y descubrimientos; permitir nombrar nueva variedad, registrar en enciclopedia y reproducir/vender. Definir límites y prevención de inflación por clonación antes de lanzamiento.

## Economía
Venta directa, pedidos especiales de clientes virtuales y venta de descubrimientos genéticos. Multiplicadores para nuevos híbridos: común x1, poco común x1.5, raro x3, legendario x8. Pedidos pagan prima (pendiente). Balancear costos completos de insumos y rentabilidad; simular progresión inicial, evitar que anuncios sean obligatorios. No confundir monedas virtuales con dinero real.

## Progresión
1 Principiante: 4 espacios, herramientas básicas, 100 monedas.
2 Jardinero: 8 espacios, nuevas variedades, mejores fertilizantes.
3 Viverista: 16 espacios, invernadero, reproducción especializada.
4 Especialista en genética: 32 espacios, laboratorio, variedades raras.
5 Empresario botánico: 64 espacios, automatización y pedidos de alto valor.
Experiencia por cultivar, vender, reproducir y descubrir; misiones diarias y catálogo. Umbrales XP y costes de ampliación pendientes. Implementar primero niveles iniciales y dejar sistema extensible.

## Interfaz
Vertical para móvil, 2D isométrico, tropical, relajante, semirrealista. Referencia visual concept.png. Barra superior monedas, nivel/XP, notificaciones. Navegación inferior Vivero, Tienda, Genética, Colección, Mercado. Al tocar planta: salud, etapa, tiempo restante, regar, fertilizar, trasplantar, reproducir, vender según disponibilidad. Animaciones y representaciones diferenciadas por variedad y etapa. Texto legible, iconos con etiquetas, adaptación a pantallas y contraste. La imagen es concepto avanzado: no implica empezar con vivero grande ni todas las funciones visibles.

## Monetización y publicación
AdMob anuncios recompensados opcionales: fertilizante, acelerar cultivo, duplicar ingresos de venta. Límites diarios y magnitudes pendientes; confirmar recompensas por callback, evitar duplicación, sin anuncios forzados en MVP. Prototipo debe funcionar sin red; no otorgar recompensa de anuncio real si no se completa. Integración Godot Android mediante complemento compatible con versión del motor, verificar mantenimiento/licencia. En desarrollo usar IDs de prueba. Revisar privacidad, consentimiento, edad objetivo, políticas Google Play, Data Safety y requisitos vigentes antes de publicar. Usuario debe abrir/verificar cuentas, facilitar IDs públicos, firmar y autorizar publicación; no almacenar llaves privadas en GitHub. Google Play Console tiene tarifa de alta históricamente $25, verificar al registrarse. Requisitos de pruebas y pagos AdMob dependen de cuenta/país y deben verificarse. APK para instalación de prueba, AAB firmado para tienda. No prometer ingresos ni aprobación.

## Criterios de aceptación MVP
- Nueva partida con saldo 100 y 4 espacios; compra, siembra, cuidado, crecimiento y venta funcionales; sin saldo negativo ni duplicación de objetos.
- Guardado y restauración tras cerrar app; crecimiento offline con protección razonable ante cambios del reloj.
- Catálogo de 20 plantas y 5 grupos con datos correctos.
- Cruces compatibles, probabilidades verificadas y registro persistente de descubrimientos; reproducción asexual según especie.
- Tienda, misiones, pedidos y niveles iniciales funcionales; navegación vertical usable.
- Publicidad simulada claramente diferenciada de producción; no bloquear juego sin conexión.
- Pruebas automatizadas de economía, crecimiento, inventario, genética, guardado y recompensas; prueba en dispositivo Android antes de publicar.

## Decisiones aún abiertas
Nombre comercial definitivo y disponibilidad de marca; versión exacta Godot y complemento AdMob; estilo final de recursos; balance de precios, XP, recetas, límites de fertilización/anuncios, probabilidades de herencia por rasgo, reglas de enfermedad, progreso offline y política de edad. Codex puede proponer valores configurables para prototipo, documentándolos y solicitando aprobación antes de lanzamiento. No existe código funcional previo en este paquete.
