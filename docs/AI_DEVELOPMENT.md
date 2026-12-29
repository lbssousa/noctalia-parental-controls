# Desenvolvimento assistido por IA

Adaptação do fluxo do UtQueant. O mantenedor humano define tarefas, decisões de projeto e aceite. A coordenação pode ser feita pelo próprio mantenedor ou pela sessão principal. Não é um quarto voto.

## Como iniciar em qualquer fornecedor

Use uma sessão limpa ou subagente isolado para cada papel. Por exemplo, Claude pode desenvolver, Gemini revisar e Codex arbitrar. Os fornecedores são intercambiáveis. Prefira modelos diferentes quando possível. Se a ferramenta não descobrir AGENTS.md ou Agent Skills, entregue o arquivo comum e a instrução do papel explicitamente.

Mensagem inicial reutilizável

> Leia AGENTS.md e .agents/skills/<papel>/SKILL.md. Atue somente como <papel>. Siga o pacote da tarefa anexado e devolva um relatório Markdown. Informe qualquer arquivo ou verificação inacessível.

Substitua o papel por developer, reviewer ou arbiter. Transfira arquivos Markdown e uma cópia da revisão ou patch unificado com arquivos novos. Não dependa de histórico compartilhado, APIs de agentes ou acesso ao computador pessoal. Use a mesma base e os mesmos materiais públicos em todas as ferramentas. Restrinja revisor e árbitro à leitura e a testes em ambiente descartável quando possível.

## Pacote e sequência

1. Identifique tarefa, revisão base ou instantâneo, escopo, critérios de aceite, decisões vigentes, ambiente e verificações esperadas. Entregue ao desenvolvedor.
2. Guarde o relatório de desenvolvimento separado. Passe ao revisor a tarefa e a alteração completa, sem defesa do autor nem opinião da coordenação.
3. Encaminhe os achados numerados ao desenvolvedor uma vez. Devolva ao mesmo revisor respostas, versão atualizada e diferença desde a primeira rodada.
4. Encerre após a segunda análise. Havendo divergência, sorteie A/B por questão, retire autoria, papéis e fornecedores e preserve o mapeamento fora do pacote. Envie tarefa, alteração e argumentos com evidências ao árbitro em contexto novo.
5. Apresente parecer e posições originais ao mantenedor. Aguarde a decisão. Mesmo com consenso, o aceite é humano. Mudanças [D], licença, interfaces públicas e publicação vão diretamente ao mantenedor.
6. Registre resultado, achados retirados e testes pendentes em STATUS.md. Para divergências decididas, use docs/debates/NNNN-titulo.md conforme o modelo. Atualize a especificação quando a decisão criar regra. Em commits autorizados identifique os modelos participantes em trailers.

Aplicar a código, testes e especificação. Correção tipográfica trivial pode dispensar o fluxo com justificativa registrada. Não confundir aprovação de agentes com evidência de funcionamento.
