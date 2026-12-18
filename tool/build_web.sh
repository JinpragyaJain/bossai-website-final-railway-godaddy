#!/usr/bin/env bash
# Production build of the BossAi site with a size report.
#
#   ./tool/build_web.sh            WebAssembly + JavaScript (the browser picks)
#   ./tool/build_web.sh --js       JavaScript only
#   ./tool/build_web.sh --analyze  JavaScript only, plus dart2js --dump-info
#                                  (open build/web/main.dart.js.info.json in
#                                  https://dart-lang.github.io/dump-info-visualizer/)
#
# Release builds are minified (dart2js -O4), tree-shaken, and cut the
# Material icon font down to the icons in use. That last step only happens in
# `flutter build`, never in `flutter run`, so measure this output, not
# `flutter run -d chrome`.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=build/web

flutter pub get
case "${1:-}" in
  --js)      flutter build web --release --no-source-maps ;;
  --analyze) flutter build web --release --dump-info ;;
  *)         flutter build web --release --wasm --no-source-maps ;;
esac

# Icon fonts must have been tree-shaken: the full MaterialIcons font is 1.6 MB.
icons="$OUT/assets/fonts/MaterialIcons-Regular.otf"
if [[ -f "$icons" ]]; then
  size=$(wc -c <"$icons")
  if (( size > 200000 )); then
    echo "ERROR: $icons is $size bytes, so icon tree shaking did not run." >&2
    echo "Do not pass --no-tree-shake-icons, and check for non-const IconData." >&2
    exit 1
  fi
  echo "Material icons tree-shaken: $size bytes."
fi

# Pre-compressed copies for servers that serve them (nginx gzip_static,
# Apache .htaccess). Netlify compresses on its own and ignores these.
find "$OUT" -type f \( -name '*.js' -o -name '*.mjs' -o -name '*.wasm' -o -name '*.json' \
  -o -name '*.html' -o -name '*.ttf' -o -name '*.otf' -o -name '*.txt' -o -name '*.frag' \) \
  -not -name '*.info.json' | while read -r f; do
  gzip -9 -k -f "$f"
  if command -v brotli >/dev/null 2>&1; then brotli -q 11 -k -f "$f"; fi
done

echo
echo "Size report (bytes): raw / gzip / brotli"
report() {
  for f in "$@"; do
    [[ -f "$f" ]] || continue
    raw=$(wc -c <"$f"); gz=$([[ -f "$f.gz" ]] && wc -c <"$f.gz" || echo -); br=$([[ -f "$f.br" ]] && wc -c <"$f.br" || echo -)
    printf "%10s %10s %10s  %s\n" "$raw" "$gz" "$br" "${f#$OUT/}"
  done
}
report "$OUT"/main.dart.js "$OUT"/main.dart.js_*.part.js "$OUT"/main.dart.wasm "$OUT"/main.dart.mjs \
  "$OUT"/assets/fonts/MaterialIcons-Regular.otf "$OUT"/assets/assets/fonts/*.ttf \
  "$OUT"/canvaskit/canvaskit.wasm "$OUT"/canvaskit/chromium/canvaskit.wasm "$OUT"/canvaskit/skwasm*.wasm
echo
echo "canvaskit/ is only downloaded from your server if the CDN is off;"
echo "by default the engine comes from www.gstatic.com."
rm -f "$OUT"/*.info.json.gz "$OUT"/*.info.json.br
echo "Done. Deploy $OUT (it includes the Netlify _headers file)."
