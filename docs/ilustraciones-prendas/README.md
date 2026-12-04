# Ilustraciones de las prendas de ejemplo

Dibujos de las prendas de prueba, con el color de cada una y el fondo rosa de la marca. **No son fotos reales:** sirven para las demostraciones mientras la tienda toma las suyas, que se cambian desde *Editar prenda*.

| Archivo | Prenda | Código |
|---|---|---|
| `1-blusa.svg` | Blusa manga corta lisa (blanca) | 7501000000011 |
| `2-jeans.svg` | Jeans tiro alto (azul) | 7501000000028 |
| `3-vestido.svg` | Vestido floral midi (rosa) | 7501000000035 |
| `4-sueter.svg` | Suéter tejido cuello alto (gris) | 7501000000042 |
| `5-falda.svg` | Falda plisada (negra) | 7501000000059 |

- Aquí están los originales en SVG, para editarlos. Las versiones PNG de 800 × 1000 px están en `web/public/fotos-demo/`.
- El **modo demo** de la web ya las usa.
- En el **sistema real** las fotos viven en el volumen de Docker, así que al levantarlo desde cero las prendas no tienen foto. Para ponérselas:

```
node docs/ilustraciones-prendas/subir-fotos.js
```

Para volver a generar un PNG después de editar un SVG (con Microsoft Edge):

```
msedge --headless=new --hide-scrollbars --window-size=800,1000 --screenshot=web/public/fotos-demo/1-blusa.png docs/ilustraciones-prendas/1-blusa.svg
```
