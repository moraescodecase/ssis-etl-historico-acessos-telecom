"""Gráficos do README, calculados de data/Historico_Acessos.csv.

pip install -r docs/requirements.txt
python docs/gerar_graficos.py
"""

from pathlib import Path

import matplotlib.pyplot as plt
import pandas as pd

RAIZ = Path(__file__).resolve().parent.parent
SAIDA = RAIZ / "docs"
AZUL, CINZA, TINTA, TINTA_SUAVE = "#2a78d6", "#b9b8b2", "#0b0b0b", "#52514e"
plt.rcParams["text.parse_math"] = False  # "$" é cifrão, não fórmula


def br(valor: float, casas: int = 1) -> str:
    return f"{valor:,.{casas}f}".replace(",", "_").replace(".", ",").replace("_", ".")


def salvar(fig, nome: str, titulo: str, subtitulo: str, nota: str) -> None:
    """Aplica título, subtítulo e fonte no mesmo lugar em todos os gráficos e salva o PNG."""
    altura = fig.get_figheight()
    fig.get_layout_engine().set(rect=(0, 0.42 / altura, 1, 1 - 1.3 / altura))
    fig.text(0.015, 1 - 0.14 / altura, titulo, va="top", fontsize=14, fontweight="bold", color=TINTA)
    fig.text(0.015, 1 - 0.48 / altura, subtitulo, va="top", fontsize=10.5, color=TINTA_SUAVE)
    fig.text(0.015, 0.12 / altura, nota, fontsize=8.5, color=TINTA_SUAVE)
    fig.savefig(SAIDA / f"{nome}.png", dpi=150, facecolor="white")
    plt.close(fig)


def limpar(ax, eixo_valor: str) -> None:
    """Remove o eixo de valores (os números já estão nas marcas) e as bordas."""
    getattr(ax, f"{eixo_valor}axis").set_visible(False)
    ax.spines[["top", "right", "left", "bottom"]].set_visible(False)
    ax.tick_params(length=0, labelsize=10)


def barras_h(ax, nomes, valores, rotulos, cores, folga: float = 1.3) -> None:
    marcas = ax.barh(list(nomes), list(valores), color=cores, height=0.66)
    ax.bar_label(marcas, rotulos, padding=5, fontsize=10, color=TINTA)
    ax.invert_yaxis()
    ax.set_xlim(0, max(valores) * folga)
    limpar(ax, "x")


def barras_v(ax, nomes, valores, rotulos, cores, folga: float = 1.18) -> None:
    marcas = ax.bar(list(nomes), list(valores), color=cores, width=0.68)
    ax.bar_label(marcas, rotulos, padding=3, fontsize=9.5, color=TINTA)
    ax.set_ylim(0, max(valores) * folga)
    limpar(ax, "y")

FONTE = "Fonte: data/Historico_Acessos.csv."
SERVICOS = [("Telefonia Móvel", AZUL), ("Banda Larga Fixa", "#0f766e"),
            ("Telefonia Fixa", "#7c5cd6"), ("TV por Assinatura", "#b45309")]
FAIXAS = [("FG2000 (até 2000)", 0, 2000), ("FG2001", 2001, 2001), ("FG2002", 2002, 2002),
          ("FG2003", 2003, 2003), ("FG2004", 2004, 2004), ("FG0019 (após 2004)", 2005, 9999)]


def carregar() -> pd.DataFrame:
    df = pd.read_csv(RAIZ / "data" / "Historico_Acessos.csv", sep=";", dtype=str, encoding="utf-8-sig")
    df["ano"] = df["Data"].str[-4:].astype(int)
    df["acessos"] = df["Acessos"].astype(int)
    df["carregada"] = df["Data"].str.len() == 4  # mesma regra do Conditional Split do pacote
    return df


def evolucao(df: pd.DataFrame) -> None:
    individual = df[~df["Tipo do Acesso"].str.contains("TUP|Públic|Coletiv", case=False)]
    fig, ax = plt.subplots(figsize=(10, 5.2), layout="constrained")
    for nome, cor in SERVICOS:
        serie = individual[individual["Serviço"] == nome].groupby("ano")["acessos"].sum() / 1e6
        ax.plot(serie.index, serie, color=cor, linewidth=2.2)
        ax.text(serie.index[-1] + 0.5, serie.iloc[-1], f"{nome}: {br(serie.iloc[-1])} mi", va="center",
                fontsize=9.5, color=cor, fontweight="bold")
    ax.axvline(2004.5, color=CINZA, linewidth=1, linestyle="--")
    ax.text(2004, 255, "carregado pelo pacote", ha="right", fontsize=9, color=TINTA_SUAVE)
    ax.text(2005, 255, "só no CSV", ha="left", fontsize=9, color=TINTA_SUAVE)
    ax.set_xlim(1972, 2043)
    ax.set_ylim(0, 290)
    ax.set_xticks(range(1975, 2030, 10))
    ax.set_ylabel("Milhões de acessos", color=TINTA_SUAVE)
    ax.spines[["top", "right"]].set_visible(False)
    ax.spines[["left", "bottom"]].set_color(CINZA)
    ax.tick_params(length=0)
    salvar(fig, "evolucao_servicos", "O celular passou o telefone fixo em 2003; a banda larga, em 2020",
           "Acessos por serviço, de 1972 a 2026", FONTE + " Telefonia fixa sem telefones públicos. De 2005 em diante, posição de janeiro de cada ano.")


def particoes(df: pd.DataFrame) -> None:
    anos = df.loc[df["carregada"], "ano"]
    linhas = [int(anos.between(inicio, fim).sum()) for _, inicio, fim in FAIXAS]
    fig, ax = plt.subplots(figsize=(9, 4), layout="constrained")
    barras_h(ax, [nome for nome, *_ in FAIXAS], linhas, linhas, [AZUL] + [CINZA] * 5, 1.15)
    salvar(fig, "linhas_por_particao", "87 das 111 linhas ficam na primeira partição; a última está vazia",
           "Linhas carregadas em cada filegroup", FONTE + " Confere com a consulta a sys.partitions.")


def main() -> None:
    plt.switch_backend("Agg")
    df = carregar()
    evolucao(df)
    particoes(df)


if __name__ == "__main__":
    main()
