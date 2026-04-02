# MODELO OPERATIVO Y LÓGICA DE NEGOCIO PARA UNA CARNICERÍA DE BARRIO

## 1. LÓGICA DE NEGOCIO

La operación de una carnicería de barrio se fundamenta en tres pilares principales: venta por peso, control de inventario y eficiencia en la atención al cliente.

### 1.1 Venta por peso - núcleo del negocio

Los productos (res, cerdo, pollo, pescado) se comercializan por peso (libras o kilogramos).

Cada producto tiene un precio unitario definido.

Fórmula de cálculo:

`Total = Peso x Precio unitario`

### 1.2 Control de inventario

El inventario ingresa como piezas grandes (canales o cortes primarios).

Se transforma en cortes más pequeños (bistec, molida, costilla, etc.).

Se debe considerar la merma (grasa, hueso, recortes) en el cálculo del precio.

### 1.3 Flujo eficiente de atención

El negocio depende de:

- Rapidez en la atención
- Transparencia en el precio
- Confianza del cliente

Se implementa un sistema basado en:

- Generación de tiquetes
- Lectura de código de barras
- Facturación sencilla

## 2. FLUJO OPERATIVO

### 2.1 Atención al cliente

El cliente llega al establecimiento.

Solicita el producto deseado (ej: 1 libra de carne molida).

### 2.2 Preparación y pesaje

El carnicero selecciona el producto.

Se pesa en una báscula conectada al sistema.

La báscula envía la información a la máquina de tiquetes:

- Nombre del producto
- Precio por libra
- Peso

### 2.3 Generación del tiquete

La máquina imprime un tiquete con:

- Nombre del producto
- Precio por libra
- Peso
- Valor total
- Código de barras único

Ejemplo:

```text
Producto: Carne molida
Precio/Lb: $12.000
Peso: 1.2 lb
Total: $14.400
Código: 00012345
```

### 2.4 Paso por caja

El cliente lleva el tiquete a caja.

El cajero escanea el código de barras.

### 2.5 Lectura y registro en sistema

Al escanear el código, el sistema:

- Busca el registro del tiquete
- Muestra en pantalla el producto
- Muestra el precio unitario
- Muestra la cantidad (peso)
- Muestra el total

### 2.6 Generación de factura sencilla

El sistema genera una factura no electrónica con la siguiente información:

```text
--------------------------------
CARNICERÍA EL BARRIO
--------------------------------
Producto: Carne molida
Precio unitario: $12.000 / lb
Cantidad: 1.2 lb
Total: $14.400
--------------------------------
TOTAL A PAGAR: $14.400
--------------------------------
```

### 2.7 Pago

El cliente realiza el pago (efectivo, transferencia o QR).

Se finaliza la transacción.

## 3. LÓGICA DEL SISTEMA (BACKEND SIMPLIFICADO)

### 3.1 Registro de productos

Cada producto debe tener:

- ID
- Nombre
- Precio por libra
- Tipo (res, cerdo, pollo)

### 3.2 Generación de tiquete

Se crea un registro temporal con:

- ID del tiquete
- Producto
- Precio unitario

## Siguiente paso sugerido en el documento original

Si quieres, en el siguiente paso puedo:

- Diseñarte la base de datos
- Hacerte el pseudocódigo del sistema
- O armarte un flujo tipo software listo para desarrollo

## Cortes más comunes por tipo de proteína

### Res

- Bistec
- Carne molida
- Lomo fino
- Costilla
- Falda
- Chuleta de res
- Espaldilla
- Tapa de cuadril
- Entraña
- Colita de cuadril

### Cerdo

- Lomo de cerdo
- Chuleta de cerdo
- Costilla de cerdo
- Pierna/paleta
- Panceta
- Jamón fresco
- Tocino
- Carré de cerdo
- Solomillo de cerdo

### Pollo

- Pechuga
- Muslo
- Pierna
- Ala
- Entero
- Filete de pechuga
- Medialuna (mitad de pechuga con hueso)
- Pollo deshuesado en tiras

### Pescado

- Filete de tilapia
- Filete de merluza
- Filete de salmón
- Mojarra entera
- Pargo entero
- Atún fresco
- Bacalao
- Sardina
- Trucha

## Tabla para sistema de tiquetes

Incluye:

- ID del producto (para código de barras)
- Nombre del corte
- Tipo de proteína
- Precio por libra (ejemplo, se puede ajustar después)

Rango promedio:

- Res: 45.000 - 70.000 COP por libra
- Cerdo: 25.000 - 50.000 COP por libra
- Pollo: 10.000 - 18.000 COP por libra
- Pescado: 20.000 - 50.000 COP por libra

| ID | Producto | Tipo de proteína | Precio/Lb (COP) |
| --- | --- | --- | --- |
| R001 | Bistec | Res | 50.000 |
| R002 | Carne molida | Res | 45.000 |
| R003 | Lomo fino | Res | 60.000 |
| R004 | Costilla | Res | 48.000 |
| R005 | Falda | Res | 42.000 |
| R006 | Chuleta de res | Res | 52.000 |
| R007 | Espaldilla | Res | 47.000 |
| R008 | Tapa de cuadril | Res | 55.000 |
| R009 | Entraña | Res | 65.000 |
| R010 | Colita de cuadril | Res | 60.000 |
| C001 | Lomo de cerdo | Cerdo | 35.000 |
| C002 | Chuleta de cerdo | Cerdo | 38.000 |
| C003 | Costilla de cerdo | Cerdo | 32.000 |
| C004 | Pierna/paleta | Cerdo | 30.000 |
| C005 | Panceta | Cerdo | 33.000 |
| C006 | Jamón fresco | Cerdo | 36.000 |
| C007 | Tocino | Cerdo | 40.000 |
| C008 | Carré de cerdo | Cerdo | 42.000 |
| C009 | Solomillo de cerdo | Cerdo | 45.000 |
| P001 | Pechuga | Pollo | 14.000 |
| P002 | Muslo | Pollo | 12.000 |
| P003 | Pierna | Pollo | 11.000 |
| P004 | Ala | Pollo | 11.500 |
| P005 | Entero | Pollo | 16.000 |
| P006 | Filete de pechuga | Pollo | 15.000 |
| P007 | Medialuna | Pollo | 14.500 |
| P008 | Pollo deshuesado | Pollo | 17.000 |
| F001 | Filete de tilapia | Pescado | 22.000 |
| F002 | Filete de merluza | Pescado | 25.000 |
| F003 | Filete de salmón | Pescado | 48.000 |
| F004 | Mojarra entera | Pescado | 20.000 |
| F005 | Pargo entero | Pescado | 28.000 |
| F006 | Atún fresco | Pescado | 45.000 |
| F007 | Bacalao | Pescado | 42.000 |
| F008 | Sardina | Pescado | 18.000 |
| F009 | Trucha | Pescado | 40.000 |
