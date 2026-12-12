#!/usr/bin/env bash
# Baixa um zip de assets (do backup no Releases ou, na primeira vez, do SwissTransfer),
# confere o SHA-256, guarda o backup em partes de 1,9 GB e extrai por cima do projeto.
# Uso: ci/obter_fonte.sh nome url sha256 tag_backup destino
# Precisa de: DL (pasta grande), LOGS, GH_TOKEN, GITHUB_REPOSITORY, GITHUB_SHA, RUNNER_TEMP.
set -euo pipefail
nome="$1"; url="$2"; esperado="$3"; tag="$4"; destino="$5"
zip="$DL/$nome.zip"; partes="$DL/partes-$nome"
echo "== $nome =="
if gh release view "$tag" --repo "$GITHUB_REPOSITORY" --json assets --jq '.assets[].name' 2>/dev/null | grep -q '^assets.zip.part-'; then
  echo "Usando o backup do Release $tag"
  rm -rf "$partes"; mkdir -p "$partes"
  gh release download "$tag" --repo "$GITHUB_REPOSITORY" --pattern 'assets.zip.part-*' --dir "$partes"
  cat $(ls "$partes"/assets.zip.part-* | sort) > "$zip"
  rm -rf "$partes"
  echo "::notice::$nome veio do backup ($(stat -c %s "$zip") bytes)"
else
  echo "Primeira vez: baixando do SwissTransfer"
  if [ ! -x "$RUNNER_TEMP/venv-pw/bin/python" ]; then
    # venv próprio: o modo isolado (-I) não enxerga pacotes do site do usuário.
    python3 -m venv "$RUNNER_TEMP/venv-pw"
    "$RUNNER_TEMP/venv-pw/bin/python" -m pip install --quiet playwright
    "$RUNNER_TEMP/venv-pw/bin/python" -m playwright install --with-deps chromium > "$LOGS/playwright-install.log" 2>&1
  fi
  "$RUNNER_TEMP/venv-pw/bin/python" -I ci/baixar_swisstransfer.py "$url" "$zip" "$DL/navegador" 2>&1 | tee "$LOGS/01-download-$nome.log"
  rm -rf "$DL/navegador"
fi
obtido="$(sha256sum "$zip" | cut -d' ' -f1)"
if [ "$esperado" != "$obtido" ]; then
  echo "::error::SHA-256 do zip $nome ($obtido) diferente do informado pelo Muse ($esperado)"; exit 1
fi
echo "::notice::SHA-256 do zip $nome confere com o informado pelo Muse"
if ! gh release view "$tag" --repo "$GITHUB_REPOSITORY" --json assets --jq '.assets[].name' 2>/dev/null | grep -q '^assets.zip.part-'; then
  echo "Guardando o backup em partes (o link do SwissTransfer expira)"
  gh release view "$tag" --repo "$GITHUB_REPOSITORY" > /dev/null 2>&1 || \
    gh release create "$tag" --repo "$GITHUB_REPOSITORY" --target "$GITHUB_SHA" \
      --title "RPG Isekai: backup do zip $nome (não apagar)" --prerelease --latest=false \
      --notes "Zip de assets do RPG Isekai ($nome) em partes de 1,9 GB. Junte as partes na ordem (cat). SHA-256: $esperado. Usado pelo workflow; não apague."
  mkdir -p "$partes"
  split -b 1900M -d -a 2 "$zip" "$partes/assets.zip.part-"
  echo "$esperado  assets.zip" > "$partes/assets.zip.sha256"
  gh release upload "$tag" --repo "$GITHUB_REPOSITORY" --clobber "$partes"/assets.zip.part-* "$partes/assets.zip.sha256"
  rm -rf "$partes"
  echo "::notice::Backup de $nome guardado no Release $tag"
fi
unzip -l "$zip" > "$LOGS/01-lista-$nome.txt" || true
tail -1 "$LOGS/01-lista-$nome.txt"
python3 -I ci/extrair_assets.py "$zip" . "$LOGS/02-extracao-$nome.txt" "$destino"
# Guarda os textos de licença e leia-me que vieram no zip, para conferir os créditos.
set +o pipefail
unzip -Z1 "$zip" | grep -iE '(readme|credit|licen[cs]e)[^/]*\.(md|txt)$' | head -40 > "$DL/textos-$nome.txt" || true
set -o pipefail
while read -r f; do
  unzip -p "$zip" "$f" > "$LOGS/03-$nome-$(echo "$f" | tr '/ ' '__')" 2>/dev/null || true
done < "$DL/textos-$nome.txt"
rm -f "$DL/textos-$nome.txt"
rm -f "$zip"
# Packs de modelos (assets/packs_*) trazem zips dentro; abre os que só têm modelos e texturas.
case "$destino" in
  assets/packs_*) python3 -I ci/abrir_zips_internos.py "$destino" "$LOGS/02-zips-internos-$nome.txt" ;;
esac
# Packs da Torre: um zip do Sketchfab por chefe; fica só o GLB, conferido pelo manifesto do Muse.
case "$nome" in
  torre-bosses-*) python3 -I ci/extrair_bosses_torre.py assets/library/bosses assets/library/tower-bosses-MANIFEST.md assets/library/tower-bosses "$LOGS/02-bosses-torre.txt" ;;
esac
