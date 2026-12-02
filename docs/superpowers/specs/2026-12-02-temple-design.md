# Temple y añadidos de stats

Diseño aprobado el 2 de diciembre de 2026. Es el paso siguiente de la [herrería](2026-12-02-herreria-design.md), una vez construida la casa y con los añadidos elementales funcionando.

## Por qué

El mineral se junta en las Laderas, pero todavía no sirve para nada. El temple le da uso. Con más huecos, combinar añadidos en la espada pasa a ser una decisión de verdad antes de cada expedición.

## Reglas

**Temple**
- «Templar · 2 mineral» abre el 2.º hueco y «Templar · 4 mineral» abre el 3.º.
- El temple solo abre huecos, no sube ningún número.

**Añadidos nuevos**
- Cada uno cuesta 4 de madera y 3 de mineral, un precio de prueba.
- **Filo:** +2 de daño en los ligeros y +4 en los pesados, igual que Filo ligero y Peso contundente.
- **Aguante:** ligeros y pesados cuestan un 20 % menos de estamina.
- **Savia:** +3 de maná por cada golpe que acierta, una vez por golpe aunque alcance a varios enemigos.

**Huecos**
- Un mismo añadido no puede ocupar dos huecos.
- Los añadidos distintos sí se combinan, también varios elementos a la vez.
- Con los huecos llenos no se puede poner otro sin quitar uno antes.
- Ponerlos y quitarlos no cuesta nada, pero solo en el pueblo y sin expedición activa.

## Guardado

- `weapon_addon`, que era un texto, pasa a ser la lista `weapon_addons`. Lo mismo vale para el estado del pueblo y para la expedición.
- El estado guarda `slots`, de 1 a 3.
- Un guardado con el campo antiguo se convierte solo, y una expedición guardada con el campo antiguo sigue cargando.

## Fuera de alcance

- Temple por arma: de momento solo existe la espada.
- Armas nuevas.

## Enfoques considerados

- **Lista de añadidos puestos (elegido):** un hueco es una plaza en la lista y el orden no importa. Es lo más simple que cubre la regla.
- **Huecos con posición fija:** solo servirían si cada hueco tuviera un efecto propio, y ninguno lo tiene.
