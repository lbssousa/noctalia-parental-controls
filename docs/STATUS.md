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
| P2 | Integração gráfica em VMs NixOS e Arch Linux | Agenda validada no Sway em VMs x86_64 de ambas as distribuições, com Arch live em chroot |
| P3 | Administração própria, aplicação de horários e medição de cota fora do shell | Implementação experimental |
| P4 | Flake NixOS e PKGBUILD Arch Linux | Build Nix e makepkg em chroot Arch limpo concluídos em x86_64 |
| P5 | Aplicativos, filtro de rede e gestão de histórico opcional | Planejada |

A coordenação atualiza este arquivo a cada etapa. O nome e as versões mínimas permanecem provisórios. A política por UID e a granularidade de uma janela por dia são escolhas da implementação experimental, sujeitas ao aceite humano.

## Verificação de P1 e P4 · 29/12/2026

- Lua 5.2.4, 5.4.9 e 5.5.1 e lint do Noctalia 5.8.0. Primeira revisão independente verificou também as 10.080 combinações de dia e minuto da semana para uma janela de teste.
- Nix flake check com --no-build e --all-systems passou para x86_64-linux e aarch64-linux em store temporário, substituindo a origem remota pelo nixpkgs local com o mesmo narHash do lock. Avaliação NixOS gerou as políticas de duas contas, rejeitou uma janela invertida e confirmou o diretório de plugins em pathsToLink.
- Arch Linux com execução de prepare, check e package em diretório temporário. A árvore de plugin instalada coincidiu com a original e passou no lint.
- Na primeira verificação ficaram pendentes a compilação Nix, o makepkg em Arch limpo e ensaios gráficos nas duas VMs. A sandbox impediu acesso ao daemon Nix. O build em store temporário falhou ao baixar o código do Bash por indisponibilidade de DNS. makepkg e KVM não estão disponíveis.
- Revisão inicial pediu teste de duas contas válidas e instruções de acesso pelo teclado. Ambos resolvidos na segunda rodada, sem achados retirados ou disputas encaminhadas ao árbitro.

## Versão experimental 0.2

- P2 · Configuração gráfica validada pelo Noctalia. Teste NixOS com Sway e OCR e roteiro executável para sessão Arch. A avaliação das derivações das VMs passou em x86_64-linux e aarch64-linux. A execução posterior está registrada em Ambiente KVM.
- P3 · Monitor local opcional com solicitações de bloqueio e cota diária. A administração é declarativa. A interface gráfica administrativa e a confirmação do bloqueio real permanecem pendentes.
- Revisão independente da versão 0.2 aprovada na segunda rodada. Resolvidos os três achados sobre falhas parciais entre sessões, continuidade do monitor no teste de reinício e metadados do PKGBUILD. Nenhum item retirado ou encaminhado à arbitragem.
- Sete testes Python, simulações em Lua 5.2, 5.4 e 5.5, lint Noctalia, validação da configuração de ensaio, funções do PKGBUILD em diretório temporário e avaliação Nix sem build passaram. Os testes simulados não demonstram que a tela foi bloqueada pelo compositor.

## Transparência no painel · A7 parcial

- Sobre 9c65d6d, o painel passou a explicar em português e inglês que o plugin não mantém histórico de atividades. A confirmação de medição local depende de saldo válido, inclusive zero. [Limites da informação exibida](SERVICE.md).
- Primeira revisão independente aprovada sem achados, retiradas ou divergências. Aceite humano pendente.
- Passaram as simulações em Lua 5.2.4, 5.4.9 e 5.5.1, sete testes Python, lint Noctalia 5.8.0 e conferência das chaves de tradução. A revisão também simulou amostras de 20 e 21 segundos, cota divergente e suspensão em cópia descartável.
- Pendentes os ensaios gráficos em VM com teclado e escala de 200%. O contrato atual não informa se há histórico opcional ligado ou desligado.

## Bateria de testes · 796a844

- Passaram os sete testes em Python 3.14.11 e as simulações em Lua 5.2.4, 5.4.9 e 5.5.1, incluindo A7 parcial. As 33 chaves coincidem nos dois idiomas. Noctalia 5.8.0 validou a configuração de ensaio e o lint passou na origem e nas duas árvores empacotadas.
- Com acesso ao daemon, Nix 2.35.6+1 concluiu `nix flake check` e `nix build` em x86_64-linux. Conferidos a licença e os caminhos de id, loginctl e Python. A avaliação sem build passou nas duas arquiteturas, incluindo as derivações de VM.
- As funções prepare, check e package do PKGBUILD passaram em diretório temporário. A árvore do plugin coincidiu com a original. Na sandbox, sem makepkg ou /dev/kvm, ficaram pendentes o build em Arch limpo e os ensaios gráficos nas duas VMs.

## Ambiente KVM

- Desenvolvimento do lançador e da mídia Arch, com ajustes no ambiente Wayland e no driver OCR de NixOS. Revisão independente iniciada.
- Primeira revisão pediu inclusão explícita do Python na VM Arch antes do ensaio sem rede. Roteiro corrigido e encaminhado à segunda revisão.
- Segunda revisão aprovada, sem achados retirados ou arbitragem. Aceite humano pendente. [Roteiro e requisitos](KVM.md).
- O host x86_64 expõe KVM API 12 fora da sandbox. A criação de VM passou. Nix flake check passou no host e na avaliação sem build das duas arquiteturas.
- NixOS em KVM, A4 parcial aprovado. Após corrigir o ambiente do IPC e habilitar Tesseract, o OCR encontrou Monday antes e depois do reinício do Noctalia 5.8.0. O monitor manteve o PID. A agenda é informativa e o teste não comprova bloqueio. A primeira leitura levou 74 dos 90 segundos disponíveis.
- Arch Linux 2026.12.01 com SHA-256 conferido, QEMU 11.1.2 e KVM ativo. Boot até o console de instalação confirmado. Em ensaio separado com disco vazio, a mídia do projeto foi montada pelo QEMU para leitura e o SHA-256 da base permaneceu intacto. A automação abaixo cobre a compilação e a sessão gráfica na mídia live.

## Automação do ensaio Arch em KVM

- Desenvolvimento iniciado sobre 53923fd para testar o PKGBUILD em chroot limpo e abrir o painel na VM descartável.
- Primeiras execuções confirmaram makepkg e instalação. Após falhas de download e ausência de cmp, o roteiro passou a compartilhar índices e cache entre as duas instalações e a incluir diffutils.
- Primeira revisão apontou a origem do exemplo usado pelo teste e a descrição do tempo limite do QEMU.
- Terceira execução aprovada com OCR. Exemplo empacotado e escopo do tempo limite corrigidos para segunda revisão e novo ensaio.
- Segunda revisão aprovada, sem itens retirados ou encaminhados à arbitragem. Aceite humano pendente. [Ensaio automático](KVM.md#ensaio-automático).
- Quarta execução de `tests/kvm.sh arch-auto` em KVM x86_64 com ISO Arch 2026.12.01. O makepkg gerou 0.2.0-1 em chroot limpo, com simulações Lua e sete testes Python aprovados. Outro chroot instalou o pacote, validou o exemplo empacotado contra a mídia e passou no lint. O OCR leu Monday e a janela esperada de 08:00 a 20:00. Ambos os marcadores de sucesso presentes e saída zero.
- Noctalia 5.8.0-1, Python 3.14.10-1, Sway 1:1.12-4 e Tesseract 5.5.6-1. Ao sair do Sway após o OCR persistiu o aviso de IPC sem resposta. O ensaio em Arch live não verifica login em sistema instalado, reinício do shell, bloqueio real ou escala de 200%.
- ShellCheck, sintaxe Bash, nix flake check e avaliação sem build nas duas arquiteturas passaram.

## Acessibilidade do painel · A8

- Ensaio de teclado, idiomas e escala de 200% iniciado sobre a árvore com a automação Arch.
- Desenvolvimento do painel e ensaio com 12 capturas a 200% concluídos. Revisão independente iniciada.
- A revisão independente aprovou a primeira rodada sem achados, retiradas ou arbitragem. Nos testes simulados, a alternância entre Agenda e Avisos preservou foco e estado da coleta, inclusive com cota e falhas. Aceite humano pendente.
- Em NixOS x86_64, Sway com 1280 × 800 e escala 2, Noctalia 5.8.0 e conta fictícia, F8, Enter, Tab, Enter, Esc e F8 abriram o painel, exibiram os avisos, moveram o foco, voltaram à agenda, fecharam e reabriram o painel. As 12 capturas mostram os textos completos nas duas línguas. O OCR identificou trechos da agenda e dos avisos. Alguns acentos foram conferidos visualmente. O PID do monitor permaneceu igual após o reinício do shell.
- O ensaio gráfico usa agenda informativa sem medição confirmada. Não cobre avisos de cota ou bloqueio, leitores de tela, fontes personalizadas ou outras resoluções. O [roteiro KVM](KVM.md) descreve a cobertura. Arch em KVM repetiu o build, a instalação e a leitura da agenda em inglês com o painel atualizado, com o mesmo aviso no encerramento do Sway. Teclado e escala no Arch continuam pendentes.
- Passaram as simulações em Lua 5.2.4, 5.4.9 e 5.5.1, os sete testes Python, lint Noctalia, paridade das 36 chaves de tradução, nix flake check, avaliação sem build nas duas arquiteturas e nix build .#vm-test em x86_64.
