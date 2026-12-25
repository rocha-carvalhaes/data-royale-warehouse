"""Gera um bronze SINTÉTICO (tags e nomes inventados, nada do jogo real) para testar a silver sem credencial.

Uso: python tests/fixtures/gerar_bronze_sintetico.py <pasta_de_saida>
Cria <pasta>/bronze/clash_royale/battlelog/dt=2026-01-01/hr=12/tag=<TAG>/<n>.json.gz, no mesmo layout do bronze.
Cobre: a mesma batalha vista pelos dois lados e em duas consultas, 2 contra 2, empate, campos ausentes e
resposta que não é lista de batalhas.
"""
import gzip
import json
import sys
from pathlib import Path


def carta(i, nivel=11, evolucao=None):
    c = {"id": 26000000 + i, "name": f"Carta {i}", "level": nivel}
    if evolucao:
        c["evolutionLevel"] = evolucao
    return c


def jogador(tag, coroas, troféus=5000, variacao=30, vazado=1.5, cartas=range(8), torres=None):
    j = {"tag": tag, "name": f"Jogador {tag[-3:]}", "startingTrophies": troféus, "trophyChange": variacao,
         "crowns": coroas, "kingTowerHitPoints": 4000, "princessTowersHitPoints": torres,
         "cards": [carta(i, evolucao=1 if i == 0 else None) for i in cartas]}
    if vazado is not None:
        j["elixirLeaked"] = vazado
    return j


def batalha(hora, time_, team, opp, modo=(72000006, "Ladder")):
    return {"type": "PvP", "battleTime": f"20260101T{hora}.000Z", "isLadderTournament": False,
            "arena": {"id": 54000050, "name": "Arena"}, "gameMode": {"id": modo[0], "name": modo[1]},
            "deckSelection": "collection", "team": team, "opponent": opp}


def main(saida):
    A, B, C, D = "#AAAAAAA1", "#BBBBBBB2", "#CCCCCCC3", "#DDDDDDD4"
    b1 = batalha("120000", 1, [jogador(A, 3, variacao=30)], [jogador(B, 1, variacao=-30, vazado=None, torres=[100, 0])])
    b2 = batalha("121000", 2, [jogador(A, 1)], [jogador(C, 1, variacao=0)])  # empate
    b3 = batalha("122000", 3, [jogador(A, 0, variacao=-30), jogador(D, 0)], [jogador(B, 2), jogador(C, 2)])  # 2x2
    objetos = {
        A: [[b1, b2, b3], [b1, b2, b3]],       # duas consultas com as mesmas batalhas
        B: [[b1, b3]],                          # o outro lado vê as mesmas batalhas
        C: ["não é uma lista de batalhas"],     # resposta estranha também vai para o bronze
    }
    raiz = Path(saida) / "bronze/clash_royale/battlelog/dt=2026-01-01/hr=12"
    for tag, corpos in objetos.items():
        pasta = raiz / f"tag={tag.lstrip('#')}"
        pasta.mkdir(parents=True, exist_ok=True)
        for n, corpo in enumerate(corpos):
            with gzip.open(pasta / f"{n}.json.gz", "wt") as f:
                json.dump(corpo, f)


if __name__ == "__main__":
    main(sys.argv[1])
