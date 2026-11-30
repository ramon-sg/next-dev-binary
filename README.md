# next-dev-binary

Binario nativo de Next.js (Turbopack) con parches para que la caché de `next dev`
sirva en otra carpeta: por ejemplo, para copiar `.next/dev` de un worktree a otro.
Solo para desarrollo. No es un proyecto de Vercel.

## Qué cambia cada parche

| Parche | Cambio |
| --- | --- |
| `0001-macos-system-linker` | Compila con el enlazador del sistema en macOS. Solo se aplica ahí |
| `0002-relative-source-maps-in-dev` | Los source maps de dev llevan rutas relativas, como en producción |
| `0003-source-map-rewrite-untracked-root` | Reescribir un mapa deja de hacer depender cada módulo de la carpeta del proyecto |
| `0004-node-evaluation-untracked-root` | Lo mismo para los workers de PostCSS y los loaders |

## Releases

Cada release se llama `<versión de Next>-patched<hash de los parches>` y trae los
binarios y un `SHA256SUMS`:

| Plataforma | Archivo |
| --- | --- |
| macOS arm64 | `next-swc.darwin-arm64.node` |
| Linux x64 (glibc 2.35 o superior) | `next-swc.linux-x64-gnu.node` |
| Linux arm64 (glibc 2.35 o superior) | `next-swc.linux-arm64-gnu.node` |

Un release publicado no se reemplaza: si cambia algo, cambia el id. Es código
nativo, así que fija el sha256 en tu propio repo y no confíes en el del release.

## Uso

Deja el archivo en una carpeta propia y arranca `next dev` con la misma versión:

```bash
export NEXT_TEST_NATIVE_DIR=/ruta/a/la/carpeta
export TURBO_ENGINE_VERSION=v<id del release>
node node_modules/next/dist/bin/next dev
```

- `NEXT_TEST_NATIVE_DIR` es interno de Next: si el binario no carga, Next no vuelve
  al oficial.
- `TURBO_ENGINE_VERSION` fija el nombre de la caché; sin ella, Turbopack descarta la
  caché de un binario compilado con cambios locales.
- Arranca con `node` y no con `node_modules/.bin/next`: el lanzador de pnpm exporta
  un `NODE_PATH` absoluto que invalida el CSS al cambiar de carpeta.

## Actualizar

Cambia `NEXT_VERSION` o un parche y haz push a `main`: GitHub Actions compila las
tres plataformas y publica el release. Si un parche ya no aplica, la compilación
falla diciendo cuál. Para compilar en tu máquina: `./build.sh`.

## Licencia

Next.js es MIT, © Vercel, Inc. (ver `LICENSE`). Los parches se publican bajo la
misma licencia.
