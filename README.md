# Aja: A Lenda de Skar ⚔️

**Aja** é um jogo de ação e aventura em 2D com visão *top-down* inspirado em Zelda, desenvolvido na **Godot Engine 4.7** (GDScript).

## 📖 História
No reino de Nix, a jovem Aja vivia uma vida tranquila como guarda real. Tudo muda durante a coroação do príncipe August, quando um usurpador com poderes elementais ataca a cidade, causa o caos e destrói sua família.

Movida pela coragem, Aja parte em uma jornada pelas regiões elementais para reunir os **4 Fragmentos de Skar**, capazes de restaurar a Lâmina Final e libertar Nix da tirania.

## ✨ Principais Recursos e Melhorias
* **Combate Dinâmico e Responsivo:** Combo de espada em 3 golpes com golpe giratório finalizador, arco e flecha com mira direcional/mouse, knockback, frames de invencibilidade (i-frames), *hitstop*, *screen shake*, *flash* branco de impacto e números de dano flutuantes.
* **4 Magias Elementais de Skar:** Alterne em tempo real entre **Fogo** (dano contínuo e explosão), **Gelo** (desaceleração), **Raio** (projétil perfurante veloz) e **Água** (onda tripla com alto repulsão).
* **Esquiva Rápida (Dash):** Gasta estamina, concede invencibilidade temporária e deixa rastro fantasma.
* **Inimigos Inteligentes e Variantes Regionais:**
  * **Esqueletos:** Patrulham, mantêm distância ideal, telegrafam disparos e assumem variantes de Floresta, Gelo, Fogo e Água conforme a região.
  * **Slimes:** Animação elástica, salto/investida contra Aja e drop de recompensas.
* **NPCs Interativos e Missão Principal:** Converse com os moradores de Nix (`[F]`) para descobrir a história, receber flechas extras do Guarda Real ou ser curada pelo Sábio de Skar.
* **Interface RPG Completa:** Tela inicial animada, corações estilo Zelda com pulso de vida baixa, barras de mana e estamina, hotbar de ações, inventário centralizado, minimapa expansível (`[M]`), notificações *toast*, diálogo com efeito máquina de escrever, telas de Game Over e Vitória.
* **Áudio Procedural (SFX) + Música:** Bus separados para Música e SFX com sliders independentes no menu de pausa e sistema de **Salvar / Continuar** progresso (`ConfigFile`).

## ⌨️ Controles
| Ação | Teclado / Mouse |
| :--- | :--- |
| **Movimentação** | `W` `A` `S` `D` ou Setas |
| **Espada (Combo de 3)** | `J`, `Z` ou Clique Esquerdo |
| **Arco e Flecha** | `K`, `X` ou Clique Direito |
| **Magia Elemental de Skar** | `L`, `Q` ou `E` |
| **Trocar Elemento** | `1` (Fogo), `2` (Gelo), `3` (Raio), `4` (Água) ou Scroll |
| **Esquiva / Dash** | `Espaço` ou `Shift` |
| **Usar Poção de Cura** | `C` ou `H` |
| **Interagir com NPCs** | `F` |
| **Inventário** | `I` ou `Tab` |
| **Minimapa / Mapa** | `M` |
| **Pausa / Salvar** | `Esc` |

## 🛠️ Tecnologias
* **Motor:** Godot Engine 4.7 (`GL Compatibility`)
* **Linguagem:** GDScript
* **Plataforma:** PC

---
*Projeto desenvolvido como parte do curso de Engenharia da Computação da Universidade Federal de Itajubá (UNIFEI).*
