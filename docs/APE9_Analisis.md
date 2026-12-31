# APE 9 · Contenedores y máquinas virtuales

## Elección para SkyDish

Un contenedor ejecuta procesos aislados sobre un núcleo compartido. Una máquina virtual (VM) recibe hardware virtual de un hipervisor y arranca su propio sistema operativo. En este equipo Docker Desktop ejecuta contenedores Linux sobre un entorno Linux virtualizado. Las dos técnicas pueden coexistir.

| Criterio | Contenedores | Máquinas virtuales |
| --- | --- | --- |
| CPU y memoria | Comparten núcleo. Cada servicio añade sus procesos y bibliotecas. Sin límites pueden competir por RAM y CPU. | Cada invitado mantiene núcleo y servicios del sistema. Permite asignar recursos por VM, con mayor coste base habitual. |
| Disco y arranque | Las imágenes pueden compartir capas y arrancan procesos directamente. La descarga inicial y la preparación de datos añaden tiempo. | El disco incluye el sistema invitado. Las plantillas y discos diferenciales reducen duplicación. Arrancar el invitado suele tardar más. |
| Aislamiento | Espacios de nombres separan procesos y redes. Los grupos de control permiten limitar consumo. Una falla del núcleo compartido puede afectar a varios servicios. | Núcleos independientes permiten separar cargas y versiones de sistema. El hipervisor y el host siguen siendo componentes compartidos. |
| Seguridad | Imágenes mínimas y usuarios sin privilegios reducen los componentes expuestos. Exigen cuidar permisos, montajes, secretos y actualizaciones de las bases. | Una VM ofrece una frontera adicional para cargas de distinta confianza. Requiere mantener el sistema invitado y la capa de virtualización. |
| Portabilidad | La imagen incluye el entorno de usuario. Necesita arquitectura y núcleo compatibles. Datos y secretos se trasladan por separado. | Puede transportar un sistema completo, incluso con requisitos de núcleo propios. El formato del disco y los controladores pueden requerir conversión. |
| Escalabilidad | Es posible replicar servicios de forma independiente si se resuelven balanceo y estado compartido. | Se pueden clonar instancias y usar grupos de escalado. La unidad de escalado suele ser mayor y necesita más aprovisionamiento. |
| Operación | Compose permite reproducir varios procesos con un archivo. El diagnóstico requiere correlacionar red, registros y volúmenes. | Facilita alojar aplicaciones heredadas con dependencias de sistema. Aumenta el número de sistemas que administrar. |

Para esta práctica conviene Compose porque separa los ciclos de actualización del cliente, gateway y API. El volumen de MongoDB sobrevivió al reinicio. Una avería del disco aún podría causar pérdida de datos y hace falta una copia de respaldo independiente. Para replicar restaurant se necesitaría almacenamiento compartido de imágenes. Para order habría que coordinar Socket.IO entre réplicas. Los puertos fijos publicados impiden duplicar directamente esos contenedores en el mismo host.

Una VM dedicada sería razonable para un componente que requiera otro núcleo o una frontera de confianza distinta. La reducción del 96,02 % compara dos imágenes del mismo frontend. No se midieron VM, latencia, RAM, CPU ni costes de nube. Por tanto, la tabla expresa diferencias de diseño y no resultados de un benchmark.

## Principios aplicados

- **Solidaridad.** Una guía reproducible y una opción de pago en caja permiten que los compañeros practiquen sin compartir cuentas ni contratar servicios externos.
- **Transparencia.** Se documentan el puerto alternativo, la fórmula del ahorro, los comandos y los límites de las verificaciones.
- **Responsabilidad.** Se conservan los volúmenes, se restringe la publicación al equipo local y se mantienen las credenciales fuera de las capturas. Antes de reiniciar hay que coordinar la interrupción con quienes estén usando el sistema.
- **Honestidad.** Se distinguen los resultados observados de los esperados. Un HTTP 200 de salud acredita conectividad, pero no certifica el flujo completo de pedidos ni pagos.
