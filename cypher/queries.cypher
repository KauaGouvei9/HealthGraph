// HealthGraph: consultas
// Rodar no Neo4j Browser (http://localhost:7474) depois do etl.ipynb.
// As consultas de 1 a 6 são para ver o grafo (aba Graph).
// As de 7 a 11 respondem perguntas sobre as grades (aba Table).


// 1. Grade de Farmácia: o curso, as disciplinas e os pré-requisitos entre elas.
// O <-[:OFERECE]-(cur) no fim garante que o pré-requisito também é do curso.
MATCH (cur:Curso {nome: 'FARMÁCIA'})-[ofe:OFERECE]->(disc:Disciplina)
OPTIONAL MATCH (disc)-[req:REQUER]->(pre:Disciplina)<-[:OFERECE]-(cur)
RETURN cur, ofe, disc, req, pre;


// 2. Mesma consulta para Odontologia. Para outro curso, basta trocar o nome.
MATCH (cur:Curso {nome: 'ODONTOLOGIA'})-[ofe:OFERECE]->(disc:Disciplina)
OPTIONAL MATCH (disc)-[req:REQUER]->(pre:Disciplina)<-[:OFERECE]-(cur)
RETURN cur, ofe, disc, req, pre;


// 3. Só os pré-requisitos de Farmácia, sem o nó do curso.
// Sem o curso no meio, aparecem as cadeias de disciplinas separadas em grupos.
MATCH (cur:Curso {nome: 'FARMÁCIA'})-[:OFERECE]->(disc:Disciplina)-[req:REQUER]->(pre:Disciplina)<-[:OFERECE]-(cur)
RETURN disc, req, pre;


// 4. Cadeia completa de pré-requisitos de uma disciplina.
// O * segue os pré-requisitos dos pré-requisitos até o fim, numa consulta só.
// Resultado: Físico-Química II -> Físico-Química I -> Tópicos de Matemática Aplicada.
MATCH caminho = (disc:Disciplina {nome: 'FÍSICO-QUÍMICA PARA FARMÁCIA II'})-[:REQUER*]->(pre:Disciplina)
RETURN caminho;


// 5. Uma disciplina e o que está ligado a ela: curso, departamento,
// equivalência e as disciplinas que dependem dela.
MATCH (cur:Curso)-[ofe:OFERECE]->(disc:Disciplina {codigo: 'GCM00017'})-[dep:DO_DEPTO]->(depto:Departamento)
OPTIONAL MATCH (depende:Disciplina)-[req:REQUER]->(disc)
OPTIONAL MATCH (disc)-[eq:EQUIVALE_A]->(equiv:Disciplina)
RETURN cur, ofe, disc, dep, depto, depende, req, eq, equiv;


// 6. Equivalências entre cursos (data/equivalencias.csv).
// Mesmo nome base, mesmo departamento e mesma carga horária.
MATCH (curA:Curso)-[ofeA:OFERECE]->(discA:Disciplina)-[eq:EQUIVALE_A]->(discB:Disciplina)<-[ofeB:OFERECE]-(curB:Curso)
RETURN curA, ofeA, discA, eq, discB, ofeB, curB;


// 7. Disciplinas que mais trancam a grade: as mais exigidas como pré-requisito.
MATCH (depende:Disciplina)-[:REQUER {tipo: 'pre'}]->(disc:Disciplina)
RETURN disc.codigo AS codigo,
       disc.nome AS disciplina,
       count(depende) AS qtdDependentes
ORDER BY qtdDependentes DESC
LIMIT 10;


// 8. Maior cadeia de pré-requisitos de cada curso.
// Diz quantos semestres seguidos, no mínimo, uma sequência de matérias exige.
MATCH (cur:Curso)-[:OFERECE]->(disc:Disciplina)
MATCH caminho = (disc)-[:REQUER*]->(:Disciplina)
WHERE all(rel IN relationships(caminho) WHERE rel.tipo = 'pre')
RETURN cur.nome AS curso,
       max(length(caminho)) AS maiorCadeia
ORDER BY maiorCadeia DESC;


// 9. Departamentos que atendem mais cursos da saúde.
MATCH (cur:Curso)-[:OFERECE]->(disc:Disciplina)-[:DO_DEPTO]->(depto:Departamento)
RETURN depto.sigla AS departamento,
       count(DISTINCT cur) AS qtdCursos,
       count(DISTINCT disc) AS qtdDisciplinas
ORDER BY qtdCursos DESC, qtdDisciplinas DESC
LIMIT 10;


// 10. Disciplinas com o mesmo código em mais de um curso.
MATCH (cur:Curso)-[:OFERECE]->(disc:Disciplina)
WITH disc,
     collect(cur.nome) AS cursos
WHERE size(cursos) > 1
RETURN disc.codigo AS codigo,
       disc.nome AS disciplina,
       cursos;


// 11. Carga horária de cada período de um curso.
MATCH (cur:Curso {nome: 'FARMÁCIA'})-[ofe:OFERECE]->(disc:Disciplina)
RETURN ofe.periodo AS periodo,
       count(disc) AS qtdDisciplinas,
       sum(disc.chTotal) AS chPeriodo
ORDER BY periodo;
