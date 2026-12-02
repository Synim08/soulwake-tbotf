# Esencias elementales

Diseño acordado el 2 de diciembre de 2026. Primera tanda de la [herrería](2026-12-02-herreria-design.md) (orden revisado): las esencias pagan los añadidos Fuego, Agua y Viento, así que se empiezan a juntar antes de que exista la herrería.

## Reglas

- Tres esencias: **fuego**, **agua** y **viento**.
- Cada enemigo que muere suelta la de su estado: **fuego** si muere quemado, **agua** si muere mojado, **viento** si muere hasta 1,5 s después de que lo alcance la ráfaga del Corte de vendaval (decidido por el usuario tras probar: exigir que el rayo diera el último golpe lo hacía casi imposible). Si cumple varias, suelta cada una.
- Se recogen **solas** (decidido por el usuario): entran en la mochila al morir el enemigo, con un «+1 fuego» flotante del color del elemento.
- Viajan **en riesgo** como la madera: al extraer o vencer van al almacén; si Caelan cae, se pierden.
- Se guardan con la expedición y se conservan al reanudar. Los guardados anteriores empiezan con cero.
- La mochila del HUD las muestra junto a la madera y el mineral; la línea del almacén del pueblo, como el mineral.

- **Caída segura, no por porcentaje** (decidido por el usuario): la regla se aprende y el total por expedición se puede medir. El precio de los añadidos se fija después de jugar con ese total. Si sobran, antes que el azar: una esencia por enemigo o solo en combates.

## Arreglo necesario

Hoy, cuando la quemadura mata a un enemigo, `_damage_enemy_with_element` borra su estado «quemado» antes de `_register_defeats`. La esencia se decide antes de ese borrado.

## Fuera de esta tanda

- La animación de las esencias volando al almacén (como `_madera_al_almacen`): se añade si la herrería la pide.
- Gastarlas: llega con la herrería.

## Enfoques considerados

- **Solas (elegido):** claras y sin castigar pelear lejos.
- **Pasar por encima, como los cristales de experiencia:** más visibles en el mundo, pero se pueden perder en mitad de una pelea y piden un tipo nuevo de botín.

## Lo que decide quien lo construya

El tope de esencias por expedición y en el almacén para validar guardados, el texto exacto del HUD y los colores, dentro del estilo D35.
