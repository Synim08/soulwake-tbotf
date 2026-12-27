# Contraataque: primera tanda

Aprobada y programada el 26 de diciembre de 2026. Falta jugarla. Solo mejoras: las sinergias se diseñan al terminar todas las del Guerrero. Las cifras son de prueba.

## Cambio de base del parry

A petición del usuario: un parry acertado sigue parando **todos** los golpes que caigan en el resto de su ventana, no solo el primero. Cada atacante queda aturdido y recibe los efectos sobre él (hielo, agua, marca), pero lo que ganas tú (estamina, maná, racha, cuenta de parrys) se da una vez por parry.

## Mejoras

| Mejora (id) | Tipo | Rango 1 | Rango 2 | Rango 3 |
|---|---|---|---|---|
| Tambaleo (`stagger`) | Defensiva | El parry aturde 0,5 s a los pegados al atacante | Llega más lejos y dura 0,8 s | Además los empuja |
| Ojo atento (`keen_eye`) | Defensiva | Ventana un 30 % más larga; cuesta 16 de estamina | 50 % más larga | Tiempo frenado: al acertar, los enemigos cercanos van a media velocidad 1 s |
| Reflejo (`reflex`) | Defensiva | Una vez por sala, un golpe se para solo | Se recarga cada 20 s | Además das la réplica sola |
| Segunda intención (`second_intent`) | Defensiva | Tras fallar un parry, un reintento sin espera | El reintento no gasta estamina | Si acierta, aturde el doble |
| Réplica de rayo (`storm_riposte`) | Ofensiva, pide agua | Si el atacante está mojado, la réplica descarga un rayo que salta entre mojados | El rayo pega un 50 % más | Además aturde 0,5 s |
| Racha de duelista (`duelist_streak`) | Ofensiva | +25 % a la réplica por cada parry sin recibir daño, hasta +75 % | Hasta +125 % | Un golpe quita solo una marca |
| Savia robada (`sap_steal`) | Recurso | Cada parry da 6 de maná | 10 | Además cura 1, hasta 8 por sala |
| Réplica en abanico (`fan_riposte`) | Ofensiva | La réplica corta a media vuelta y alcanza a todos | En círculo | Si derrota, puedes dar otra enseguida |

El rango 3 propuesto para Ojo atento (parar todos los golpes de la ventana) pasó a la base, y se eligió **Tiempo frenado**.

Decisiones al programar: el reintento de Segunda intención caduca a los 0,6 s; el rayo sale con 8 de daño y salta con 6; Tambaleo no afecta a élites ni jefes; Réplica de rayo cuenta como mojado a quien lo estaba al parar (así funciona con Parry gélido); Tiempo frenado llega a 150 de distancia, marca el área con un borrón morado y pone una gota morada junto a cada frenado. Como frena todo el ritmo del enemigo, el parado también tarda más en salir del aturdimiento.

Limitaciones: el arco abierto de Réplica en abanico solo se dibuja con la espada; con mazo y lanza pega igual pero se ve como antes.

Las expediciones empezadas conservan su reparto (versión 18 del guardado).
