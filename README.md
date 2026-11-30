<p align="center">
  <img src="assets/images/uff.svg" alt="UFF" height="60">
  &nbsp;&nbsp;&nbsp;&nbsp;
  <img src="assets/images/ic.png" alt="Instituto de Computação - UFF" height="70">
</p>

<h1 align="center">HealthGraph</h1>

<p align="center">
  <img src="https://img.shields.io/badge/Python-ETL-3776AB?logo=python&logoColor=white" alt="Python">
  <img src="https://img.shields.io/badge/Pandas-transform-150458?logo=pandas&logoColor=white" alt="pandas">
  <img src="https://img.shields.io/badge/Neo4j-grafo-008CC1?logo=neo4j&logoColor=white" alt="Neo4j">
  <img src="https://img.shields.io/badge/Docker-Neo4j-2496ED?logo=docker&logoColor=white" alt="Docker">
</p>

<p align="center">
  Grafo curricular dos cursos da área da saúde da UFF. As disciplinas obrigatórias de cada curso,
  com seus pré-requisitos, saem dos PDFs das matrizes curriculares e viram um grafo no Neo4j.
  Assim dá para ver quais disciplinas os cursos dividem e quais travam o andamento da grade.
</p>

<br>

> [!NOTE]
> Trabalho final de Bancos de Dados Não Convencionais **(BD3)**, com o Prof. Daniel de Oliveira, no Instituto de Computação.

## Como rodar

Leva uns 5 minutos na primeira vez, por causa do download da imagem do Neo4j. O ETL em si roda em cerca de 1 minuto.

**Versões usadas**

| Ferramenta | Versão |
|---|---|
| Python | 3.14.4 |
| pandas | 3.1.1 |
| pdfplumber | 0.11.11 |
| neo4j (driver Python) | 6.4.1 |
| python-dotenv | 1.2.4 |
| jupyterlab | 4.6.6 |
| Neo4j | 5.26.34 Community (imagem Docker `neo4j:5.26.34`, com APOC) |
| Docker | 29.1.3 |
| Docker Compose | 2.40.3 |

Testado no Ubuntu. As versões das bibliotecas estão fixas no `requirements.txt` e a do Neo4j no `docker-compose.yml`.

**1. Subir o Neo4j**

Na pasta do projeto:

```bash
docker compose up -d
docker compose ps
```

Repita o `docker compose ps` até a coluna STATUS mostrar `(healthy)`. Só então siga para o passo 3, porque o notebook conecta no banco logo na primeira célula.

O Neo4j Browser fica em http://localhost:7474, com usuário `neo4j` e senha `neo4j12345`.

**2. Instalar as bibliotecas**

```bash
python3 -m venv .venv
source .venv/bin/activate        # no Windows: .venv\Scripts\activate
pip install -r requirements.txt
```

**3. Rodar o ETL**

```bash
jupyter lab etl.ipynb
```

No Jupyter, use **Kernel → Restart Kernel and Run All Cells**. No VS Code, abra o `etl.ipynb`, escolha o Python do `.venv` como kernel e use **Restart** e **Run All**.

O notebook lê os PDFs, gera as tabelas em `data/processed/`, carrega no Neo4j e confere o resultado. Deu certo se, na seção 4 (Validação), aparecer:
- 6 Curso, 42 Departamento e 356 Disciplina;
- `ok = True` em todas as linhas das checagens 3 e 4;
- `0` duplicados e `0` problemas.

**4. Rodar as consultas**

Abra http://localhost:7474 e cole as consultas de `cypher/queries.cypher`, uma por vez.

**Para desligar**

```bash
docker compose down      # desliga o Neo4j (os dados ficam salvos)
docker compose down -v   # desliga e apaga o banco
```

**Se der erro**

| Erro | O que fazer |
|---|---|
| `ServiceUnavailable` na primeira célula | O Neo4j ainda não subiu. Espere o `(healthy)` no `docker compose ps`. |
| `AuthError` / `Unauthorized` | O volume tem um banco antigo com outra senha. Rode `docker compose down -v` e `docker compose up -d`. |
| Porta 7474 ou 7687 em uso | Outro Neo4j está rodando. Veja com `docker ps` e pare o outro container. |
| `ModuleNotFoundError` | O kernel do notebook não é o Python do `.venv`. Troque o kernel e rode de novo. |

Para usar outra senha, crie um arquivo `.env` na raiz com `NEO4J_PASSWORD=sua_senha` antes do passo 1. O notebook lê o mesmo `.env`.

## Sobre o trabalho

Usamos duas áreas da disciplina: **ETL** e **NoSQL de grafos**.

- **Fonte:** matrizes curriculares 2026 de Biomedicina, Enfermagem, Farmácia, Medicina, Medicina Veterinária e Odontologia, em PDF.
- **ETL:** o `etl.ipynb` lê os PDFs com `pdfplumber`, trata os dados com `pandas` e carrega no Neo4j.
- **Grafo:** Neo4j 5.26 rodando no Docker.

Ficamos só com as disciplinas **obrigatórias**, que formam a grade que todo aluno do curso segue. As optativas são descartadas no Transform.

## Modelo do grafo

```
(:Curso {codigo, nome, chObrigatoria, periodos})
  -[:OFERECE {periodo, tipo, chMinima, periodosCompletos}]->
(:Disciplina {codigo, nome, nomeBase, cht, chp, ches, chTotal, chex, desativada})
  -[:REQUER {tipo: 'pre' | 'co'}]-> (:Disciplina)
  -[:EQUIVALE_A]-> (:Disciplina)
  -[:DO_DEPTO]-> (:Departamento {sigla})
```

**Por que esse modelo:**
- **Pré-requisito é relação.** Ele liga uma disciplina a outra. Como relação, a cadeia inteira sai numa consulta só (`[:REQUER*]`), sem um JOIN por nível como seria no SQL.
- **`periodo` fica em `OFERECE`, e não na disciplina.** A mesma disciplina pode estar em períodos diferentes em cada curso.
- **`Departamento` é nó.** Assim dá para agrupar e navegar pelas disciplinas de cada departamento.
- **`EQUIVALE_A` liga cursos diferentes.** Cada curso usa códigos próprios para matérias parecidas.

## Validação

O fim do notebook compara o grafo com os PDFs. Resultado:

| Item | Valor |
|---|---|
| Cursos | 6 |
| Disciplinas obrigatórias | 356 (357 ofertas, Bioestatística aparece em 2 cursos) |
| Departamentos | 42 |
| `OFERECE` | 357 |
| `REQUER` | 614 (481 pré e 133 co-requisitos) |
| `DO_DEPTO` | 356 |
| `EQUIVALE_A` | 8 |
| Carga horária somada × carga obrigatória do PDF | igual nos 6 cursos |
| Pré-requisitos sem disciplina no grafo | 0 |

## Equivalências

O `data/equivalencias.csv` lista pares de disciplinas de cursos diferentes que consideramos a mesma matéria.

O notebook sugere 117 pares pelo nome. Ficamos só com os que têm **o mesmo nome base, o mesmo departamento e a mesma carga horária**, o que deu 8 pares. Os outros têm carga horária diferente e, pelo jeito, conteúdo diferente também. As sugestões ficam em `data/processed/equivalencias_sugeridas.csv`.

## Consultas

Estão em `cypher/queries.cypher`, cada uma com um comentário curto.

| # | Consulta | Aba |
|---|---|---|
| 1–2 | Grade de um curso com os pré-requisitos | Graph |
| 3 | Só as cadeias de pré-requisitos de Farmácia | Graph |
| 4 | Cadeia completa de uma disciplina | Graph |
| 5 | Uma disciplina e tudo o que está ligado a ela | Graph |
| 6 | Equivalências entre cursos | Graph |
| 7 | Disciplinas mais exigidas como pré-requisito | Table |
| 8 | Maior cadeia de pré-requisitos por curso | Table |
| 9 | Departamentos que atendem mais cursos | Table |
| 10 | Disciplinas com o mesmo código em mais de um curso | Table |
| 11 | Carga horária por período | Table |

**Equivalências entre cursos (consulta 6):** em laranja os cursos, em rosa as disciplinas.

<p align="center">
  <img src="assets/images/equivalencias.svg" alt="Equivalências entre disciplinas de cursos diferentes" width="600">
</p>

**Físico-Química II → Físico-Química I → Tópicos de Matemática Aplicada (consulta 4):**

<p align="center">
  <img src="assets/images/cadeia_fisico_quimica.png" alt="Cadeia de pré-requisitos de Físico-Química II" width="380">
</p>

## Estrutura

```
HealthGraph/
├── etl.ipynb                 # extract, transform, load e validação
├── docker-compose.yml        # Neo4j 5 com APOC
├── requirements.txt
├── assets/
│   ├── matrizes/             # PDFs das 6 matrizes curriculares
│   └── images/
├── cypher/
│   ├── schema.cypher         # constraints e índices
│   └── queries.cypher        # consultas
└── data/
    ├── equivalencias.csv     # pares revisados à mão
    └── processed/            # tabelas geradas pelo ETL (fora do git)
```
