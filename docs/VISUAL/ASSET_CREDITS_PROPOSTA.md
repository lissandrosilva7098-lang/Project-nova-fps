# PROPOSTA (não aplicada) de entradas para `ASSET_CREDITS.md`

Data: 2026-11-28. **Nada foi alterado no repositório.** Aplicar só quando o recurso for de fato integrado, trocando "Usado em" pelos caminhos `res://` reais e a data pela data de integração. O formato segue as tabelas existentes do `ASSET_CREDITS.md`. A base é `docs/LICENCAS_E_PROCEDENCIA.md` (mesma pasta).

## A. Para a tabela "Recursos de terceiros registrados" (somente após integração)

| Recurso | Autor | Origem (URL) | Licença | Data | Usado em |
|---|---|---|---|---|---|
| Modular Sci-Fi MegaKit — versão **Standard** (gratuita): peças `<listar as usadas>`, trims `T_Trim_0X_*` (`<transformações: redução de textura, conversão para GLB, recolor>`); `License_Standard.txt` original mantido ao lado | Quaternius | https://quaternius.itch.io/modular-sci-fi-megakit (também https://quaternius.com/packs/modularscifimegakit.html) | **CC0 1.0** — https://creativecommons.org/publicdomain/zero/1.0/ (texto em `License_Standard.txt`) | `<AAAA-MM-DD>` | `res://assets/thirdparty/quaternius_megakit/...` `<a definir>` |
| APOLLO — Modular Space Station Collection, Collection 01, v1.0: GLBs `<listar>` (`<mudanças>`); `LICENSE.md`, `LICENSE_CC_BY_4.0.txt`, `LICENSE_MIT.txt` e `THIRD_PARTY_NOTICES.md` originais mantidos ao lado. Desenvolvido pelo autor com assistência de IA (ChatGPT), conforme declarado no pacote | RBGamedesign (2026) | https://rbgamedesign.itch.io/ (página do produto **a confirmar pelo dono**) | **CC BY 4.0** (arte/texturas/documentação) — https://creativecommons.org/licenses/by/4.0/ · **MIT** (scripts, só se usados) | `<AAAA-MM-DD>` | `res://assets/thirdparty/apollo/...` `<a definir>` |

**Texto de atribuição obrigatório do APOLLO** (para a tela de créditos; manter em inglês como o autor sugere e, se quiser, uma linha em português ao lado):

> APOLLO — Modular Space Station Collection, Collection 01, by RBGamedesign (2026), CC BY 4.0. https://rbgamedesign.itch.io/ · https://creativecommons.org/licenses/by/4.0/ · Changes: `<descrever as modificações>`.
> (pt-BR) Coleção APOLLO 01, de RBGamedesign (2026), licença CC BY 4.0; modificada pelo Projeto NOVA: `<mudanças>`.

Observação para a seção "Observações de licença":
- CC BY 4.0 exige crédito, link para a licença e indicação de mudanças. Não sugerir endosso do autor. Se algum script do APOLLO for usado, manter o aviso MIT "Copyright (c) 2026 RBGamedesign".

Crédito de cortesia (não obrigatório) do MegaKit: "Modelos: Modular Sci-Fi MegaKit, por Quaternius (CC0)".

### Entrada condicional — só se a página da ambientCG for confirmada
| Recurso | Autor | Origem (URL) | Licença | Data | Usado em |
|---|---|---|---|---|---|
| HDRI `DaySkyHDRI054A` (4K, `_HDR.exr` / `_TONEMAPPED.jpg` / `.tres`; `<transformações>`) | ambientCG | https://ambientcg.com/view?id=DaySkyHDRI054A (**confirmar**) | **CC0 1.0** — https://docs.ambientcg.com/license | `<AAAA-MM-DD>` | `<a definir>` |

Crédito de cortesia sugerido pela ambientCG: "Created using DaySkyHDRI054A from ambientCG.com, licensed under the Creative Commons CC0 1.0 Universal License."

## B. Para a tabela "Recursos de terceiros avaliados e não incorporados" (pode entrar já, se o dono quiser registrar a auditoria)

| Recurso | Origem | Licença verificada | Decisão |
|---|---|---|---|
| Scifi Starter Kit — Godot (Creepy Cat), `Scifi_Starter_Kit_-_Godot-3.zip` | https://store.godotengine.org/asset/creepy-cat/scifi-starter-kit/ (não aberta: domínio bloqueado na sessão) | Licença própria (`LICENSE.txt` no pacote): proíbe redistribuir e subir a "any repository or file-sharing service" | **Bloqueado.** Não versionar nem anexar a Releases. Não confundir com o Kenney Starter Kit FPS (CC0/MIT), que é usado |
| Invisible VFX v1.0.3 (Vefects) | https://store.godotengine.org/asset/vefects/invisible-vfx/ (não aberta) | EULA própria: uso comercial e modificação permitidos; redistribuição e compartilhamento proibidos, mesmo modificados ou embutidos; sem repositório público | **Bloqueado** até reler o `LICENSE.txt` completo e decidir o armazenamento |
| `DaySkyHDRI054A_4K.zip` | provável https://ambientcg.com/view?id=DaySkyHDRI054A | CC0 provável: metadado EXR `copyright = ambientCG (ambientCG.com)`; página não aberta | **Pendente** de confirmação da página |
| "5 free sci-fi spaceship station textures" (Godot) | **desconhecida** | Nenhuma (sem licença nem metadados no pacote) | **Bloqueado**: procedência não comprovada |
| `WW.fbx` | **desconhecida** (FBX exportado do Cinema 4D R19, caminho original `F:\New folder\CINEMA4D\2018\4-8\WW.fbx`) | Nenhuma | **Bloqueado**: origem e licença não comprovadas |
| `Knighty.fbx` | **desconhecida** (Cinema 4D R20, `F:\New folder\CINEMA4D\2019\2-4\Knighty.fbx`) | Nenhuma | **Bloqueado**: origem e licença não comprovadas |
