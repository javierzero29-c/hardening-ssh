# Hardening de SSH en Ubuntu Server, medido con CIS

Medí la seguridad de un servidor Ubuntu 24.04 con la guía CIS desde Wazuh, reforcé SSH y volví a medir para comprobar la mejora.

> Laboratorio personal en máquinas virtuales propias.

## Resultado

| Medición | Antes | Después |
|---|---|---|
| Controles de SSH aprobados | 10 de 20 | **19 de 20** |
| Puntaje CIS del servidor completo | 46% (110 de 237) | 49% (118 de 237)* |
| Entrada con contraseña | Permitida | Rechazada |

\* Medido antes de los dos últimos ajustes, `AllowUsers` y `PermitRootLogin` en el archivo principal.

**Antes:** 10 controles fallidos.

![Controles de SSH antes, página 1](capturas/02-antes-sshd-pagina-1.png)
![Controles de SSH antes, página 2](capturas/03-antes-sshd-pagina-2.png)

**Después:** queda uno.

![Controles de SSH después, página 1](capturas/09-despues-sshd-pagina-1.png)
![Controles de SSH después, página 2](capturas/10-despues-sshd-pagina-2.png)

## Qué configuré y por qué

| Ajuste | Valor | Qué evita |
|---|---|---|
| `PasswordAuthentication` | `no` | Que alguien entre adivinando una contraseña. Solo se entra con llave |
| `PermitRootLogin` | `no` | El acceso directo a la cuenta con más permisos |
| `AllowUsers` | `agentlab` | Que entre cualquier otro usuario del sistema |
| `MaxAuthTries` | `3` | Muchos intentos en una misma conexión |
| `LoginGraceTime` | `60` | Conexiones abiertas que nunca inician sesión |
| `MaxStartups` | `8:30:50` | Que saturen el servicio con conexiones pendientes. Es más estricto que el `10:30:60` de CIS |
| `PermitEmptyPasswords` | `no` | Cuentas sin clave |
| `DisableForwarding` | `yes` | Usar el servidor como puente hacia otros equipos |
| `ClientAliveInterval` y `ClientAliveCountMax` | `30` y `3` | Sesiones colgadas: se cortan tras unos 90 segundos sin respuesta |
| `Banner` | `/etc/issue.net` | Muestra un aviso legal sin revelar la versión del sistema |

También dejé `/etc/ssh/sshd_config` con permisos `600`, para que solo root pueda leerlo.

La configuración está en [00-hardening.conf](configuracion/00-hardening.conf). La apliqué con un [script de Bash](configuracion/hardening-ssh.sh), hecho con ayuda de IA, que muestra los cambios antes de hacerlos, retira la configuración si es inválida, no desactiva las contraseñas si falta la llave y permite deshacer todo.

## Cómo lo hice sin quedarme afuera

1. Medí el estado inicial en Wazuh.
2. Creé una llave ed25519 con passphrase y probé que entraba con ella.
3. Apliqué los cambios sin cerrar la sesión abierta.
4. Probé desde otra ventana que la llave funcionaba y la contraseña no.
5. Volví a medir.

![Entra con la llave y rechaza la contraseña](capturas/04-entra-con-llave-y-rechaza-contrasena.png)

Comprobé los valores que SSH realmente usa con `sshd -T`, no solo los escritos en el archivo:

![Valores activos](capturas/06-root-y-usuarios-permitidos.png)

## Problemas que resolví

**`PermitRootLogin` seguía fallando aunque estaba bien configurado.** El valor activo era `no`, pero la regla de Wazuh exige además que la línea esté en `/etc/ssh/sshd_config`, y yo la tenía en un archivo de `sshd_config.d`. La agregué también ahí y el control quedó aprobado.

## Limitaciones

- Falta el control de `MACs`: hay que quitar algoritmos de verificación antiguos.
- Trabajé solo SSH. El resto de los controles CIS del servidor sigue pendiente.

## Uso de IA

Me ayudé con IA (Claude) para aprender y avanzar en este proyecto:

- **Con ayuda de la IA:** la estructura del script (respaldo, validación y deshacer), las explicaciones y el borrador de este README.
- **Lo que hice yo:** elegir y escribir los valores de cada ajuste, crear la llave, aplicar los cambios en el servidor, probarlos y medir el antes y el después.

## Qué aprendí

- El puntaje no lo cuenta todo. Desactivar las contraseñas es la mejora más importante y no suma en los 20 controles de SSH.
- Que un control falle no siempre significa que el sistema esté inseguro. Hay que revisar qué está midiendo la herramienta.
