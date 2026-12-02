# Manual de uso — Gemelo digital del Monitor de energía

**Autora:** Stephanie Ariana Medrano Vargas - 23212013  
**Materia:** Programación Lógica y Funcional - 4:00 pm

---

## 1. Para qué sirve

El gemelo digital es un "copiloto" para el **administrador del edificio**. Mira lo que reportan los 7 medidores de luz (3 pisos, 2 buses RS-485) y responde con una **decisión**, la **explicación** de por qué la tomó y qué pasaría si algo cambia.

Le ayuda a:

- **Evitar el cargo por demanda de la CFE:** avisa *antes* de que una ventana de 15 minutos rebase el límite y dice qué motor retrasar.
- **Saber a qué medidor hacerle caso:** detecta cuál medidor lento está retrasando a los demás en el bus.
- **Diagnosticar caídas de voltaje:** distingue si viene de la red de la CFE o de nuestros propios motores.
- **Repartir el recibo** del medidor que comparten el laboratorio y las oficinas.

Cuando no tiene datos frescos, el gemelo **dice "No sé"** en lugar de fingir que todo está bien.

> Todo lo que muestra la página lo decide el gemelo en Prolog. La página solo pregunta y muestra.

---

## 2. Requisitos

| Qué | Versión |
|---|---|
| SWI-Prolog | 9.x |
| Git | cualquiera |
| Navegador | Chrome, Edge o Firefox actual |
| Puerto libre | 8080 (o el que elijas) |

No necesita internet: la página no descarga nada de fuera (sin CDN ni fuentes remotas).

---

## 3. Instalación

### En WSL / Ubuntu / VM (AWS Academy o Corellium)

```bash
sudo apt update && sudo apt install -y swi-prolog git
git clone https://github.com/StephAmv/Monitos-de-energia
cd Monitos-de-energia/gemelo
swipl --version
```

---

## 4. Ejecución

### 4.1 Comprobar que todo funciona (pruebas)

```bash
swipl -g run_tests -t halt tests/reglas_tests.pl
```

Debe terminar con `All ... tests passed`.

[CAPTURA: terminal con las pruebas en verde]

### 4.2 Arrancar el gemelo

```bash
swipl servidor.pl          # puerto 8080
swipl servidor.pl 9000     # otro puerto
```

Deja esa terminal abierta: ahí vive el servidor. Para apagarlo, presiona `Ctrl + C`.

### 4.3 Abrir la página

| Dónde corre | Qué abrir en el navegador |
|---|---|
| Misma máquina | `http://localhost:8080` |
| WSL, abriendo desde Windows | `http://IP:8080`, con la IP que da `hostname -I` en WSL |
| VM en AWS | `http://IP_PUBLICA:8080` (abre el puerto 8080 en el *Security Group*) |

Arriba a la derecha debe aparecer **● Gemelo en línea** en verde.

[CAPTURA: página abierta con "Gemelo en línea"]

---

## 5. Cómo leer la página

### 5.1 Colores

| Color | Significa |
|---|---|
| 🟢 Verde | Normal, sin alarma |
| 🟡 Ámbar | Alarma anticipada, víctima de un retraso o **estimación** |
| 🔴 Rojo | Alarma vigente, causante, caída de red o penalización |
| ⚪ Gris con círculo vacío | **No sé**: no hay lectura fresca para decidir |

### 5.2 "No sé" y "Estimación"

- **No sé** no es lo mismo que "no hay problema". Quiere decir que una lectura tiene más de 15 s o que el medidor no contestó (timeout), así que el gemelo **no puede decidir** y lo dice.
- **Estimación** quiere decir que la respuesta se basa en un supuesto o en datos rellenados. Por ejemplo, si falta una lectura en la ventana, se usa el último valor conocido, y el reparto del piso 2 es una política, no una medición.

### 5.3 Selector "Escenario"

Arriba hay un selector para cargar situaciones de prueba. Cada una se ve mejor en una vista distinta:

| Escenario | Qué demuestra | Vista |
|---|---|---|
| Normal | Todo en orden | Panel |
| Pico breve | Un pico de 70 kW de 30 s **no** rebasa la ventana | Panel |
| Carga sostenida | 36 kW + 3 arranques **sí** la rebasan | Panel |
| Contador | El contador del alumbrado vuelve a cero | Alarmas |
| Medidor lento | Un medidor lento retrasa a los de su bus | Medidores |
| Caída · red | Cae el voltaje en todo el edificio | Alarmas |
| Caída · motores | Cae el piso 1 tras arrancar el compresor | Alarmas |
| Caída · sin datos | Cae el piso 1 pero hay timeouts | Alarmas |
| Reparto | Un día completo del medidor compartido | Reparto |

---

## 6. Las 4 vistas

### 6.1 Panel — ventana de demanda

[CAPTURA: Panel en escenario "Carga sostenida"]

- **Ventana en curso:** hora de inicio y fin de los 15 min y cuánto falta.
- **Lo acumulado:** el promedio con lo que ya se consumió.
- **Cierre proyectado:** cómo cerraría la ventana si sigue la carga actual más los arranques previstos, comparado con el **límite de 40 kW**.
- **Recomendación del gemelo:** qué motor diferir, hasta qué hora y a qué área afecta.
- **¿Por qué decide esto el gemelo?** La lista de hechos que usó.
- **¿Qué falta para que cambie?** Cuántos kW habría que bajar o qué motor diferir.
- **¿Qué pasaría si…?** Elige un motor y un retraso (1, 2, 3 o 5 min) y presiona **Probar hipótesis**. Compara "Sin cambio" contra "Con cambio".

**Ejemplo (Carga sostenida):** la ventana cerraría en ~40.6 kW, arriba del límite. El gemelo recomienda **diferir el compresor hasta las 12:15**: con eso cierra en ~38.4 kW. Afecta al taller.

> Si eliges un motor en el escenario **Normal**, la hipótesis no cambia nada: no hay arranque previsto que mover y el gemelo lo dice.

### 6.2 Medidores — buses y topología

[CAPTURA: Medidores en escenario "Medidor lento"]

- **Topología eléctrica:** acometida → pisos → medidores.
- **Bus A / Bus B:** los medidores en el **orden** en que se consultan, con su retraso en ms y la antigüedad de su lectura.
- **Causante (rojo):** el primer medidor lento del bus.
- **Víctima (ámbar):** los que van después y llegan tarde o con timeout por su culpa.

**Ejemplo (Medidor lento):** *P1 · Alumbrado* tiene **más** timeouts, pero el causante es *P1 · General*, que contesta en 900 ms y va antes en la fila. Se recomienda sacar del ciclo a P1 · General.

### 6.3 Alarmas — diagnóstico

[CAPTURA: Alarmas en escenario "Caída · motores"]

- **Análisis causal de la caída de voltaje**, por piso:
  1. **Causa más probable:** red de CFE, arranque de motores, falla local del medidor o "no se puede decir".
  2. **Evidencia:** los hechos que la sostienen.
  3. **Explicación descartada:** la otra causa posible y por qué no.
  4. **Dato que cambiaría la deducción.**
- **Situaciones deducidas:** todo lo que el gemelo detectó en ese escenario.

| Escenario | Causa | Qué hacer |
|---|---|---|
| Caída · red | Red de CFE | Reportar a la CFE y proteger equipos |
| Caída · motores | Arranque de motores | Escalonar los arranques |
| Caída · sin datos | No se puede decir | Recuperar las lecturas de la acometida y de motores |

### 6.4 Reparto — laboratorio y oficinas

[CAPTURA: Reparto]

- **Regla de reparto** usada (siempre marcada como **Estimación**).
- **Energía del día** contra **peso en la ventana de demanda máxima**: el laboratorio consume más en el día (equipos 24 h), pero en la ventana de las 16:00 pesan más las oficinas.
- **Factor de potencia:** si baja de 0.90, hay penalización y se reparte igual que la demanda.
- **Consumo nocturno:** esperado o anomalía.
- **Si la regla se equivoca, ¿a quién se le falla?**

---

## 7. Solución de problemas

| Problema | Solución |
|---|---|
| `swipl: command not found` | `sudo apt install -y swi-prolog` |
| `Address already in use` / el puerto está ocupado | Ya hay un servidor corriendo: ciérralo con `pkill -f "swipl servidor.pl"` o usa otro puerto: `swipl servidor.pl 9000` |
| El navegador dice "rechazó la conexión" | El servidor no está corriendo. Revisa con `ss -ltnp \| grep 8080` y arráncalo con `swipl servidor.pl` |
| Desde Windows no abre `localhost:8080` | Usa la IP de WSL: `hostname -I` |
| Desde fuera de la VM no abre | Abre el puerto 8080 en el firewall o en el *Security Group* de AWS |
| La página sale sin estilos | Recarga con `Ctrl + Shift + R` |
| Dice "Sin conexión" al presionar un botón | Esa consulta falló en Prolog. Mira el mensaje en la terminal del servidor |
| Un dato aparece como "—" | El gemelo no tiene ese dato fresco: es un "no sé", no un error |
