# Progressão de combate PvE

Os inimigos que usam Enemy recebem o nível do jogador quando são criados pela cena ou pelo spawner, com limite de 1 a 20. Um inimigo que já apareceu não recebe vida nova no meio do combate. O nível não substitui o arquétipo: os valores de vida, dano e ritmo de cada tipo continuam tendo como base o recurso EnemyDefinition.

| Nível | Vida | Dano | Recuperação entre ataques |
|---|---:|---:|---:|
| 1 | 100% | 100% | 100% |
| 10 | 119,8% | 127% | 89,2% |
| 20 | 141,8% | 157% | 77,2% |

O Vigia de Hélio e os atiradores da Contenção fazem uma previsão lateral curta antes de disparar. Tecelão da Poeira e conjuradores da Contenção podem antecipar o deslocamento em até 2,6 m, mas o círculo fica fixo depois de marcado e conserva seu aviso original. A Contenção também ganha reposicionamento lateral após o ataque a partir do nível 4, sem escolher um passo bloqueado ou sem chão. A colisão dos projéteis e as verificações dos campos não foram removidas. Loot, XP, inimigos civis e os níveis recomendados mantêm o comportamento anterior.

Verificação no Android: comparar o mesmo tipo de inimigo em saves de níveis 1, 10 e 20; repetir com alvo correndo lateralmente, invertendo direção perto do fim da preparação, se escondendo atrás de uma parede e saindo de um círculo já marcado. Conferir Marte e Corredor de Contenção separadamente, e testar se a progressão não restaura a vida de um inimigo existente.
