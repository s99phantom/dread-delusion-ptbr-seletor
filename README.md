# Dread Delusion PT-BR — Seletor de Idioma Nativo nas Opções

Patcher leve em texto puro (`.bat` + `.ps1`) para desbloquear o seletor de idioma nativo (**Automático ↔ Português (BR) ↔ English**) dentro do menu **Opções** de *Dread Delusion*, pensado como complemento opcional da [Tradução Literária PT-BR no Nexus Mods](https://www.nexusmods.com/dreaddelusion/mods/14).

> **100% código aberto e sem redistribuição de DLLs:** nenhum arquivo proprietário do jogo é incluído neste repositório. O script lê os arquivos originais da sua instalação, cria backup automático, verifica os bytes exatos da versão (Unity `2022.3.60f1`) e aplica apenas o patch mínimo necessário.

---

## Como usar

1. Instale primeiro o **Arquivo Principal** da tradução PT-BR ([Nexus Mods — Mod #14](https://www.nexusmods.com/dreaddelusion/mods/14)).
2. Baixe os arquivos deste repositório (**Code → Download ZIP** ou na aba **Releases**) e extraia `Ativar_Seletor_Idioma.bat` e `aplicar_patch_opcoes.ps1` na **pasta raiz do jogo** (mesma pasta onde fica `windows_content`).
3. Com o jogo fechado, dê duplo clique em **`Ativar_Seletor_Idioma.bat`**:
   - **`[1]`** Ativa o seletor **Idioma** dentro das Opções do jogo e ajusta o espaçamento da grade do menu.
   - **`[2]`** Restaura `GameAssembly.dll` e `level1` originais a partir do backup automático (`Backup_Seletor_Idioma/`).

---

## O que o patch altera (Transparência técnica / Technical overview for Nexus Mods review)

Este patcher modifica apenas 2 arquivos locais do usuário após verificar assinaturas de bytes exatas (abortando sem alterar nada caso a versão do jogo seja diferente):

1. **`windows_content/GameAssembly.dll`** (17 bytes alterados em 4 pontos de `DelusionSettings`):
   - `SetMenuLayout` (`0x408B7C`): `33 D2` → `B2 01` (`languageParent.SetActive(false)` → `true`)
   - `OnMenuEnabled` (`0x407A2E`): `33 D2` → `B2 01` (`languageParent.SetActive(false)` → `true`)
   - `ReturnLanguagesAmt` (`0x4086D0`): `40 53 48 83 EC 20` → `B8 01 00 00 00 C3` (limita o ciclo a `Automático ↔ PT-BR ↔ English`, pulando slots vazios)
   - `ChangeLanguageLeft` (`0x4068A4`): `E8 17 7A D2 00 8D 50 FF` → `BA 01 00 00 00 90 90 90` (mantém o ciclo reverso consistente)
2. **`windows_content/Dread Delusion_Data/level1`** (9 bytes alterados em 2 objetos):
   - `GameObject` `Language` (`pathID=20`): `m_IsActive` `0` → `1`
   - `GridLayoutGroup` em `OptionsRoot_Grid` (`pathID=6689`): `padding.top` `75` → `40` e `spacing.y` `15.0` → `9.0` para que todas as 9 linhas caibam sem sobrepor os botões *Redefinir Tudo* e *Retornar*.

---

## Licença

MIT License — consulte [LICENSE](LICENSE).
