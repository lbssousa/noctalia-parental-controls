# Estado do projeto

## Decisões do mantenedor · 29/12/2026

- D1 · Extensão Luau para Noctalia. A orientação posterior de independência substitui a integração proposta com o BigLinux. BigLinux é apenas referência funcional.
- D2 · Somente NixOS via flake e Arch Linux via PKGBUILD, com igual prioridade.
- D3 · Processamento local, sem telemetria ou coleta de histórico pelo plugin.
- D4 · Licença MIT, igual à do Noctalia.

## Execução

| Etapa | Escopo | Estado |
|---|---|---|
| P0 | [Contrato e compatibilidade](COMPATIBILITY.md) | Esquema de agenda local v1 definido para o protótipo |
| P1 | Widget, painel, agenda semanal, testes sintéticos | Aprovado em segunda revisão independente, aceite humano pendente |
| P2 | Integração gráfica em VMs NixOS e Arch Linux | Ensaios preparados, execução pendente |
| P3 | Administração própria, aplicação de horários e medição de cota fora do shell | Implementação experimental |
| P4 | Flake NixOS e PKGBUILD Arch Linux | Receitas implementadas, builds completos pendentes |
| P5 | Aplicativos, filtro de rede e gestão de histórico opcional | Planejada |

A coordenação atualiza este arquivo a cada etapa. O nome e as versões mínimas permanecem provisórios. A política por UID e a granularidade de uma janela por dia são escolhas da implementação experimental, sujeitas ao aceite humano.

## Verificação de P1 e P4 · 29/12/2026

- Lua 5.2.4, 5.4.9 e 5.5.1 e lint do Noctalia 5.8.0. Primeira revisão independente verificou também as 10.080 combinações de dia e minuto da semana para uma janela de teste.
- Nix flake check com --no-build e --all-systems passou para x86_64-linux e aarch64-linux em store temporário, substituindo a origem remota pelo nixpkgs local com o mesmo narHash do lock. Avaliação NixOS gerou as políticas de duas contas, rejeitou uma janela invertida e confirmou o diretório de plugins em pathsToLink.
- Arch Linux com execução de prepare, check e package em diretório temporário. A árvore de plugin instalada coincidiu com a original e passou no lint.
- Pendentes a compilação Nix, o makepkg em Arch limpo e ensaios gráficos nas duas VMs. A sandbox impede acesso ao daemon Nix. O build em store temporário falhou ao baixar o código do Bash por indisponibilidade de DNS. makepkg e KVM não estão disponíveis.
- Revisão inicial pediu teste de duas contas válidas e instruções de acesso pelo teclado. Ambos resolvidos na segunda rodada, sem achados retirados ou disputas encaminhadas ao árbitro.

## Versão experimental 0.2

- P2 · Configuração gráfica validada pelo Noctalia. Teste NixOS com Sway e OCR e roteiro executável para sessão Arch. A avaliação das derivações das VMs passou em x86_64-linux e aarch64-linux. A execução real requer ambientes de teste ainda indisponíveis.
- P3 · Monitor local opcional com solicitações de bloqueio e cota diária. A administração é declarativa. A interface gráfica administrativa e a confirmação do bloqueio real permanecem pendentes.
- Revisão independente da versão 0.2 aprovada na segunda rodada. Resolvidos os três achados sobre falhas parciais entre sessões, continuidade do monitor no teste de reinício e metadados do PKGBUILD. Nenhum item retirado ou encaminhado à arbitragem.
- Sete testes Python, simulações em Lua 5.2, 5.4 e 5.5, lint Noctalia, validação da configuração de ensaio, funções do PKGBUILD em diretório temporário e avaliação Nix sem build passaram. Os testes simulados não demonstram que a tela foi bloqueada pelo compositor.

## Transparência no painel · A7 parcial

- Sobre 9c65d6d, o painel passou a explicar em português e inglês que o plugin não mantém histórico de atividades. A confirmação de medição local depende de saldo válido, inclusive zero. [Limites da informação exibida](SERVICE.md).
- Primeira revisão independente aprovada sem achados, retiradas ou divergências. Aceite humano pendente.
- Passaram as simulações em Lua 5.2.4, 5.4.9 e 5.5.1, sete testes Python, lint Noctalia 5.8.0 e conferência das chaves de tradução. A revisão também simulou amostras de 20 e 21 segundos, cota divergente e suspensão em cópia descartável.
- Pendentes os ensaios gráficos em VM com teclado e escala de 200%. O contrato atual não informa se há histórico opcional ligado ou desligado.
