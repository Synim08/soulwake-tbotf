# Berserker: tercera tanda de mejoras

Aprobada y programada el 23 de diciembre de 2026. Jugada el mismo día. Con ella: 22 de 30 mejoras propias y 9 de 12 sinergias.

| Mejora (id) | Tipo | Rango 1 | Rango 2 | Rango 3 |
|---|---|---|---|---|
| Represalia (`reprisal`) | Defensiva | Con 50 de ira, al recibir un golpe empujas a los comunes cercanos; espera 6 s | Además los aturde 0,5 s | La espera baja a 3 s |
| Rodeado (`surrounded`) | Defensiva | 8 % menos de daño por enemigo a 150, hasta 24 % | 12 %, hasta 36 % | Con 3 o más cerca, la ira no baja |
| Terror (`terror`) | Defensiva | Al derrotar, los comunes a 110 retroceden y no atacan 1 s | 1,5 s y radio 160 | También al bajar de la mitad un élite o jefe |
| Golpe final (`final_blow`) | Ofensiva | El último golpe de Espacio hace ×1,5 | ×2 | Además llega un 30 % más lejos |
| Frenesí (`frenzy`) | Ofensiva | Si Espacio derrota, 1 golpe extra | Hasta 2 | Al acabar quedas con 25 de ira |
| Arrebato (`outburst`) | Ofensiva | Espacio desde 70 de ira, con daño proporcional | Desde 50 | Si así derrotas, recuperas la mitad de la ira gastada |

Sinergias: **Furia sin fin** (Frenesí + Sed de sangre: cada golpe extra devuelve 10 de estamina), **Uno contra todos** (Rodeado + Rugido: +4 de daño por cada alcanzado) y **Todo o nada** (Arrebato + Golpe final: el último golpe no se reduce por la ira que falte).

Cambios respecto a la primera propuesta: fuera «Testarudez» (no gustó) y «Embalado» (premiaba lo que ya se hace); «Toro» cayó con Embalado.

Ajustes al programar:

- Arrebato: la resistencia al daño durante el ataque cuenta solo la ira gastada.
- Represalia se aplica al cuadro siguiente al golpe, para que el turno del atacante no pise el aturdimiento.
- El mazo tiene un solo golpe de Espacio, así que Golpe final lo potencia siempre.

Pendiente: la barra de ira solo dice «¡Ira!» al llenarse, aunque con Arrebato ya se pueda usar. «Represalia» comparte nombre con el pacto de represalia.

Las expediciones empezadas conservan su reparto (versión 16 del guardado).
